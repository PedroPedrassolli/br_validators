# frozen_string_literal: true

module BrValidators
  module TituloEleitor
    UFS = {
      "01" => "SP", "02" => "MG", "03" => "RJ", "04" => "RS", "05" => "BA", "06" => "PR",
      "07" => "CE", "08" => "PE", "09" => "SC", "10" => "GO", "11" => "MA", "12" => "PB",
      "13" => "PA", "14" => "ES", "15" => "PI", "16" => "RN", "17" => "AL", "18" => "MT",
      "19" => "MS", "20" => "DF", "21" => "SE", "22" => "AM", "23" => "RO", "24" => "AC",
      "25" => "AP", "26" => "RR", "27" => "TO", "28" => "ZZ"
    }.freeze

    MASK = %r{[./\p{Pd}[:space:]]}

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      titulo = strip(value)
      return nil unless valid_stripped?(titulo)

      "#{titulo[0, 4]} #{titulo[4, 4]} #{titulo[8, 4]}"
    end

    def self.uf(value)
      titulo = strip(value)
      valid_stripped?(titulo) ? UFS[titulo[8, 2]] : nil
    end

    def self.valid_stripped?(titulo)
      return false unless titulo.match?(/\A\d{12}\z/)

      uf = titulo[8, 2]
      return false unless UFS.key?(uf)

      first = check_digit(weighted_sum(titulo[0, 8], 2), uf)
      second = check_digit(weighted_sum("#{uf}#{first}", 7), uf)
      titulo[10, 2] == "#{first}#{second}"
    end

    def self.weighted_sum(digits, first_weight)
      (0...digits.size).sum { |index| (digits.getbyte(index) - 48) * (first_weight + index) }
    end

    def self.check_digit(sum, codigo_uf)
      rest = sum % 11
      return 1 if rest.zero? && %w[01 02].include?(codigo_uf)

      rest == 10 ? 0 : rest
    end

    private_class_method :valid_stripped?, :weighted_sum, :check_digit
  end
end
