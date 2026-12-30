# frozen_string_literal: true

require_relative 'internal'

module BrazilianUtils
  # General-purpose text helpers used across the other domains (and useful
  # on their own) for handling names, company names and addresses written in
  # Brazilian Portuguese.
  module TextUtils
    # Prepositions and articles that stay lower case between two words.
    DEFAULT_PREPOSITIONS = %w[
      a ao aos à às ante após até com da das de do dos del della den der di du e em na nas no nos
      num numa o para pela pelas pelo pelos perante por sem sob sobre van von
    ].freeze

    # Company designations that are always written in upper case.
    COMPANY_DESIGNATIONS = %w[CIA EIRELI EPP LTDA ME MEI S.A S.A. S.S. S/A S/S SCP].freeze
    private_constant :COMPANY_DESIGNATIONS

    # Roman numerals written in upper case, from 1 to 39. The ones that are
    # also a word or a letter of a name (I, V, VI, X) are left out.
    ROMAN_NUMERALS = %w[
      II III IV VII VIII IX XI XII XIII XIV XV XVI XVII XVIII XIX XX XXI XXII XXIII XXIV XXV XXVI
      XXVII XXVIII XXIX XXX XXXI XXXII XXXIII XXXIV XXXV XXXVI XXXVII XXXVIII XXXIX
    ].freeze

    # Words written in upper case: the company designations, the abbreviations
    # of documents and the Roman numerals.
    DEFAULT_DESIGNATIONS = (COMPANY_DESIGNATIONS + %w[CEP CNPJ CPF RG UF] + ROMAN_NUMERALS).freeze

    # What is written between two words, kept by the split.
    SEPARATOR = %r{([[:space:]]+|[-/'’‘(){}\[\]"“”:;,])}.freeze

    WORD = %r{[^[:space:]/'’‘(){}\[\]"“”:;,-]}.freeze

    # What links two words of the same name.
    JOINER = %r{\A(?:[[:space:]]+|[-/'’‘])\z}.freeze

    APOSTROPHE = /\A['’‘]\z/.freeze

    # What the UF comes after, at the end of an address.
    UF_SEPARATORS = [' - ', ' – ', ', '].freeze
    private_constant :SEPARATOR, :WORD, :JOINER, :APOSTROPHE, :UF_SEPARATORS

    # Capitalizes the first letter of each word the way a Brazilian name,
    # company name or address is written: the prepositions stay in lower case,
    # and the company designations, the abbreviations of documents, the Roman
    # numerals and the UF at the end of an address go in upper case. "ME" is
    # only a designation at the end or before another one, since it is also a
    # pronoun.
    #
    # @param value [String] The text to capitalize.
    # @param options [Hash] `:prepositions` (or `:lowerCaseWords`) and
    #   `:designations` (or `:upperCaseWords`) replace the default lists.
    # @return [String] The capitalized text, or an empty string for empty
    #   input.
    #
    # @example
    #   capitalize("esponja vegetal")   #=> "Esponja Vegetal"
    #   capitalize("fulano de tal")     #=> "Fulano de Tal"
    #   capitalize("JOAQUIM JOSÉ")      #=> "Joaquim José"
    #   capitalize("padaria do zé ltda me") #=> "Padaria do Zé LTDA ME"
    #   capitalize("fulano comércio ltda-me") #=> "Fulano Comércio LTDA-ME"
    #   capitalize("santo antônio d'oeste - mt") #=> "Santo Antônio d'Oeste - MT"
    def self.capitalize(value, options = {})
      return '' unless value.is_a?(String)

      lower = word_list(options, %w[prepositions lowerCaseWords], DEFAULT_PREPOSITIONS).map(&:downcase)
      upper = word_list(options, %w[designations upperCaseWords], DEFAULT_DESIGNATIONS).map(&:upcase)
      tokens = Internal.trim(value).split(SEPARATOR, -1)
      output = []
      first_word = true

      tokens.each_with_index do |token, index|
        next if token.empty?

        unless WORD.match?(token)
          output << (token.match?(/\A[[:space:]]/) ? ' ' : token)
          next
        end

        # A designation such as "S/A" is split in three tokens
        designation = (output.last(2).join + token).upcase
        if designation != token.upcase && upper.include?(designation)
          output.pop(2)
          output << designation
        else
          output << capitalize_word(tokens, index, output, lower: first_word ? [] : lower, upper: upper)
        end
        first_word = false
      end

      output.join
    end

    # Removes diacritical marks (accents, tildes, cedillas) from a string.
    #
    # Every character is decomposed (Unicode NFD) and every combining mark
    # is dropped.
    #
    # @param value [String] The text to strip accents from.
    # @return [String] The text without diacritics.
    #
    # @example
    #   remove_accents("São Paulo")  #=> "Sao Paulo"
    #   remove_accents("Açaí")       #=> "Acai"
    def self.remove_accents(value)
      return '' unless value.is_a?(String)

      value.unicode_normalize(:nfd).gsub(/\p{M}/, '')
    end

    # Reads a list of words from the first of the keys that has one.
    #
    # @private
    def self.word_list(options, keys, default)
      lists = keys.map { |key| Internal.option(options, key.to_sym) }
      lists.find { |list| list.is_a?(Array) }&.grep(String) || default
    end

    # Writes the word at an index of the tokens, given what is already written.
    #
    # @private
    def self.capitalize_word(tokens, index, output, lower:, upper:)
      token = tokens[index]
      downcased = token.downcase
      upcased = token.upcase
      after_apostrophe = index.positive? && APOSTROPHE.match?(tokens[index - 1])
      joined, following = look_ahead(tokens, index)

      return downcased if token.length == 1 && after_apostrophe
      return downcased if downcased == 'd' && elided?(tokens, index)
      return downcased if joined && lower.include?(downcased)
      return upcased if upper.include?(upcased) && (upcased != 'ME' || company_size?(output, joined, following, upper))
      return upcased if Internal::STATE_CODES.include?(upcased) && state_position?(output, following)

      # A first letter that has no single upper case one, as in "ß", is kept
      first = token[0].upcase
      (first.length > 1 ? token[0] : first) + token[1..-1].downcase
    end

    # Whether a word is joined to the next one, by a space, a hyphen, a slash or
    # an apostrophe, and which one it is, in full for one such as "S/A".
    #
    # @private
    def self.look_ahead(tokens, index)
      position = next_word_index(tokens, index)
      return [false, ''] if position == tokens.length

      joined = tokens[(index + 1)...position].all? { |token| token.empty? || JOINER.match?(token) }
      rest = tokens[(position + 1)..next_word_index(tokens, position)].join
      [joined, rest.start_with?('/') ? tokens[position] + rest : tokens[position]]
    end

    # @private
    def self.next_word_index(tokens, index)
      ((index + 1)...tokens.length).find { |position| WORD.match?(tokens[position]) } || tokens.length
    end

    # Whether a "d" is the particle of a name such as "d'Oeste".
    #
    # @private
    def self.elided?(tokens, index)
      APOSTROPHE.match?(tokens[index + 1].to_s) && WORD.match?(tokens[index + 2].to_s)
    end

    # Whether an "ME" is the company size rather than the pronoun, which a hyphen
    # or an apostrophe attaches to a word that is not a designation, as in
    # "diga-me" and unlike "LTDA-ME".
    #
    # @private
    def self.company_size?(output, joined, following, upper)
      return false if output.last&.match?(/\A[-'’‘]\z/) && !COMPANY_DESIGNATIONS.include?(output[-2].to_s.upcase)
      return true if following.empty?

      joined && COMPANY_DESIGNATIONS.include?(following.upcase) && upper.include?(following.upcase)
    end

    # Whether a UF is where an address has it: after a slash, or at the end after
    # a dash or a comma.
    #
    # @private
    def self.state_position?(output, following)
      output.last == '/' || (following.empty? && output.join.end_with?(*UF_SEPARATORS))
    end

    private_class_method :word_list, :capitalize_word, :look_ahead, :next_word_index, :elided?, :company_size?,
                         :state_position?
  end
end
