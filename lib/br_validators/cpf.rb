# frozen_string_literal: true

module BrValidators
  module CPF
    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      digits = strip(value)
      return nil unless valid_stripped?(digits)

      "#{digits[0, 3]}.#{digits[3, 3]}.#{digits[6, 3]}-#{digits[9, 2]}"
    end

    def self.valid_stripped?(digits)
      return false unless digits.match?(/\A\d{11}\z/)

      return false if digits.squeeze.size == 1

      digits[9, 2] == check_digits(digits[0, 9])
    end

    def self.check_digits(base)
      first = check_digit(base)
      second = check_digit("#{base}#{first}")
      "#{first}#{second}"
    end

    def self.check_digit(digits)
      first_weight = digits.size + 1
      sum = (0...digits.size).sum { |index| (digits.getbyte(index) - 48) * (first_weight - index) }
      rest = sum % 11
      (rest < 2 ? 0 : 11 - rest).to_s
    end

    private_class_method :valid_stripped?, :check_digits, :check_digit
  end
end
