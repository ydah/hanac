# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))

require "hanac"
require "minitest/autorun"
require "stringio"

module HanacTestHelper
  def lex_pairs(source)
    Hanac.lex(source).reject(&:eof?).map { |token| [token.type, token.value] }
  end

  def parse(source)
    Hanac.parse(source)
  end

  def run_source(source, input: "")
    output = StringIO.new
    Hanac.run(source, output: output, input: StringIO.new(input))
    output.string
  end

  def example(name)
    File.read(File.expand_path("../examples/#{name}.wa", __dir__), encoding: "UTF-8")
  end
end
