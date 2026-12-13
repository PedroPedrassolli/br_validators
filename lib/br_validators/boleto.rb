# frozen_string_literal: true

module BrValidators
  module Boleto
    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.type(value)
      type_stripped(strip(value))
    end

    def self.valid?(value)
      !type(value).nil?
    end

    def self.format(value)
      line = strip(value)
      case type_stripped(line)
      when :cobranca then format_cobranca(line)
      when :arrecadacao then line.scan(/\d{12}/).map { |block| "#{block[0, 11]}-#{block[11]}" }.join(" ")
      end
    end

    def self.type_stripped(line)
      return :cobranca if line.match?(/\A\d{47}\z/) && valid_cobranca?(line)

      :arrecadacao if line.match?(/\A8\d{47}\z/) && valid_arrecadacao?(line)
    end

    def self.format_cobranca(line)
      "#{line[0, 5]}.#{line[5, 5]} #{line[10, 5]}.#{line[15, 6]} " \
        "#{line[21, 5]}.#{line[26, 6]} #{line[32]} #{line[33, 14]}"
    end

    def self.valid_cobranca?(line)
      fields = [line[0, 10], line[10, 11], line[21, 11]]
      return false unless fields.all? { |field| check_digit_ok?(field, method(:mod10)) }

      barcode = cobranca_barcode(line)
      barcode[4] == mod11_cobranca(without(barcode, 4)).to_s
    end

    def self.cobranca_barcode(line)
      line[0, 4] + line[32] + line[33, 14] + line[4, 5] + line[10, 10] + line[21, 10]
    end

    def self.valid_arrecadacao?(line)
      check = arrecadacao_check(line[2])
      return false unless check

      blocks = line.scan(/\d{12}/)
      return false unless blocks.all? { |block| check_digit_ok?(block, check) }

      barcode = blocks.map { |block| block[0, 11] }.join
      barcode[3] == check.call(without(barcode, 3)).to_s
    end

    def self.arrecadacao_check(value_id)
      case value_id
      when "6", "7" then method(:mod10)
      when "8", "9" then method(:mod11_arrecadacao)
      end
    end

    def self.check_digit_ok?(chunk, check)
      chunk[-1] == check.call(chunk[0..-2]).to_s
    end

    def self.without(text, index)
      text[0, index] + text[(index + 1)..]
    end

    def self.mod10(digits)
      last = digits.size - 1
      sum = (0..last).sum do |index|
        product = (digits.getbyte(last - index) - 48) * (index.even? ? 2 : 1)
        (product / 10) + (product % 10)
      end
      (10 - (sum % 10)) % 10
    end

    def self.mod11_cobranca(digits)
      digit = 11 - (Digitos.soma_modulo11(digits) % 11)
      [0, 10, 11].include?(digit) ? 1 : digit
    end

    def self.mod11_arrecadacao(digits)
      Digitos.modulo11(digits)
    end

    private_class_method :type_stripped, :format_cobranca, :valid_cobranca?, :cobranca_barcode,
                         :valid_arrecadacao?, :arrecadacao_check, :check_digit_ok?, :without, :mod10,
                         :mod11_cobranca, :mod11_arrecadacao
  end
end
