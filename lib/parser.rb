# frozen_string_literal: true

require_relative "ast"
require_relative "errors"

module Hanac
  class Parser
    ARITHMETIC = {
      "の和" => :add,
      "の差" => :sub,
      "の積" => :mul,
      "の商" => :div,
      "の余り" => :mod
    }.freeze

    COMPARISONS = {
      "と同じ" => :eq,
      "と違う" => :ne,
      "より多い" => :gt,
      "より少ない" => :lt
    }.freeze

    def initialize(tokens)
      @tokens = tokens
      @pos = 0
    end

    def parse
      items = []
      items << parse_program_item until eof?
      AST::Program.new(items)
    end

    private

    def parse_program_item
      if check_type?(:fname) && peek_kw?(1, "のご用と申しますのは")
        parse_func_def
      else
        parse_statement
      end
    end

    def parse_func_def
      name = expect_type(:fname).value
      expect_kw("のご用と申しますのは")
      params = parse_params_if_present
      body = parse_block_until { check_kw?("これにて") }
      expect_kw("これにて")
      end_name = expect_type(:fname).value
      raise ParseError.expected("『#{name}』", current) unless end_name == name

      unless accept_kw("のご用はおしまいでございます")
        expect_kw("でございます")
      end
      expect_dot
      AST::FuncDef.new(name, params, body)
    end

    def parse_params_if_present
      save = @pos
      params = []
      return params unless check_type?(:name)

      begin
        params << expect_type(:name).value
        while accept_particle("と")
          params << expect_type(:name).value
        end
        expect_kw("をお預かりして")
        params
      rescue ParseError
        @pos = save
        []
      end
    end

    def parse_statement
      return parse_narration_token if check_type?(:narration)
      return parse_if if check_kw?("もし")
      return parse_return if check_kw?("答えは")
      return parse_input if check_kw?("尋ねた答えを")
      return parse_say if say_start?
      return parse_fname_statement if check_type?(:fname)
      return parse_name_wo_statement if check_type?(:name) && peek_particle?(1, "を")
      return parse_list_push if check_type?(:name) && peek_particle?(1, "に")
      return parse_narration if narration_start?

      parse_while_or_print
    end

    def parse_narration_token
      AST::NoOp.new(expect_type(:narration).value)
    end

    def say_start?
      check_type?(:name) && peek_particle?(1, "が") && peek_type?(2, :str)
    end

    def parse_say
      speaker = expect_type(:name).value
      expect_particle("が")
      expr = parse_expr
      expect_kw("を申し上げます")
      expect_dot
      AST::Say.new(speaker, expr)
    end

    def narration_start?
      check_type?(:num) || check_type?(:name) || check_type?(:lparen)
    end

    def parse_narration
      save = @pos
      begin
        parse_expr
        expect_kw("から")
        parse_expr
        expect_kw("まで")
        expect_type(:name)
        expect_particle("を")
        expect_kw("順々に改めて参ります")
        expect_dot
        return AST::NoOp.new
      rescue ParseError
        @pos = save
      end

      parse_while_or_print
    end

    def parse_fname_statement
      save = @pos
      begin
        return parse_call_stmt
      rescue ParseError
        @pos = save
      end

      parse_while_or_print
    end

    def parse_name_wo_statement
      name = expect_type(:name).value
      expect_particle("を")

      if accept_kw("一つずつ")
        item_name = expect_type(:name).value
        expect_kw("に取りまして")
        body = parse_block_until { check_kw?("と、順に運びます") }
        expect_kw("と、順に運びます")
        expect_dot
        return AST::ForEach.new(name, item_name, body)
      end

      if accept_kw("空の並びに拵えます")
        expect_dot
        return AST::Assign.new(name, AST::ListNew.new)
      end

      first_expr = parse_expr
      if accept_kw("から")
        to_expr = parse_expr
        expect_kw("まで")
        step_expr = parse_count_step
        body = parse_block_until { check_kw?("と、順に運びます") }
        expect_kw("と、順に運びます")
        expect_dot
        return AST::ForCount.new(name, first_expr, to_expr, step_expr, body)
      end

      expect_kw("と控えます")
      expect_dot
      AST::Assign.new(name, first_expr)
    end

    def parse_list_push
      name = expect_type(:name).value
      expect_particle("に")
      expr = parse_expr
      expect_kw("を加えます")
      expect_dot
      AST::ListPush.new(name, expr)
    end

    def parse_count_step
      return AST::Num.new(1) if accept_kw("一つずつ番を進めまして")

      step = parse_expr
      expect_kw("つずつ番を進めまして")
      step
    end

    def parse_while_or_print
      save = @pos
      begin
        condition = parse_condition("うちは")
        body = parse_block_until { check_kw?("と、順に運びます") }
        expect_kw("と、順に運びます")
        expect_dot
        return AST::While.new(condition, body)
      rescue ParseError
        @pos = save
      end

      expr = parse_expr
      expect_kw("を申し上げます")
      expect_dot
      AST::Print.new(expr)
    end

    def parse_if
      expect_kw("もし")
      branches = []
      condition = parse_condition("なら")
      body = parse_block_until { check_kw?("そうでなけりゃ") || check_kw?("と、こういう寸法でございます") }
      branches << [condition, body]
      else_body = nil

      while accept_kw("そうでなけりゃ")
        if accept_kw("もし")
          condition = parse_condition("なら")
          body = parse_block_until { check_kw?("そうでなけりゃ") || check_kw?("と、こういう寸法でございます") }
          branches << [condition, body]
        else
          else_body = parse_block_until { check_kw?("と、こういう寸法でございます") }
          break
        end
      end

      expect_kw("と、こういう寸法でございます")
      expect_dot
      AST::If.new(branches, else_body)
    end

    def parse_return
      expect_kw("答えは")
      expr = parse_expr
      expect_kw("でございます")
      expect_dot
      AST::Return.new(expr)
    end

    def parse_input
      expect_kw("尋ねた答えを")
      name = expect_type(:name).value
      expect_kw("と控えます")
      expect_dot
      AST::Input.new(name)
    end

    def parse_call_stmt
      name = expect_type(:fname).value
      expect_particle("に")
      args = parse_call_args("用を頼みます", "で用を頼みます")
      expect_dot
      AST::CallStmt.new(name, args)
    end

    def parse_call_expr
      name = expect_type(:fname).value
      expect_particle("に")
      args = parse_call_args("用を頼んだ答え", "で用を頼んだ答え")
      AST::Call.new(name, args)
    end

    def parse_call_args(no_arg_keyword, arg_keyword)
      return [] if accept_kw(no_arg_keyword)

      args = [parse_expr]
      args << parse_expr while accept_particle("と")
      expect_kw(arg_keyword)
      args
    end

    def parse_block_until
      body = []
      body << parse_statement until eof? || yield
      body
    end

    def parse_expr
      parse_logic
    end

    def parse_logic
      left = parse_arithmetic

      loop do
        save = @pos
        if accept_particle("で")
          unless accept_kw("なおかつ")
            @pos = save
            break
          end
          left = AST::LogicOp.new(:and, left, parse_arithmetic)
        elsif accept_particle("か")
          unless accept_kw("または")
            @pos = save
            break
          end
          left = AST::LogicOp.new(:or, left, parse_arithmetic)
        else
          break
        end
      end

      left
    end

    def parse_arithmetic
      left = parse_primary

      loop do
        save = @pos
        break unless accept_particle("と")

        begin
          right = parse_primary
          if current.type == :kw && ARITHMETIC.key?(current.value)
            op = ARITHMETIC.fetch(current.value)
            advance
            left = AST::BinOp.new(op, left, right)
          else
            @pos = save
            break
          end
        rescue ParseError
          @pos = save
          break
        end
      end

      left
    end

    def parse_primary
      token = current

      case token.type
      when :lparen
        advance
        expr = parse_expr
        expect_type(:rparen)
        expr
      when :fname
        parse_call_expr
      when :num
        advance
        AST::Num.new(token.value)
      when :str
        advance
        AST::Str.new(token.value)
      when :kw
        parse_keyword_value(token)
      when :name
        parse_name_value
      else
        raise ParseError.expected("式", token)
      end
    end

    def parse_keyword_value(token)
      case token.value
      when "本当"
        advance
        AST::Bool.new(true)
      when "嘘"
        advance
        AST::Bool.new(false)
      when "無し"
        advance
        AST::NilValue.new
      else
        raise ParseError.expected("式", token)
      end
    end

    def parse_name_value
      name = expect_type(:name).value
      return AST::ListLen.new(name) if accept_kw("の数")

      if accept_particle("の")
        index = parse_expr
        expect_kw("番目")
        return AST::ListGet.new(name, index)
      end

      AST::Var.new(name)
    end

    def parse_condition(end_keyword)
      left = parse_expr
      return left if accept_kw(end_keyword)

      expect_particle("が")
      right = parse_expr
      return AST::Compare.new(:eq, left, right) if accept_kw(end_keyword)

      token = current
      if token.type == :kw && COMPARISONS.key?(token.value)
        advance
        expect_kw(end_keyword)
        return AST::Compare.new(COMPARISONS.fetch(token.value), left, right)
      end

      raise ParseError.expected(end_keyword, current)
    end

    def accept_kw(value)
      return false unless check_kw?(value)

      advance
      true
    end

    def expect_kw(value)
      return advance if check_kw?(value)

      raise ParseError.expected(value, current)
    end

    def check_kw?(value)
      current.type == :kw && current.value == value
    end

    def peek_kw?(offset, value)
      token = @tokens[@pos + offset]
      token&.type == :kw && token.value == value
    end

    def accept_particle(value)
      return false unless check_particle?(value)

      advance
      true
    end

    def expect_particle(value)
      return advance if check_particle?(value)

      raise ParseError.expected(value, current)
    end

    def check_particle?(value)
      current.type == :particle && current.value == value
    end

    def peek_particle?(offset, value)
      token = @tokens[@pos + offset]
      token&.type == :particle && token.value == value
    end

    def peek_type?(offset, type)
      token = @tokens[@pos + offset]
      token&.type == type
    end

    def expect_type(type)
      return advance if check_type?(type)

      raise ParseError.expected(type, current)
    end

    def check_type?(type)
      current.type == type
    end

    def expect_dot
      expect_type(:dot)
    end

    def current
      @tokens[@pos]
    end

    def advance
      token = current
      @pos += 1
      token
    end

    def eof?
      current.eof?
    end
  end
end
