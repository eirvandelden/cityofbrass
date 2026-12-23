class Performance
  @@current_symbols = []

  #: () -> untyped
  def self.current_symbols
    @@current_symbols
  end

  #: () -> untyped
  def self.new_symbols
    all_symbols = Symbol.all_symbols
    result = all_symbols - @@current_symbols
    @@current_symbols = all_symbols
    result
  end
end
