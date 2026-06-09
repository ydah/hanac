# frozen_string_literal: true

require_relative "ast"
require_relative "environment"
require_relative "errors"
require_relative "kansuji"

module Hanac
  class Interpreter
    def initialize(output: $stdout, input: $stdin)
      @output = output
      @input = input
      @functions = {}
      @global = Environment.new
    end

    def run(program)
      program.items.each do |item|
        @functions[item.name] = item if item.is_a?(AST::FuncDef)
      end

      program.items.each do |item|
        execute(item, @global, false) unless item.is_a?(AST::FuncDef)
      end
    end

    private

    def execute_block(body, env, in_function)
      body.each { |statement| execute(statement, env, in_function) }
    end

    def execute(statement, env, in_function)
      case statement
      when AST::Assign
        env.set(statement.name, evaluate(statement.expr, env))
      when AST::Print
        @output.puts(format_value(evaluate(statement.expr, env)))
      when AST::Say
        @output.puts(format_speech(statement.speaker, evaluate(statement.expr, env)))
      when AST::Return
        raise RuntimeError.return_outside_function unless in_function

        throw :hanac_answer, evaluate(statement.expr, env)
      when AST::CallStmt
        call_function(statement.name, statement.args, env)
      when AST::If
        execute_if(statement, env, in_function)
      when AST::ForCount
        execute_for_count(statement, env, in_function)
      when AST::While
        execute_while(statement, env, in_function)
      when AST::Input
        env.set(statement.name, read_input_value)
      when AST::NoOp
        nil
      when AST::ListPush
        list = expect_list(env.get(statement.name))
        list << evaluate(statement.expr, env)
      when AST::ForEach
        list = expect_list(env.get(statement.list_name))
        list.each do |item|
          env.set(statement.item_name, item)
          execute_block(statement.body, env, in_function)
        end
      when AST::FuncDef
        nil
      else
        raise ArgumentError, "unknown statement: #{statement.class}"
      end
    end

    def execute_if(statement, env, in_function)
      branch = statement.branches.find do |condition, _body|
        evaluate(condition, env) == true
      end

      if branch
        execute_block(branch.last, env, in_function)
      elsif statement.else_body
        execute_block(statement.else_body, env, in_function)
      end
    end

    def execute_for_count(statement, env, in_function)
      from = expect_integer(evaluate(statement.from, env))
      to = expect_integer(evaluate(statement.to, env))
      step = expect_integer(evaluate(statement.step, env))
      raise RuntimeError.zero_step if step.zero?

      current = from

      while step.positive? ? current <= to : current >= to
        env.set(statement.var, current)
        execute_block(statement.body, env, in_function)
        current += step
      end
    end

    def execute_while(statement, env, in_function)
      while evaluate(statement.condition, env) == true
        execute_block(statement.body, env, in_function)
      end
    end

    def evaluate(expr, env)
      case expr
      when AST::Num
        expr.value
      when AST::Str
        expr.value
      when AST::Bool
        expr.value
      when AST::NilValue
        nil
      when AST::Var
        env.get(expr.name)
      when AST::BinOp
        evaluate_bin_op(expr, env)
      when AST::Compare
        evaluate_compare(expr, env)
      when AST::LogicOp
        evaluate_logic(expr, env)
      when AST::Call
        call_function(expr.name, expr.args, env)
      when AST::ListNew
        []
      when AST::ListGet
        list = expect_list(env.get(expr.name))
        index = expect_integer(evaluate(expr.index, env))
        list[index - 1]
      when AST::ListLen
        expect_list(env.get(expr.name)).length
      else
        raise ArgumentError, "unknown expression: #{expr.class}"
      end
    end

    def evaluate_bin_op(expr, env)
      left = expect_integer(evaluate(expr.left, env))
      right = expect_integer(evaluate(expr.right, env))

      case expr.op
      when :add
        left + right
      when :sub
        left - right
      when :mul
        left * right
      when :div
        raise RuntimeError.zero_division if right.zero?

        left / right
      when :mod
        raise RuntimeError.zero_division if right.zero?

        left % right
      else
        raise ArgumentError, "unknown op: #{expr.op}"
      end
    end

    def evaluate_compare(expr, env)
      left = evaluate(expr.left, env)
      right = evaluate(expr.right, env)

      case expr.op
      when :eq
        left == right
      when :ne
        left != right
      when :gt
        expect_integer(left) > expect_integer(right)
      when :lt
        expect_integer(left) < expect_integer(right)
      else
        raise ArgumentError, "unknown comparison: #{expr.op}"
      end
    end

    def evaluate_logic(expr, env)
      left = expect_boolean(evaluate(expr.left, env))

      case expr.op
      when :and
        return false unless left

        expect_boolean(evaluate(expr.right, env))
      when :or
        return true if left

        expect_boolean(evaluate(expr.right, env))
      else
        raise ArgumentError, "unknown logic op: #{expr.op}"
      end
    end

    def call_function(name, args, env)
      function = @functions[name]
      raise RuntimeError.undefined_function(name) unless function

      values = args.map { |arg| evaluate(arg, env) }
      unless values.length == function.params.length
        raise RuntimeError.arity(name, function.params.length, values.length)
      end

      child = Environment.new(parent: env)
      function.params.zip(values).each { |param, value| child.set(param, value) }
      catch(:hanac_answer) do
        execute_block(function.body, child, true)
        nil
      end
    end

    def expect_integer(value)
      return value if value.is_a?(Integer)

      raise RuntimeError.type
    end

    def expect_list(value)
      return value if value.is_a?(Array)

      raise RuntimeError.type
    end

    def expect_boolean(value)
      return value if value == true || value == false

      raise RuntimeError.type
    end

    def read_input_value
      line = @input.gets
      return nil unless line

      text = line.chomp
      return Kansuji.parse(text) if Kansuji.valid_text?(text)

      case text
      when "本当"
        true
      when "嘘"
        false
      when "無し"
        nil
      else
        text
      end
    end

    def format_value(value)
      case value
      when Integer
        value.to_s
      when String
        value
      when true
        "本当"
      when false
        "嘘"
      when nil
        "無し"
      when Array
        "[#{value.map { |item| format_value(item) }.join(', ')}]"
      else
        value.to_s
      end
    end

    def format_speech(speaker, value)
      "#{speaker}「#{format_value(value)}」"
    end
  end
end
