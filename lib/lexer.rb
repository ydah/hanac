# frozen_string_literal: true

require_relative "errors"
require_relative "kansuji"
require_relative "token"

module Hanac
  class Lexer
    KEYWORDS = {
      "のご用と申しますのは" => "のご用と申しますのは",
      "のご用はおしまいでございます" => "のご用はおしまいでございます",
      "をお預かりして" => "をお預かりして",
      "これにて" => "これにて",
      "尋ねた答えを" => "尋ねた答えを",
      "で用を頼んだ答え" => "で用を頼んだ答え",
      "用を頼んだ答え" => "用を頼んだ答え",
      "で用を頼みます" => "で用を頼みます",
      "用を頼みます" => "用を頼みます",
      "を申し上げます" => "を申し上げます",
      "と控えます" => "と控えます",
      "答えは" => "答えは",
      "でございます" => "でございます",
      "もし" => "もし",
      "そうでなけりゃ" => "そうでなけりゃ",
      "と、こういう寸法でございます" => "と、こういう寸法でございます",
      "一つずつ番を進めまして" => "一つずつ番を進めまして",
      "つずつ番を進めまして" => "つずつ番を進めまして",
      "順々に改めて参ります" => "順々に改めて参ります",
      "と、順に運びます" => "と、順に運びます",
      "から" => "から",
      "まで" => "まで",
      "うちは" => "うちは",
      "の和" => "の和",
      "の差" => "の差",
      "の積" => "の積",
      "の商" => "の商",
      "の余り" => "の余り",
      "と同じ" => "と同じ",
      "と違う" => "と違う",
      "より多い" => "より多い",
      "より少ない" => "より少ない",
      "なおかつ" => "なおかつ",
      "または" => "または",
      "なら" => "なら",
      "本当" => "本当",
      "嘘" => "嘘",
      "無し" => "無し",
      "空の並びに拵えます" => "空の並びに拵えます",
      "を加えます" => "を加えます",
      "番目" => "番目",
      "の数" => "の数",
      "一つずつ" => "一つずつ",
      "に取りまして" => "に取りまして"
    }.freeze

    KEYWORD_SOURCES = KEYWORDS.keys.sort_by { |word| -word.length }.freeze
    PARTICLES = %w[より まで は を に が の と で て か].freeze
    PARTICLE_SOURCES = PARTICLES.sort_by { |word| -word.length }.freeze
    INTERJECTIONS = %w[するってぇと ところで えー さて へえ].freeze
    STATEMENT_MARKERS = [
      "のご用と申しますのは",
      "のご用はおしまいでございます",
      "用を頼んだ答え",
      "用を頼みます",
      "を申し上げます",
      "と控えます",
      "答えは",
      "尋ねた答えを",
      "と、こういう寸法でございます",
      "番を進めまして",
      "と、順に運びます",
      "うちは",
      "空の並びに拵えます",
      "を加えます",
      "に取りまして"
    ].freeze
    STATEMENT_PREFIXES = [
      "もし",
      "そうでなけりゃ",
      "これにて",
      "『",
      "【"
    ].freeze

    def initialize(source)
      @chars = source.each_char.to_a
      @index = 0
      @line = 1
      @column = 1
      @allow_narration = true
    end

    def tokens
      result = []
      until eof?
        token = next_token
        result << token if token
      end
      result << Token.new(type: :eof, value: nil, line: @line, column: @column)
      result
    end

    private

    def next_token
      return nil if skip_layout
      return nil if skip_comment
      narration = narration_token
      return emit(narration) if narration
      return emit(string_token) if current == "「"
      return emit(function_name_token) if current == "『"
      return emit(bracket_token) if current == "【" || current == "】"
      return nil if skip_interjection

      keyword = match_keyword
      return emit(keyword) if keyword

      return emit(number_token) if Kansuji.kansuji_char?(current)

      particle = match_particle
      return emit(particle) if particle
      return emit(dot_token) if current == "。"
      return emit(name_token) if name_char?(current)

      raise LexError.unknown(current, @line, @column)
    end

    def skip_layout
      skipped = false
      saw_comma = false
      while current&.match?(/[[:space:]]/) || current == "　" || current == "、"
        saw_comma = true if current == "、"
        advance
        skipped = true
      end
      @allow_narration = true if saw_comma
      skipped
    end

    def narration_token
      return nil unless @allow_narration

      text = next_sentence_text
      return nil unless text

      stripped = text.strip
      return nil if stripped.empty? || statement_like?(stripped)

      line = @line
      column = @column
      consume_sentence
      Token.new(type: :narration, value: stripped, line: line, column: column)
    end

    def next_sentence_text
      chars = []
      offset = @index
      while offset < @chars.length
        char = @chars[offset]
        return chars.join if char == "。"

        chars << char
        offset += 1
      end
      nil
    end

    def statement_like?(text)
      compact = text.gsub(/[[:space:]　]/, "")
      STATEMENT_PREFIXES.any? { |prefix| compact.start_with?(prefix) } ||
        STATEMENT_MARKERS.any? { |marker| compact.include?(marker.gsub(/[[:space:]　]/, "")) }
    end

    def consume_sentence
      advance until eof? || current == "。"
      advance if current == "。"
    end

    def emit(token)
      @allow_narration = token.type == :dot || token.type == :narration
      token
    end

    def skip_comment
      return false unless current == "〔"

      line = @line
      column = @column
      advance
      advance until eof? || current == "〕"
      raise LexError.unclosed("〕", line, column) if eof?

      advance
      true
    end

    def string_token
      line = @line
      column = @column
      advance
      value = +""
      until eof? || current == "」"
        value << current
        advance
      end
      raise LexError.unclosed("」", line, column) if eof?

      advance
      Token.new(type: :str, value: value, line: line, column: column)
    end

    def function_name_token
      line = @line
      column = @column
      advance
      value = +""
      until eof? || current == "』"
        value << current
        advance
      end
      raise LexError.unclosed("』", line, column) if eof?

      advance
      Token.new(type: :fname, value: value, line: line, column: column)
    end

    def bracket_token
      line = @line
      column = @column
      char = current
      advance
      type = char == "【" ? :lparen : :rparen
      Token.new(type: type, value: char, line: line, column: column)
    end

    def skip_interjection
      word = INTERJECTIONS.find { |candidate| starts_with?(candidate) }
      return false unless word

      advance_string(word)
      advance if current == "、"
      true
    end

    def number_token
      line = @line
      column = @column
      text = +""
      while current && Kansuji.kansuji_char?(current)
        text << current
        advance
      end
      Token.new(type: :num, value: Kansuji.parse(text), line: line, column: column)
    end

    def match_keyword
      source = KEYWORD_SOURCES.find { |candidate| starts_with?(candidate) }
      return nil unless source

      line = @line
      column = @column
      advance_string(source)
      Token.new(type: :kw, value: KEYWORDS.fetch(source), line: line, column: column)
    end

    def match_particle
      source = PARTICLE_SOURCES.find { |candidate| starts_with?(candidate) }
      return nil unless source

      line = @line
      column = @column
      advance_string(source)
      Token.new(type: :particle, value: source, line: line, column: column)
    end

    def dot_token
      line = @line
      column = @column
      advance
      Token.new(type: :dot, value: "。", line: line, column: column)
    end

    def name_token
      line = @line
      column = @column
      text = +""
      while current && name_char?(current)
        text << current
        advance
      end
      Token.new(type: :name, value: text, line: line, column: column)
    end

    def name_char?(char)
      return false unless char
      return false if Kansuji.kansuji_char?(char)

      char.match?(/\A(?:\p{Han}|\p{Katakana})\z/)
    end

    def starts_with?(text)
      chars = text.each_char.to_a
      return false if @index + chars.length > @chars.length

      @chars[@index, chars.length] == chars
    end

    def advance_string(text)
      text.each_char { advance }
    end

    def advance
      char = @chars[@index]
      @index += 1
      if char == "\n"
        @line += 1
        @column = 1
      else
        @column += 1
      end
      char
    end

    def current
      @chars[@index]
    end

    def eof?
      @index >= @chars.length
    end
  end
end
