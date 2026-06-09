# frozen_string_literal: true

require_relative "errors"

module Hanac
  class Environment
    def initialize(parent: nil)
      @parent = parent
      @vars = {}
    end

    def set(name, value)
      @vars[name] = value
    end

    def get(name)
      return @vars.fetch(name) if @vars.key?(name)
      return @parent.get(name) if @parent

      raise RuntimeError.undefined_name(name)
    end
  end
end
