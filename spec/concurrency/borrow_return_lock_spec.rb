require "rails_helper"
require "timeout"

# These examples run without a wrapping test transaction so that every thread (with its own
# database connection) sees committed data and the row lock on the book really contends.
RSpec.describe "Book row lock in borrow and return", :concurrency do
  self.use_transactional_tests = false

  let(:workers) { 4 } # the pool has 5 connections and the main thread holds one

  let!(:book) { create(:book) }
  let!(:reader) { create(:reader) }

  around do |example|
    Timeout.timeout(20) { example.run }
  end

  after do
    # Let any thread still holding a lock finish first, otherwise the deletes below would wait on it.
    releases.each { |release| release << :go }
    threads.each do |thread|
      thread.join(5)
    rescue StandardError
      nil # a thread's own failure is already reported by the example that used it
    end
    Borrowing.delete_all
    Book.delete_all
    Reader.delete_all
  end

  let(:threads) { [] }
  let(:releases) { [] }

  def in_thread(&block)
    thread = Thread.new do
      Thread.current.report_on_exception = false
      ActiveRecord::Base.connection_pool.with_connection(&block)
    end
    threads << thread
    thread
  end

  # Runs the block in workers threads at once and returns what each one returned or raised.
  def run_in_parallel
    start = Queue.new
    threads = Array.new(workers) do
      in_thread do
        start.pop
        begin
          yield
        rescue => e
          e
        end
      end
    end
    workers.times { start << :go }
    threads.map(&:value)
  end

  # Holds a row lock on the book until the returned queue gets a message. FOR NO KEY UPDATE (what a
  # plain UPDATE of the row takes) conflicts with the FOR UPDATE of `with_lock`, but not with the
  # key-share lock that inserting a borrowing takes through the foreign key. So only a real
  # `with_lock` in the code under test makes it wait; FOR UPDATE here would block the insert itself.
  def hold_lock
    held = Queue.new
    release = Queue.new.tap { |queue| releases << queue }
    thread = in_thread do
      Book.transaction do
        Book.lock("FOR NO KEY UPDATE").find(book.id)
        held << :held
        release.pop
      end
    end
    held.pop
    [ thread, release ]
  end

  describe "Books::Borrow" do
    it "waits while another transaction holds the book lock and succeeds after it is released" do
      holder, release = hold_lock
      borrower = in_thread { Books::Borrow.call(book: Book.find(book.id), card_number: reader.card_number) }

      expect(borrower.join(0.5)).to be_nil

      release << :go
      holder.join
      expect(borrower.value).to be_a(Borrowing)
      expect(Borrowing.where(book_id: book.id, returned_at: nil).count).to eq(1)
    end

    it "gives exactly one success when borrowed in parallel" do
      results = run_in_parallel do
        Books::Borrow.call(book: Book.find(book.id), card_number: reader.card_number)
      end

      expect(results.grep(Borrowing).size).to eq(1)
      expect(results.grep(Books::AlreadyBorrowed).size).to eq(workers - 1)
      expect(Borrowing.where(book_id: book.id, returned_at: nil).count).to eq(1)
    end
  end

  describe "Books::Return" do
    it "gives exactly one success when returned in parallel" do
      create(:borrowing, book: book, reader: reader)

      results = run_in_parallel { Books::Return.call(book: Book.find(book.id)) }

      expect(results.grep(Borrowing).size).to eq(1)
      expect(results.grep(Books::NotBorrowed).size).to eq(workers - 1)
      expect(Borrowing.where(book_id: book.id, returned_at: nil)).to be_empty
    end
  end

  it "releases the book lock when the block raises" do
    thread = in_thread { Book.find(book.id).with_lock { raise "boom" } }
    expect { thread.value }.to raise_error("boom")

    next_holder = in_thread { Timeout.timeout(5) { Book.find(book.id).with_lock { :locked } } }

    expect(next_holder.value).to eq(:locked)
  end
end
