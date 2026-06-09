# frozen_string_literal: true

module Hanac
  class Error < StandardError
    attr_reader :line, :column

    def initialize(message, line: nil, column: nil)
      @line = line
      @column = column
      super(message)
    end

    def self.location(line, column)
      return "" unless line && column

      "（#{line}行#{column}列）"
    end
  end

  class LexError < Error
    def self.unknown(word, line, column)
      new("はて、『#{word}』たぁ聞いたこともねえ言葉だね。#{Error.location(line, column)}", line: line, column: column)
    end

    def self.unclosed(close, line, column)
      new("括りが開きっぱなしでございます。『#{close}』をお忘れじゃありませんか。#{Error.location(line, column)}",
          line: line, column: column)
    end
  end

  class ParseError < Error
    def self.expected(expected, token)
      line = token&.line
      column = token&.column
      new("おっと、そこで噺がつかえた。『#{expected}』が足りねえんじゃありませんか。#{Error.location(line, column)}",
          line: line, column: column)
    end
  end

  class RuntimeError < Error
    def self.undefined_name(name)
      new("『#{name}』って名は、帳面に控えがございません。")
    end

    def self.undefined_function(name)
      new("『#{name}』のご用は、ご用帳に載っておりません。")
    end

    def self.arity(name, expected, actual)
      new("預かった品の数が合いやせん。『#{name}』のご用は#{expected}つ、こちらは#{actual}つでございます。")
    end

    def self.type
      new("そいつぁ勘定にかける品じゃありません。")
    end

    def self.zero_division
      new("零で割るたぁ、いくら番頭さんでも無理な相談でございます。")
    end

    def self.zero_step
      new("刻みが零では、番を進めることができやせん。")
    end

    def self.return_outside_function
      new("答えは、ご用の内でだけ申し上げるものでございます。")
    end
  end
end
