# frozen_string_literal: true

module Hanac
  module AST
    class Node
      def sexp
        raise NotImplementedError, "#{self.class}#sexp"
      end

      def to_s
        sexp
      end
    end

    class Program < Node
      attr_reader :items

      def initialize(items)
        @items = items
      end

      def sexp
        items.map(&:sexp).join("\n")
      end
    end

    class FuncDef < Node
      attr_reader :name, :params, :body

      def initialize(name, params, body)
        @name = name
        @params = params
        @body = body
      end

      def sexp
        "(goyo #{name} (params #{params.join(' ')}) #{body.map(&:sexp).join(' ')})"
      end
    end

    class Assign < Node
      attr_reader :name, :expr

      def initialize(name, expr)
        @name = name
        @expr = expr
      end

      def sexp
        "(控える #{name} #{expr.sexp})"
      end
    end

    class Print < Node
      attr_reader :expr

      def initialize(expr)
        @expr = expr
      end

      def sexp
        "(申し上げる #{expr.sexp})"
      end
    end

    class Say < Node
      attr_reader :speaker, :expr

      def initialize(speaker, expr)
        @speaker = speaker
        @expr = expr
      end

      def sexp
        "(台詞 #{speaker} #{expr.sexp})"
      end
    end

    class Return < Node
      attr_reader :expr

      def initialize(expr)
        @expr = expr
      end

      def sexp
        "(答え #{expr.sexp})"
      end
    end

    class CallStmt < Node
      attr_reader :name, :args

      def initialize(name, args)
        @name = name
        @args = args
      end

      def sexp
        "(頼む #{name} #{args.map(&:sexp).join(' ')})"
      end
    end

    class If < Node
      attr_reader :branches, :else_body

      def initialize(branches, else_body)
        @branches = branches
        @else_body = else_body
      end

      def sexp
        branch_text = branches.map do |condition, body|
          "(もし #{condition.sexp} #{body.map(&:sexp).join(' ')})"
        end
        else_text = else_body ? "(そうでなけりゃ #{else_body.map(&:sexp).join(' ')})" : ""
        "(寸法 #{(branch_text + [else_text]).reject(&:empty?).join(' ')})"
      end
    end

    class ForCount < Node
      attr_reader :var, :from, :to, :step, :body

      def initialize(var, from, to, step, body)
        @var = var
        @from = from
        @to = to
        @step = step
        @body = body
      end

      def sexp
        "(数え運ぶ #{var} #{from.sexp} #{to.sexp} #{step.sexp} #{body.map(&:sexp).join(' ')})"
      end
    end

    class While < Node
      attr_reader :condition, :body

      def initialize(condition, body)
        @condition = condition
        @body = body
      end

      def sexp
        "(都度運ぶ #{condition.sexp} #{body.map(&:sexp).join(' ')})"
      end
    end

    class Input < Node
      attr_reader :name

      def initialize(name)
        @name = name
      end

      def sexp
        "(尋ねる #{name})"
      end
    end

    class NoOp < Node
      attr_reader :text

      def initialize(text = nil)
        @text = text
      end

      def sexp
        return "(口上)" unless text

        "(口上 #{text.inspect})"
      end
    end

    class ListPush < Node
      attr_reader :name, :expr

      def initialize(name, expr)
        @name = name
        @expr = expr
      end

      def sexp
        "(加える #{name} #{expr.sexp})"
      end
    end

    class ForEach < Node
      attr_reader :list_name, :item_name, :body

      def initialize(list_name, item_name, body)
        @list_name = list_name
        @item_name = item_name
        @body = body
      end

      def sexp
        "(順に取る #{list_name} #{item_name} #{body.map(&:sexp).join(' ')})"
      end
    end

    class Num < Node
      attr_reader :value

      def initialize(value)
        @value = value
      end

      def sexp
        value.to_s
      end
    end

    class Str < Node
      attr_reader :value

      def initialize(value)
        @value = value
      end

      def sexp
        value.inspect
      end
    end

    class Bool < Node
      attr_reader :value

      def initialize(value)
        @value = value
      end

      def sexp
        value ? "本当" : "嘘"
      end
    end

    class NilValue < Node
      def sexp
        "無し"
      end
    end

    class Var < Node
      attr_reader :name

      def initialize(name)
        @name = name
      end

      def sexp
        name
      end
    end

    class BinOp < Node
      attr_reader :op, :left, :right

      def initialize(op, left, right)
        @op = op
        @left = left
        @right = right
      end

      def sexp
        "(#{op} #{left.sexp} #{right.sexp})"
      end
    end

    class Compare < Node
      attr_reader :op, :left, :right

      def initialize(op, left, right)
        @op = op
        @left = left
        @right = right
      end

      def sexp
        "(#{op} #{left.sexp} #{right.sexp})"
      end
    end

    class LogicOp < Node
      attr_reader :op, :left, :right

      def initialize(op, left, right)
        @op = op
        @left = left
        @right = right
      end

      def sexp
        "(#{op} #{left.sexp} #{right.sexp})"
      end
    end

    class Call < Node
      attr_reader :name, :args

      def initialize(name, args)
        @name = name
        @args = args
      end

      def sexp
        "(頼んだ答え #{name} #{args.map(&:sexp).join(' ')})"
      end
    end

    class ListNew < Node
      def sexp
        "(空の並び)"
      end
    end

    class ListGet < Node
      attr_reader :name, :index

      def initialize(name, index)
        @name = name
        @index = index
      end

      def sexp
        "(番目 #{name} #{index.sexp})"
      end
    end

    class ListLen < Node
      attr_reader :name

      def initialize(name)
        @name = name
      end

      def sexp
        "(数 #{name})"
      end
    end
  end
end
