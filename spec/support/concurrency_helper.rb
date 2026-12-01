# Shared setup for the specs in spec/concurrency. Include it first in the example group.
#
# The examples run without a wrapping test transaction so that every thread, each with its own
# database connection, sees committed data and the row lock on the book really contends. Because
# the data is committed, never run two rspec processes against the same test database (use
# TEST_DB_SUFFIX, see docs/testing.md).
#
# Nothing here sleeps or relies on a global timeout: waits are bounded and a stuck lock turns into
# a database error through lock_timeout.
module ConcurrencyHelper
  WAIT_SECONDS = 5
  LOCK_TIMEOUT = "10s"

  def self.included(base)
    base.use_transactional_tests = false
    base.let(:threads) { [] }
    base.let(:releases) { [] }
    base.before { clean_tables }
    base.after { finish_threads }
  end

  # The pool has `size` connections and the main thread holds one; never more than 4 workers.
  def workers
    count = [ ActiveRecord::Base.connection_pool.size - 1, 4 ].min
    raise "connection pool too small for concurrency specs (need at least 3 connections)" if count < 2

    count
  end

  # Runs the block on its own connection, in its own thread.
  def in_thread(&block)
    thread = Thread.new do
      Thread.current.report_on_exception = false
      ActiveRecord::Base.connection_pool.with_connection do |connection|
        connection.execute("SET lock_timeout = '#{LOCK_TIMEOUT}'")
        begin
          block.call
        ensure
          connection.execute("RESET lock_timeout")
        end
      end
    end
    threads << thread
    thread
  end

  # Bounded wait for a hand-off from a thread. Surfaces the error of a worker that died instead.
  def await(queue)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + WAIT_SECONDS
    loop do
      message = queue.pop(timeout: 0.05)
      return message if message

      threads.reject(&:alive?).each(&:value)
      raise "timed out waiting for a worker" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    end
  end

  # Result (or error) of a thread that is expected to finish, with a bound.
  def result_of(thread)
    thread.join(WAIT_SECONDS) or raise "worker did not finish within #{WAIT_SECONDS}s"
    thread.value
  end

  # Starts a thread that holds a row lock on the book (in a transaction) until the returned queue
  # gets a message. An optional block runs inside the transaction once the lock is taken.
  def hold_row_lock(book, mode)
    held = Queue.new
    release = Queue.new.tap { |queue| releases << queue }
    thread = in_thread do
      Book.transaction do
        Book.lock(mode).find(book.id)
        yield if block_given?
        held << :held
        release.pop
      end
    end
    await(held)
    [ thread, release ]
  end

  # Runs the block in `count` threads released at once; returns what each returned or raised.
  def run_in_parallel(count = workers)
    start = Queue.new
    parallel = Array.new(count) do
      in_thread do
        start.pop
        yield
      rescue => e
        e
      end
    end
    count.times { start << :go }
    parallel.map { |thread| result_of(thread) }
  end

  # Bounded by a local lock_timeout so cleanup can never hang on a lock.
  def clean_tables
    ActiveRecord::Base.transaction do
      ActiveRecord::Base.connection.execute("SET LOCAL lock_timeout = '#{LOCK_TIMEOUT}'")
      Borrowing.delete_all
      Book.delete_all
      Reader.delete_all
      NumberSequence.delete_all
    end
  end

  # Let threads still holding a lock finish, kill stragglers, then empty the tables so the
  # transactional specs find an empty database.
  def finish_threads
    releases.each { |release| release << :go }
    threads.each { |thread| wait_for(thread) }
  ensure
    threads.each do |thread|
      thread.kill if thread.alive?
      wait_for(thread)
    end
    clean_tables
  end

  # A worker's own failure is reported by the example that used it, not here.
  def wait_for(thread)
    thread.join(WAIT_SECONDS)
  rescue StandardError
    nil
  end
end
