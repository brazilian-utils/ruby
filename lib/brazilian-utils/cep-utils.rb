require 'json'
require 'net/http'
require 'timeout'
require 'uri'
require_relative 'state-utils'
require_relative 'text-utils'

module BrazilianUtils
  # Custom exceptions for CEP operations
  class InvalidCEP < StandardError; end
  class CEPNotFound < StandardError; end

  # Exception raised when no provider could answer a CEP lookup
  class CEPServiceError < StandardError; end

  # Brazilian states enum
  module UF
    STATES = {
      'AC' => 'Acre',
      'AL' => 'Alagoas',
      'AP' => 'Amapá',
      'AM' => 'Amazonas',
      'BA' => 'Bahia',
      'CE' => 'Ceará',
      'DF' => 'Distrito Federal',
      'ES' => 'Espírito Santo',
      'GO' => 'Goiás',
      'MA' => 'Maranhão',
      'MT' => 'Mato Grosso',
      'MS' => 'Mato Grosso do Sul',
      'MG' => 'Minas Gerais',
      'PA' => 'Pará',
      'PB' => 'Paraíba',
      'PR' => 'Paraná',
      'PE' => 'Pernambuco',
      'PI' => 'Piauí',
      'RJ' => 'Rio de Janeiro',
      'RN' => 'Rio Grande do Norte',
      'RS' => 'Rio Grande do Sul',
      'RO' => 'Rondônia',
      'RR' => 'Roraima',
      'SC' => 'Santa Catarina',
      'SP' => 'São Paulo',
      'SE' => 'Sergipe',
      'TO' => 'Tocantins'
    }.freeze

    def self.valid?(uf)
      STATES.key?(uf.to_s.upcase)
    end

    def self.name_from_code(code)
      STATES[code.to_s.upcase]
    end

    def self.code_from_name(name)
      STATES.key(name)
    end
  end

  # Address structure
  Address = Struct.new(
    :cep,
    :logradouro,
    :complemento,
    :unidade,
    :bairro,
    :localidade,
    :uf,
    :estado,
    :regiao,
    :ibge,
    :gia,
    :ddd,
    :siafi,
    keyword_init: true
  )

  module CEPUtils
    # CEP ranges of each state, from the Correios table.
    STATE_RANGES = [
      ['SP', 1000, 19999],
      ['RJ', 20000, 28999],
      ['ES', 29000, 29999],
      ['MG', 30000, 39999],
      ['BA', 40000, 48999],
      ['SE', 49000, 49999],
      ['PE', 50000, 56999],
      ['AL', 57000, 57999],
      ['PB', 58000, 58999],
      ['RN', 59000, 59999],
      ['CE', 60000, 63999],
      ['PI', 64000, 64999],
      ['MA', 65000, 65999],
      ['PA', 66000, 68899],
      ['AP', 68900, 68999],
      ['AM', 69000, 69299],
      ['RR', 69300, 69399],
      ['AM', 69400, 69899],
      ['AC', 69900, 69999],
      ['DF', 70000, 72799],
      ['GO', 72800, 72999],
      ['DF', 73000, 73699],
      ['GO', 73700, 76799],
      ['RO', 76800, 76999],
      ['TO', 77000, 77999],
      ['MT', 78000, 78899],
      ['MS', 79000, 79999],
      ['PR', 80000, 87999],
      ['SC', 88000, 89999],
      ['RS', 90000, 99999]
    ].freeze
    private_constant :STATE_RANGES

    # Mask of the options form of the formatter.
    PATTERN = '00000-000'
    private_constant :PATTERN

    # FORMATTING
    ############

    # Removes specific symbols from a given CEP (Postal Code).
    #
    # This function takes a CEP (Postal Code) as input and removes all occurrences
    # of the '.' and '-' characters from it.
    #
    # @param dirty [String] The input CEP (Postal Code) containing symbols to be removed.
    # @return [String] A new string with the specified symbols removed.
    #
    # @example
    #   remove_symbols("123-45.678.9")  #=> "123456789"
    #   remove_symbols("abc.xyz")       #=> "abcxyz"
    def self.remove_symbols(dirty)
      return '' unless dirty

      dirty.to_s.delete('.-')
    end

    # Formats a Brazilian CEP (Postal Code) into a standard format.
    #
    # This function takes a CEP (Postal Code) as input and, if it is a valid
    # 8-digit CEP, formats it into the standard "12345-678" format.
    #
    # @param cep [String] The input CEP (Postal Code) to be formatted.
    # @param options [Hash] With `pad:` (Boolean) the value is masked as far as
    #   it goes, without being validated; `pad: true` left-pads it with zeros
    #   to the full length.
    # @return [String, nil] The formatted CEP in the "12345-678" format if it's valid,
    #   nil if it's not valid.
    #
    # @example
    #   format_cep("12345678")  #=> "12345-678"
    #   format_cep("12345")     #=> nil
    def self.format_cep(cep, options = {})
      return format_with_options(cep, options) if options.is_a?(Hash) && !options.empty?

      return nil unless valid?(cep)

      "#{cep[0..4]}-#{cep[5..7]}"
    end

    # OPERATIONS
    ############

    # Checks if a CEP (Postal Code) is valid.
    #
    # To be considered valid, the input must be a string containing exactly 8
    # digits.
    # This function does not verify if the CEP is a real postal code; it only
    # validates the format of the string.
    #
    # @param cep [String] The string containing the CEP to be checked.
    # @return [Boolean] true if the CEP is valid (8 digits), false otherwise.
    #
    # @example
    #   valid?("12345678")  #=> true
    #   valid?("12345")     #=> false
    #   valid?("abcdefgh")  #=> false
    #
    # @see https://en.wikipedia.org/wiki/Código_de_Endereçamento_Postal
    def self.valid?(cep)
      return false unless cep.is_a?(String)

      cep.length == 8 && cep.match?(/^\d{8}$/)
    end

    # Generates a random 8-digit CEP (Postal Code) number as a string.
    #
    # @return [String] A randomly generated 8-digit number.
    #
    # @example
    #   generate()  #=> "12345678"
    def self.generate
      8.times.map { rand(10) }.join
    end

    # Removes CEP formatting and keeps only digits, capped to 8 digits.
    #
    # @param value [String, Integer] A CEP, with or without formatting.
    # @return [String] The parsed digits.
    #
    # @example
    #   parse("01001-000")      #=> "01001000"
    #   parse("01001000123")    #=> "01001000"
    def self.parse(value)
      return '' unless value.is_a?(String) || value.is_a?(Integer)

      value.to_s.gsub(/\D/, '')[0, 8]
    end

    # API OPERATIONS
    ################

    # Fetches address information from a given CEP (Postal Code) using the ViaCEP API.
    #
    # @param cep [String] The CEP (Postal Code) to be used in the search.
    # @param raise_exceptions [Boolean] Whether to raise exceptions when the CEP
    #   is invalid or not found. Defaults to false.
    #
    # @raise [InvalidCEP] When the input CEP is invalid.
    # @raise [CEPNotFound] When the input CEP is not found.
    #
    # @return [Address, nil] An Address object containing the address information
    #   if the CEP is found, nil otherwise.
    #
    # @example
    #   get_address_from_cep("01310100")
    #   #=> #<Address cep="01310-100", logradouro="Avenida Paulista", ...>
    #
    #   get_address_from_cep("abcdefg")  #=> nil
    #
    #   get_address_from_cep("abcdefg", true)
    #   #=> InvalidCEP: CEP 'abcdefg' is invalid.
    #
    #   get_address_from_cep("00000000", true)
    #   #=> CEPNotFound: 00000000
    #
    # @deprecated Use {get_address_info}, which queries more than one provider.
    #
    # @see https://viacep.com.br/
    def self.get_address_from_cep(cep, raise_exceptions: false)
      base_api_url = 'https://viacep.com.br/ws/%s/json/'

      clean_cep = remove_symbols(cep)
      cep_is_valid = valid?(clean_cep)

      unless cep_is_valid
        raise InvalidCEP, "CEP '#{cep}' is invalid." if raise_exceptions

        return nil
      end

      begin
        uri = URI.parse(format(base_api_url, clean_cep))
        response = Net::HTTP.get_response(uri)

        unless response.is_a?(Net::HTTPSuccess)
          raise CEPNotFound, cep if raise_exceptions

          return nil
        end

        data = JSON.parse(response.body)

        if data['erro']
          raise CEPNotFound, cep if raise_exceptions

          return nil
        end

        Address.new(
          cep: data['cep'],
          logradouro: data['logradouro'],
          complemento: data['complemento'],
          unidade: data['unidade'],
          bairro: data['bairro'],
          localidade: data['localidade'],
          uf: data['uf'],
          estado: data['estado'],
          regiao: data['regiao'],
          ibge: data['ibge'],
          gia: data['gia'],
          ddd: data['ddd'],
          siafi: data['siafi']
        )
      rescue StandardError => e
        raise CEPNotFound, cep if raise_exceptions

        nil
      end
    end

    # Fetches CEP (Postal Code) options from a given address using the ViaCEP API.
    #
    # @param federal_unit [String, Hash] The two-letter abbreviation of the Brazilian state,
    #   or a Hash with `:federalUnit`, `:city` and `:street`.
    # @param city [String] The name of the city.
    # @param street [String] The name (or substring) of the street.
    # @param raise_exceptions [Boolean] Whether to raise exceptions when the address
    #   is invalid or not found. Defaults to false.
    #
    # @raise [ArgumentError] When the input UF is invalid.
    # @raise [CEPNotFound] When the input address is not found.
    #
    # @return [Array<Address>, nil] An array of Address objects containing the address
    #   information if the address is found, nil otherwise.
    #
    # @example
    #   get_cep_information_from_address("SP", "São Paulo", "Avenida Paulista")
    #   #=> [#<Address cep="01310-100", logradouro="Avenida Paulista", ...>, ...]
    #
    #   get_cep_information_from_address("A", "Example", "Rua Example")  #=> nil
    #
    #   get_cep_information_from_address("XX", "Example", "Example", true)
    #   #=> ArgumentError: Invalid UF: XX
    #
    #   get_cep_information_from_address("SP", "Example", "Example", true)
    #   #=> CEPNotFound: SP - Example - Example
    #
    # @deprecated Use {get_info_by_address}, which reports each failure with its own error.
    #
    # @see https://viacep.com.br/
    def self.get_cep_information_from_address(federal_unit, city = nil, street = nil, raise_exceptions: false)
      base_api_url = 'https://viacep.com.br/ws/%s/%s/%s/json/'

      # Accept the contract's single-Hash-argument form, e.g.
      # get_cep_information_from_address(state: "SP", city: "São Paulo", street: "Paulista")
      if federal_unit.is_a?(Hash)
        params = federal_unit
        federal_unit = params[:federalUnit] || params['federalUnit'] || params[:state] || params[:uf] || params['state'] || params['uf']
        city = params[:city] || params['city']
        street = params[:street] || params['street']
        raise_exceptions = params[:raise_exceptions] || params['raise_exceptions'] || raise_exceptions
      end

      # Validate UF
      uf_code = federal_unit.to_s.upcase
      uf_name = UF.name_from_code(uf_code)

      unless uf_name || UF.code_from_name(federal_unit)
        if raise_exceptions
          raise ArgumentError, "Invalid UF: #{federal_unit}"
        end

        return nil
      end

      # Use state name if code was provided
      uf_to_use = uf_name ? federal_unit : UF.code_from_name(federal_unit)

      # Normalize and encode city and street (remove accents and encode spaces)
      parsed_city = normalize_string(city)
      parsed_street = normalize_string(street)

      begin
        uri = URI.parse(format(base_api_url, uf_to_use, parsed_city, parsed_street))
        response = Net::HTTP.get_response(uri)

        unless response.is_a?(Net::HTTPSuccess)
          if raise_exceptions
            raise CEPNotFound, "#{federal_unit} - #{city} - #{street}"
          end

          return nil
        end

        data = JSON.parse(response.body)

        if data.empty?
          if raise_exceptions
            raise CEPNotFound, "#{federal_unit} - #{city} - #{street}"
          end

          return nil
        end

        data.map do |address_data|
          Address.new(
            cep: address_data['cep'],
            logradouro: address_data['logradouro'],
            complemento: address_data['complemento'],
            unidade: address_data['unidade'],
            bairro: address_data['bairro'],
            localidade: address_data['localidade'],
            uf: address_data['uf'],
            estado: address_data['estado'],
            regiao: address_data['regiao'],
            ibge: address_data['ibge'],
            gia: address_data['gia'],
            ddd: address_data['ddd'],
            siafi: address_data['siafi']
          )
        end
      rescue JSON::ParserError, StandardError => e
        if raise_exceptions
          raise CEPNotFound, "#{federal_unit} - #{city} - #{street}"
        end

        nil
      end
    end

    private

    # Normalizes a string by removing accents and encoding spaces for URL
    def self.normalize_string(str)
      require 'unicode_normalize/normalize'

      str.to_s
         .unicode_normalize(:nfd)
         .encode('ASCII', undef: :replace, replace: '')
         .gsub(' ', '%20')
    rescue StandardError
      # Fallback if unicode_normalize is not available
      str.to_s.gsub(' ', '%20')
    end

    # Masks a value following the format options: progressive mask and
    # optional zero padding.
    #
    # @private
    def self.format_with_options(value, options)
      return '' unless value.is_a?(String) || (value.is_a?(Integer) && value.between?(0, 9_007_199_254_740_991))

      digits = value.to_s.gsub(/\D/, '')
      return '' if digits.empty?

      digits = digits.rjust(PATTERN.count('0'), '0') if option(options, :pad)
      apply_pattern(digits, PATTERN)
    end

    # @private
    def self.apply_pattern(digits, pattern)
      result = +''
      position = 0
      pattern.each_char do |char|
        break if position >= digits.length

        slot = '0*'.include?(char)
        result << (char == '0' ? digits[position] : char)
        position += 1 if slot
      end
      result
    end

    # @private
    def self.option(options, name)
      options.key?(name) ? options[name] : options[name.to_s]
    end

    private_class_method :format_with_options, :apply_pattern, :option

    # Returns the state a CEP belongs to, from the ranges the Correios
    # publish. It makes no request and does not check that the CEP exists.
    #
    # @param value [String, Numeric] Masked or not; an Integer needs its 8
    #   digits.
    # @return [Hash, nil] `{ code:, name:, regionCode:, regionName:, ibgeCode: }`,
    #   nil for an invalid CEP or one out of every range.
    #
    # @example
    #   CEPUtils.get_state('01310-100')[:code] #=> "SP"
    def self.get_state(value)
      return nil unless value.is_a?(String) || (value.is_a?(Integer) && !value.negative?)
      return nil unless value.to_s.match?(%r{\A(?:[\s.\-/]*\d){8}[\s.\-/]*\z})

      prefix = value.to_s.gsub(/\D/, '')[0, 5].to_i
      uf, = STATE_RANGES.find { |_, first, last| prefix.between?(first, last) }
      uf && StateUtils.list.find { |state| state[:code] == uf }
    end

    PROVIDERS = {
      'viacep' => {
        url: 'https://viacep.com.br/ws/%s/json/',
        found: ->(data) { !data['erro'] },
        fields: { cep: 'cep', state: 'uf', city: 'localidade', neighborhood: 'bairro', street: 'logradouro' }
      },
      'brasilapi' => {
        url: 'https://brasilapi.com.br/api/cep/v1/%s',
        found: ->(data) { !data['errors'] },
        fields: { cep: 'cep', state: 'state', city: 'city', neighborhood: 'neighborhood', street: 'street' }
      },
      'widenet' => {
        url: 'https://apps.widenet.com.br/busca-cep/api/cep/%s.json',
        found: ->(data) { data['status'] == 200 && data['ok'] == true },
        fields: { cep: 'code', state: 'state', city: 'city', neighborhood: 'district', street: 'address' }
      }
    }.freeze
    DEFAULT_PROVIDERS = %w[viacep brasilapi].freeze
    LOWEST_CEP = 1_000_000
    TRANSIENT_ERRORS = [
      Errno::ECONNRESET, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Errno::ENETUNREACH, Errno::ETIMEDOUT,
      Net::OpenTimeout, Net::ReadTimeout, EOFError, SocketError
    ].freeze
    RETRIES = 2
    RETRY_DELAY = 0.25
    MAX_REDIRECTS = 5
    private_constant :PROVIDERS, :DEFAULT_PROVIDERS, :LOWEST_CEP, :TRANSIENT_ERRORS, :RETRIES, :RETRY_DELAY,
                     :MAX_REDIRECTS

    # Fetches the address of a CEP from several providers at the same time and
    # returns the first successful answer (network call).
    #
    # @param cep [String, Integer] A CEP, with or without the mask. A number is
    #   left-padded with zeros to 8 digits from 1000000 on.
    # @param options [Hash] `:providers` picks which providers to query, among
    #   `"viacep"`, `"brasilapi"` and `"widenet"` (default: the first two);
    #   `:timeout_ms` limits the whole lookup, retries included.
    #
    # @return [Hash] `{ cep:, state:, city:, neighborhood:, street: }`
    #
    # @raise [InvalidCEP] When the CEP or an option is invalid
    # @raise [CEPNotFound] When no provider knows the CEP
    # @raise [CEPServiceError] When the providers could not be reached
    #
    # @example
    #   get_address_info('01310-100')
    #   #=> { cep: '01310100', state: 'SP', city: 'São Paulo', neighborhood: 'Bela Vista', street: 'Avenida Paulista' }
    def self.get_address_info(cep, options = {})
      code = lookup_cep(cep)
      providers = lookup_providers(options)
      race_providers(providers, code, lookup_timeout(options))
    end

    # Looks up every CEP of a street on the ViaCEP service (network call).
    #
    # @param params [Hash] `{ federalUnit:, city:, street: }`. The state is a
    #   two-letter code; the city and the street need at least 3 characters.
    #
    # @return [Array<Hash>] The ViaCEP records, under ViaCEP's own field names
    #
    # @raise [ArgumentError] When the state, the city or the street is invalid
    # @raise [CEPNotFound] When the address has no match
    # @raise [CEPServiceError] When the service answers with an HTTP error
    #
    # @example
    #   get_info_by_address(federalUnit: 'SP', city: 'São Paulo', street: 'Paulista')
    #   #=> [{ cep: '01310-100', logradouro: 'Avenida Paulista', ... }, ...]
    def self.get_info_by_address(params)
      raise ArgumentError, 'UF, city and street are required' unless params.is_a?(Hash)

      federal_unit = option(params, :federalUnit)
      uf = federal_unit.is_a?(String) ? federal_unit.strip.upcase : ''
      raise ArgumentError, "Invalid UF: #{federal_unit}" unless UF.valid?(uf)

      city, street = %i[city street].map { |name| address_part(option(params, name)) }
      raise ArgumentError, 'City and street are required, with at least 3 characters each' unless city && street

      response = fetch("https://viacep.com.br/ws/#{uf}/#{city}/#{street}/json/")
      raise CEPServiceError, "ViaCEP request failed with status #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      data = JSON.parse(response.body.dup.force_encoding('UTF-8'), symbolize_names: true)
      raise CEPNotFound, "#{uf} - #{option(params, :city)} - #{option(params, :street)}" unless data.is_a?(Array) && data.any?

      data
    end

    # The 8 digits to look up, or an InvalidCEP error.
    def self.lookup_cep(cep)
      digits = cep.to_s.gsub(/\D/, '') if cep.is_a?(String)
      digits = cep.to_s.rjust(8, '0') if cep.is_a?(Integer) && cep >= LOWEST_CEP
      raise InvalidCEP, "CEP '#{cep}' is invalid." unless digits&.match?(/\A\d{8}\z/)

      digits
    end

    def self.lookup_providers(options)
      providers = options.is_a?(Hash) ? option(options, :providers) : nil
      return DEFAULT_PROVIDERS if providers.nil?

      known = Array(providers).map(&:to_s).uniq & PROVIDERS.keys
      raise InvalidCEP, 'No valid provider was given.' if known.empty?

      known
    end

    # The time limit in seconds, or nil for none.
    def self.lookup_timeout(options)
      return nil unless options.is_a?(Hash)

      limit = %i[timeout_ms timeoutMs].map { |name| option(options, name) }.compact.first
      return nil if limit.nil?
      raise InvalidCEP, 'The time limit must be a positive number.' unless limit.is_a?(Numeric) && limit.positive? && limit.to_f.finite?

      limit / 1000.0
    end

    # Queries every provider in its own thread and returns the first address found.
    def self.race_providers(providers, cep, seconds)
      answers = Queue.new
      threads = providers.map do |name|
        Thread.new do
          answers << begin
            query_provider(name, cep)
          rescue StandardError
            :failed
          end
        end
      end
      outcomes = []
      Timeout.timeout(seconds, CEPServiceError, 'The time limit ran out.') do
        providers.each do
          answer = answers.pop
          return answer if answer.is_a?(Hash)

          outcomes << answer
        end
      end
      # BrasilAPI answers 404 for an unknown CEP and also when its own backends
      # fail, so its 404 does not count next to a provider that failed.
      raise CEPNotFound, cep if outcomes.include?(:not_found) || !outcomes.include?(:failed)

      raise CEPServiceError, 'Every provider is unavailable.'
    ensure
      threads&.each(&:kill)
    end

    # The address, :not_found, :maybe_not_found (BrasilAPI's 404) or :failed.
    def self.query_provider(name, cep)
      provider = PROVIDERS[name]
      response = fetch(provider[:url] % cep)
      return :maybe_not_found if name == 'brasilapi' && response.is_a?(Net::HTTPNotFound)
      return :failed unless response.is_a?(Net::HTTPSuccess)

      data = JSON.parse(response.body.dup.force_encoding('UTF-8'))
      return :not_found unless data.is_a?(Hash) && provider[:found].call(data)

      address = provider[:fields].transform_values { |field| data[field].is_a?(String) ? data[field] : '' }
      address[:cep] = address[:cep].gsub(/\D/, '')
      same_place?(address, cep) ? address : :not_found
    end

    # An answer only counts when it is about the CEP asked for.
    def self.same_place?(address, cep)
      return false if address[:cep].empty? || address[:cep].rjust(8, '0') != cep

      state = get_state(cep)
      state.nil? || address[:state].empty? || address[:state].upcase == state[:code]
    end

    def self.address_part(value)
      return nil unless value.is_a?(String)

      text = TextUtils.remove_accents(value).strip
      text.length < 3 ? nil : URI.encode_www_form_component(text).gsub('+', '%20')
    end

    # GET that follows redirects and tries again after a transient network failure.
    def self.fetch(url)
      attempt = 0
      begin
        response = Net::HTTP.get_response(URI.parse(url))
        MAX_REDIRECTS.times do
          break unless response.is_a?(Net::HTTPRedirection) && response['location']

          response = Net::HTTP.get_response(URI.join(url, response['location']))
        end
        response
      rescue *TRANSIENT_ERRORS
        raise if attempt >= RETRIES

        attempt += 1
        sleep(RETRY_DELAY * attempt)
        retry
      end
    end

    private_class_method :lookup_cep, :lookup_providers, :lookup_timeout, :race_providers, :query_provider,
                         :same_place?, :address_part, :fetch
  end
end
