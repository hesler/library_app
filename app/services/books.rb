module Books
  class AlreadyBorrowed < StandardError; end
  class NotBorrowed < StandardError; end
  class ReaderNotFound < StandardError; end
  class Borrowed < StandardError; end
end
