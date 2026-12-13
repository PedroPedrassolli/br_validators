# frozen_string_literal: true

module BrValidators
  module CNS
    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      cns = strip(value)
      return nil unless valid_stripped?(cns)

      "#{cns[0, 3]} #{cns[3, 4]} #{cns[7, 4]} #{cns[11, 4]}"
    end

    def self.valid_stripped?(cns)
      return false unless cns.match?(/\A\d{15}\z/)

      case cns[0]
      when "1", "2" then cns == from_pis(cns[0, 11])
      when "7", "8", "9" then (weighted_sum(cns) % 11).zero?
      else false
      end
    end

    def self.from_pis(pis)
      sum = weighted_sum(pis)
      digit = 11 - (sum % 11)
      digit = 0 if digit == 11
      return "#{pis}000#{digit}" unless digit == 10

      digit = 11 - ((sum + 2) % 11)
      "#{pis}001#{digit}"
    end

    def self.weighted_sum(digits)
      (0...digits.size).sum { |index| (digits.getbyte(index) - 48) * (15 - index) }
    end

    private_class_method :valid_stripped?, :from_pis, :weighted_sum
  end
end
