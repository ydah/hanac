# frozen_string_literal: true

module Hanac
  Token = Struct.new(:type, :value, :line, :column, keyword_init: true) do
    def eof?
      type == :eof
    end

    def display
      "#{type}(#{value.inspect}) @ #{line}:#{column}"
    end
  end
end
