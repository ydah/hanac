# frozen_string_literal: true

require_relative "ast"
require_relative "environment"
require_relative "errors"
require_relative "interpreter"
require_relative "kansuji"
require_relative "lexer"
require_relative "parser"
require_relative "token"

module Hanac
  module_function

  def lex(source)
    Lexer.new(source).tokens
  end

  def parse(source)
    Parser.new(lex(source)).parse
  end

  def run(source, output: $stdout, input: $stdin)
    Interpreter.new(output: output, input: input).run(parse(source))
  end
end
