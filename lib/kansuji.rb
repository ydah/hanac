# frozen_string_literal: true

module Hanac
  module Kansuji
    DIGITS = {
      "〇" => 0,
      "零" => 0,
      "一" => 1,
      "二" => 2,
      "三" => 3,
      "四" => 4,
      "五" => 5,
      "六" => 6,
      "七" => 7,
      "八" => 8,
      "九" => 9
    }.freeze

    UNITS = {
      "十" => 10,
      "百" => 100,
      "千" => 1000
    }.freeze

    CHARS = (DIGITS.keys + UNITS.keys).freeze
    CHAR_PATTERN = /[#{Regexp.escape(CHARS.join)}]/.freeze

    module_function

    def parse(text)
      total = 0
      section = 0
      current = 0

      text.each_char do |char|
        if DIGITS.key?(char)
          current = DIGITS.fetch(char)
        elsif UNITS.key?(char)
          section += (current.zero? ? 1 : current) * UNITS.fetch(char)
          current = 0
        else
          raise ArgumentError, "not kansuji: #{text}"
        end
      end

      total + section + current
    end

    def valid_text?(text)
      !text.empty? && text.each_char.all? { |char| CHARS.include?(char) }
    end

    def kansuji_char?(char)
      CHARS.include?(char)
    end
  end
end
