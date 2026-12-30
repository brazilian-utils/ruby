# Conformance harness for the shared brazilian-utils API contract.
#
# Runs every case of the vendored suite in api-contract/ (see api-contract/README.md) against
# this lib. The suite is never edited here; this file only says which lib method implements
# which contract function (REGISTRY) and how results are compared (ApiContract.equal?).
#
#   bundle exec rspec spec/api_contract_spec.rb
#   API_CONTRACT_NETWORK=1       also run functions marked `network: true`
#   API_CONTRACT_NO_SKIP=1   ignore api-contract/skip.json (to see what fails today)
require_relative 'spec_helper'
require 'bigdecimal'
require 'date'
require 'json'
require 'set'

module ApiContract
  include BrazilianUtils

  # Contract function id -> lambda taking the case's JSON args (an Array) and returning the
  # lib's result. Adding a function to the lib = implementing it + one line here.
  REGISTRY = {
    # areaCode
    'areaCode.getByMunicipalityCode' => ->(a) { AreaCodeUtils.get_by_municipality_code(*a) },
    'areaCode.getInfo' => ->(a) { AreaCodeUtils.get_info(*a) },
    'areaCode.listByState' => ->(a) { AreaCodeUtils.list_by_state(*a) },

    # bank
    'bank.getByCode' => ->(a) { BankUtils.get_by_code(*a) },
    'bank.getByIspb' => ->(a) { BankUtils.get_by_ispb(*a) },
    'bank.list' => ->(a) { BankUtils.list(*a) },

    # bankAccount
    'bankAccount.isValid' => ->(a) { BankAccountUtils.valid?(*a) },

    # boleto
    'boleto.format' => ->(a) { BoletoUtils.format(*a) },
    'boleto.generate' => ->(a) { BoletoUtils.generate(*a) },
    'boleto.getInfo' => ->(a) { BoletoUtils.get_info(*a) },
    'boleto.isValid' => ->(a) { BoletoUtils.valid?(*a) },
    'boleto.parse' => ->(a) { BoletoUtils.parse(*a) },

    # caepf
    'caepf.format' => ->(a) { CAEPFUtils.format(*a) },
    'caepf.isValid' => ->(a) { CAEPFUtils.valid?(*a) },
    'caepf.parse' => ->(a) { CAEPFUtils.parse(*a) },

    # cbo
    'cbo.format' => ->(a) { CBOUtils.format(*a) },
    'cbo.get' => ->(a) { CBOUtils.get(*a) },
    'cbo.isValid' => ->(a) { CBOUtils.valid?(*a) },
    'cbo.parse' => ->(a) { CBOUtils.parse(*a) },

    # cei
    'cei.format' => ->(a) { CEIUtils.format(*a) },
    'cei.isValid' => ->(a) { CEIUtils.valid?(*a) },
    'cei.parse' => ->(a) { CEIUtils.parse(*a) },

    # cep
    'cep.format' => ->(a) { CEPUtils.format_cep(*a) },
    'cep.generate' => ->(a) { CEPUtils.generate(*a) },
    'cep.getAddressInfo' => ->(a) { CEPUtils.get_address_info(*a) },
    'cep.getInfoByAddress' => ->(a) { CEPUtils.get_info_by_address(*a) },
    'cep.getState' => ->(a) { CEPUtils.get_state(*a) },
    'cep.isValid' => ->(a) { CEPUtils.valid?(*a) },
    'cep.parse' => ->(a) { CEPUtils.parse(*a) },

    # certidao
    'certidao.format' => ->(a) { CertidaoUtils.format(*a) },
    'certidao.getInfo' => ->(a) { CertidaoUtils.get_info(*a) },
    'certidao.isValid' => ->(a) { CertidaoUtils.valid?(*a) },
    'certidao.parse' => ->(a) { CertidaoUtils.parse(*a) },

    # cest
    'cest.format' => ->(a) { CESTUtils.format(*a) },
    'cest.get' => ->(a) { CESTUtils.get(*a) },
    'cest.isValid' => ->(a) { CESTUtils.valid?(*a) },
    'cest.parse' => ->(a) { CESTUtils.parse(*a) },

    # cfop
    'cfop.format' => ->(a) { CFOPUtils.format(*a) },
    'cfop.get' => ->(a) { CFOPUtils.get(*a) },
    'cfop.isValid' => ->(a) { CFOPUtils.valid?(*a) },
    'cfop.parse' => ->(a) { CFOPUtils.parse(*a) },

    # cid10
    'cid10.format' => ->(a) { CID10Utils.format(*a) },
    'cid10.get' => ->(a) { CID10Utils.get(*a) },
    'cid10.isValid' => ->(a) { CID10Utils.valid?(*a) },
    'cid10.parse' => ->(a) { CID10Utils.parse(*a) },

    # classTrib
    'classTrib.get' => ->(a) { ClassTribUtils.get(*a) },
    'classTrib.isValid' => ->(a) { ClassTribUtils.valid?(*a) },

    # cnae
    'cnae.format' => ->(a) { CNAEUtils.format(*a) },
    'cnae.get' => ->(a) { CNAEUtils.get(*a) },
    'cnae.isValid' => ->(a) { CNAEUtils.valid?(*a) },
    'cnae.parse' => ->(a) { CNAEUtils.parse(*a) },

    # cnh
    'cnh.format' => ->(a) { CNHUtils.format(*a) },
    'cnh.generate' => ->(a) { CNHUtils.generate(*a) },
    'cnh.isValid' => ->(a) { CNHUtils.valid?(*a) },
    'cnh.parse' => ->(a) { CNHUtils.parse(*a) },

    # cno
    'cno.format' => ->(a) { CNOUtils.format(*a) },
    'cno.isValid' => ->(a) { CNOUtils.valid?(*a) },
    'cno.parse' => ->(a) { CNOUtils.parse(*a) },

    # cnpj
    'cnpj.format' => ->(a) { CNPJUtils.format_cnpj(*a) },
    'cnpj.generate' => ->(a) { CNPJUtils.generate(*a) },
    'cnpj.getInfo' => ->(a) { CNPJUtils.get_info(*a) },
    'cnpj.isValid' => ->(a) { CNPJUtils.valid?(*a) },
    'cnpj.parse' => ->(a) { CNPJUtils.parse(*a) },

    # cns
    'cns.format' => ->(a) { CNSUtils.format(*a) },
    'cns.isValid' => ->(a) { CNSUtils.valid?(*a) },
    'cns.parse' => ->(a) { CNSUtils.parse(*a) },

    # cpf
    'cpf.format' => ->(a) { CPFUtils.format_cpf(*a) },
    'cpf.generate' => ->(a) { CPFUtils.generate(*a) },
    'cpf.getInfo' => ->(a) { CPFUtils.get_info(*a) },
    'cpf.isValid' => ->(a) { CPFUtils.valid?(*a) },
    'cpf.parse' => ->(a) { CPFUtils.parse(*a) },

    # creditCard
    'creditCard.isValid' => ->(a) { CreditCardUtils.valid?(*a) },

    # csosn
    'csosn.isValid' => ->(a) { CSOSNUtils.valid?(*a) },

    # cst
    'cst.isValid' => ->(a) { CSTUtils.valid?(*a) },

    # cstIbsCbs
    'cstIbsCbs.get' => ->(a) { CSTIBSCBSUtils.get(*a) },
    'cstIbsCbs.isValid' => ->(a) { CSTIBSCBSUtils.valid?(*a) },

    # currency
    'currency.convertToWords' => ->(a) { CurrencyUtils.convert_real_to_text(*a) },
    'currency.format' => ->(a) { CurrencyUtils.format(*a) },
    'currency.parse' => ->(a) { CurrencyUtils.parse(*a) },

    # date
    'date.addBusinessDays' => ->(a) { DateUtils.add_business_days(*a) },
    'date.convertToWords' => ->(a) { DateUtils.convert_date_to_text(*a) },
    'date.differenceInBusinessDays' => ->(a) { DateUtils.difference_in_business_days(*a) },
    'date.getHolidays' => ->(a) { DateUtils.get_holidays(*a) },
    'date.isBusinessDay' => ->(a) { DateUtils.business_day?(*a) },
    'date.isHoliday' => ->(a) { DateUtils.is_holiday(*a) },
    'date.subBusinessDays' => ->(a) { DateUtils.sub_business_days(*a) },

    # email
    'email.isValid' => ->(a) { EmailUtils.valid?(*a) },

    # gtin
    'gtin.getInfo' => ->(a) { GTINUtils.get_info(*a) },
    'gtin.isValid' => ->(a) { GTINUtils.valid?(*a) },

    # iban
    'iban.format' => ->(a) { IBANUtils.format(*a) },
    'iban.getInfo' => ->(a) { IBANUtils.get_info(*a) },
    'iban.isValid' => ->(a) { IBANUtils.valid?(*a) },
    'iban.parse' => ->(a) { IBANUtils.parse(*a) },

    # ie
    'ie.isValid' => ->(a) { IEUtils.valid?(*a) },

    # isbn
    'isbn.format' => ->(a) { ISBNUtils.format(*a) },
    'isbn.getInfo' => ->(a) { ISBNUtils.get_info(*a) },
    'isbn.isValid' => ->(a) { ISBNUtils.valid?(*a) },
    'isbn.parse' => ->(a) { ISBNUtils.parse(*a) },

    # legalNature
    'legalNature.format' => ->(a) { LegalNatureUtils.format(*a) },
    'legalNature.generate' => ->(a) { LegalNatureUtils.generate(*a) },
    'legalNature.get' => ->(a) { LegalNatureUtils.get(*a) },
    'legalNature.getDescription' => ->(a) { LegalNatureUtils.get_description(*a) },
    'legalNature.isValid' => ->(a) { LegalNatureUtils.valid?(*a) },
    'legalNature.list' => ->(a) { LegalNatureUtils.list(*a) },
    'legalNature.listByCategory' => ->(a) { LegalNatureUtils.list_by_category(*a) },
    'legalNature.parse' => ->(a) { LegalNatureUtils.parse(*a) },

    # legalProcess
    'legalProcess.format' => ->(a) { LegalProcessUtils.format_legal_process(*a) },
    'legalProcess.generate' => ->(a) { LegalProcessUtils.generate(*a) },
    'legalProcess.getInfo' => ->(a) { LegalProcessUtils.get_info(*a) },
    'legalProcess.isValid' => ->(a) { LegalProcessUtils.valid?(*a) },
    'legalProcess.parse' => ->(a) { LegalProcessUtils.parse(*a) },

    # licensePlate
    'licensePlate.convertToMercosul' => ->(a) { LicensePlateUtils.convert_to_mercosul(*a) },
    'licensePlate.format' => ->(a) { LicensePlateUtils.format(*a) },
    'licensePlate.generate' => ->(a) { LicensePlateUtils.generate(*a) },
    'licensePlate.getFormat' => ->(a) { LicensePlateUtils.get_format(*a) },
    'licensePlate.isValid' => ->(a) { LicensePlateUtils.valid?(*a) },
    'licensePlate.parse' => ->(a) { LicensePlateUtils.parse(*a) },

    # municipality
    'municipality.getByCode' => ->(a) { MunicipalityUtils.get_by_code(*a) },
    'municipality.getCodeByName' => ->(a) { MunicipalityUtils.get_code_by_name(*a) },
    'municipality.list' => ->(a) { MunicipalityUtils.list(*a) },
    'municipality.listByAreaCode' => ->(a) { MunicipalityUtils.list_by_area_code(*a) },

    # nbs
    'nbs.format' => ->(a) { NBSUtils.format(*a) },
    'nbs.get' => ->(a) { NBSUtils.get(*a) },
    'nbs.isValid' => ->(a) { NBSUtils.valid?(*a) },
    'nbs.parse' => ->(a) { NBSUtils.parse(*a) },

    # ncm
    'ncm.format' => ->(a) { NCMUtils.format(*a) },
    'ncm.isValid' => ->(a) { NCMUtils.valid?(*a) },
    'ncm.parse' => ->(a) { NCMUtils.parse(*a) },

    # nfeKey
    'nfeKey.format' => ->(a) { NfeKeyUtils.format(*a) },
    'nfeKey.getInfo' => ->(a) { NfeKeyUtils.get_info(*a) },
    'nfeKey.isValid' => ->(a) { NfeKeyUtils.valid?(*a) },
    'nfeKey.parse' => ->(a) { NfeKeyUtils.parse(*a) },

    # nfseKey
    'nfseKey.getInfo' => ->(a) { NfseKeyUtils.get_info(*a) },
    'nfseKey.isValid' => ->(a) { NfseKeyUtils.valid?(*a) },
    'nfseKey.parse' => ->(a) { NfseKeyUtils.parse(*a) },

    # number
    'number.convertToWords' => ->(a) { NumberUtils.convert_to_words(*a) },

    # passport
    'passport.format' => ->(a) { PassportUtils.format(*a) },
    'passport.generate' => ->(a) { PassportUtils.generate(*a) },
    'passport.isValid' => ->(a) { PassportUtils.valid?(*a) },
    'passport.parse' => ->(a) { PassportUtils.parse(*a) },

    # phone
    'phone.format' => ->(a) { PhoneUtils.format(*a) },
    'phone.generate' => ->(a) { PhoneUtils.generate(*a) },
    'phone.isValid' => ->(a) { PhoneUtils.valid?(*a) },
    'phone.isValidLandline' => ->(a) { PhoneUtils.valid_landline?(*a) },
    'phone.isValidMobile' => ->(a) { PhoneUtils.valid_mobile?(*a) },
    'phone.isValidService' => ->(a) { PhoneUtils.valid_service?(*a) },
    'phone.parse' => ->(a) { PhoneUtils.parse(*a) },
    'phone.removeInternationalDialingCode' => ->(a) { PhoneUtils.remove_international_dialing_code(*a) },

    # pis
    'pis.format' => ->(a) { PISUtils.format(*a) },
    'pis.generate' => ->(a) { PISUtils.generate(*a) },
    'pis.isValid' => ->(a) { PISUtils.valid?(*a) },
    'pis.parse' => ->(a) { PISUtils.parse(*a) },

    # pixKey
    'pixKey.getInfo' => ->(a) { PixKeyUtils.get_info(*a) },
    'pixKey.isValid' => ->(a) { PixKeyUtils.valid?(*a) },

    # pixPayload
    'pixPayload.generate' => ->(a) { PixPayloadUtils.generate(*a) },
    'pixPayload.getInfo' => ->(a) { PixPayloadUtils.get_info(*a) },
    'pixPayload.isValid' => ->(a) { PixPayloadUtils.valid?(*a) },

    # registroProfissional
    'registroProfissional.isValid' => ->(a) { RegistroProfissionalUtils.valid?(*a) },

    # renavam
    'renavam.generate' => ->(a) { RENAVAMUtils.generate(*a) },
    'renavam.isValid' => ->(a) { RENAVAMUtils.valid?(*a) },

    # serviceItem
    'serviceItem.get' => ->(a) { ServiceItemUtils.get(*a) },
    'serviceItem.isValid' => ->(a) { ServiceItemUtils.valid?(*a) },

    # state
    'state.getByIbgeCode' => ->(a) { StateUtils.get_by_ibge_code(*a) },
    'state.getCapital' => ->(a) { StateUtils.get_capital(*a) },
    'state.getCodeByName' => ->(a) { StateUtils.get_code_by_name(*a) },
    'state.getNameByCode' => ->(a) { StateUtils.get_name_by_code(*a) },
    'state.getRegions' => ->(a) { StateUtils.get_regions(*a) },
    'state.getTimezone' => ->(a) { StateUtils.get_timezone(*a) },
    'state.list' => ->(a) { StateUtils.list(*a) },
    'state.listByRegion' => ->(a) { StateUtils.list_by_region(*a) },

    # suframa
    'suframa.format' => ->(a) { SUFRAMAUtils.format(*a) },
    'suframa.generate' => ->(a) { SUFRAMAUtils.generate(*a) },
    'suframa.isValid' => ->(a) { SUFRAMAUtils.valid?(*a) },
    'suframa.parse' => ->(a) { SUFRAMAUtils.parse(*a) },

    # text
    'text.capitalize' => ->(a) { TextUtils.capitalize(*a) },
    'text.removeAccents' => ->(a) { TextUtils.remove_accents(*a) },

    # vin
    'vin.isValid' => ->(a) { VINUtils.valid?(*a) },

    # voterId
    'voterId.format' => ->(a) { VoterIdUtils.format(*a) },
    'voterId.generate' => ->(a) { VoterIdUtils.generate(*a) },
    'voterId.getInfo' => ->(a) { VoterIdUtils.get_info(*a) },
    'voterId.isValid' => ->(a) { VoterIdUtils.valid_voter_id?(*a) },
    'voterId.parse' => ->(a) { VoterIdUtils.parse(*a) }
  }.freeze

  # api-contract/ at the repository root, found from this file (not the cwd).
  def self.dir
    @dir ||= begin
      d = __dir__
      d = File.dirname(d) until File.file?(File.join(d, 'api-contract', 'cases', 'index.json')) || d == File.dirname(d)
      path = File.join(d, 'api-contract')
      raise "api-contract/ not found above #{__dir__}" unless File.directory?(path)

      path
    end
  end

  def self.read(*parts)
    JSON.parse(File.read(File.join(dir, *parts), encoding: 'UTF-8'))
  end

  def self.functions
    Dir[File.join(dir, 'cases', '*.json')].sort
      .reject { |f| %w[index.json equality.json].include?(File.basename(f)) }
      .flat_map { |f| read('cases', File.basename(f))['functions'] }
  end

  def self.skips
    return {} if ENV['API_CONTRACT_NO_SKIP'] == '1'

    path = File.join(dir, 'skip.json')
    File.file?(path) ? read('skip.json') : {}
  end

  # The value of a case argument: {"$date": "2024-01-02"} is a Date.
  def self.from_json(value)
    case value
    when Array then value.map { |x| from_json(x) }
    when Hash
      value.keys == ['$date'] ? Date.iso8601(value['$date']) : value.transform_values { |x| from_json(x) }
    else value
    end
  end

  # The result in JSON form: dates as their calendar day, symbols as strings, objects as hashes.
  def self.json_form(value)
    case value
    when nil, true, false, Integer, Float, String then value
    when Symbol then value.to_s
    when BigDecimal, Rational then value.to_f
    when Array, Set then value.map { |x| json_form(x) }
    when Hash then value.to_h { |k, v| [k.to_s, json_form(v)] }
    when Struct then json_form(value.to_h)
    when DateTime, Time then value.strftime('%Y-%m-%d')
    when Date then value.iso8601
    else value.respond_to?(:to_h) ? json_form(value.to_h) : value.to_s
    end
  end

  def self.flat_key(key)
    key.to_s.downcase.gsub(/[^a-z0-9]/, '')
  end

  # Comparison rules of api-contract/cases/index.json -> "comparison".
  def self.equal?(expected, actual)
    case expected
    when nil then actual.nil?
    when true, false, String then expected == actual
    when Numeric
      actual.is_a?(Numeric) && (expected - actual).abs <= 1e-9 * [1, expected.abs].max
    when Array
      actual.is_a?(Array) && actual.size == expected.size &&
        expected.each_index.all? { |i| equal?(expected[i], actual[i]) }
    when Hash
      return false unless actual.is_a?(Hash)

      e = expected.transform_keys { |k| flat_key(k) }
      a = actual.transform_keys { |k| flat_key(k) }
      (e.keys | a.keys).all? { |k| equal?(e[k], a[k]) }
    else false
    end
  end

  # Runs one case; returns nil when it passes, or the failure message.
  def self.check(function_id, kase)
    expect = kase['expect']
    (kase['repeat'] || 1).times do
      begin
        result = json_form(REGISTRY.fetch(function_id).call(from_json(kase['args'])))
      rescue StandardError => e
        return nil if expect.key?('throws')

        return "raised #{e.class}: #{e.message}"
      end
      message =
        if expect.key?('throws')
          "expected an error, got #{result.inspect}"
        elsif expect.key?('returns')
          "expected #{expect['returns'].inspect}, got #{result.inspect}" unless equal?(expect['returns'], result)
        elsif expect.key?('matches')
          "expected /#{expect['matches']}/, got #{result.inspect}" unless result.is_a?(String) && Regexp.new(expect['matches']).match?(result)
        elsif expect.key?('satisfies')
          verdict = begin
            REGISTRY.fetch(expect['satisfies']).call([result])
          rescue StandardError => e
            "error: #{e.class}: #{e.message}"
          end
          "#{result.inspect} does not satisfy #{expect['satisfies']} (got #{verdict.inspect})" unless verdict == true
        else
          "unknown expectation #{expect.keys.inspect}"
        end
      return message if message
    end
    nil
  end

  # Why a case is skipped, or nil to run it.
  def self.skip_reason(function, kase, skips)
    return 'network (set API_CONTRACT_NETWORK=1)' if function['network'] && ENV['API_CONTRACT_NETWORK'] != '1'
    return skips[kase['id']] if skips.key?(kase['id'])

    target = kase['expect']['satisfies']
    "#{target} is not implemented" if target && !REGISTRY.key?(target)
  end
end

RSpec.describe 'API contract' do
  functions = ApiContract.functions
  skips = ApiContract.skips

  describe 'harness' do
    it 'registers only contract functions' do
      unknown = ApiContract::REGISTRY.keys - functions.map { |f| f['id'] }
      expect(unknown).to be_empty, "registry ids not in the suite: #{unknown.join(', ')}"
    end

    ApiContract.read('cases', 'equality.json').each do |pair|
      it "compares like every lib: #{pair['why']}" do
        expect(ApiContract.equal?(pair['expected'], pair['actual'])).to eq(pair['equal'])
      end
    end
  end

  functions.each do |function|
    describe function['id'] do
      unless ApiContract::REGISTRY.key?(function['id'])
        it("#{function['id']} (#{function['cases'].size} cases)", skip: 'not implemented') {}
        next
      end

      function['cases'].each do |kase|
        reason = ApiContract.skip_reason(function, kase, skips)
        it(kase['id'], skip: reason) do
          message = ApiContract.check(function['id'], kase)
          expect(message).to be_nil, message
        end
      end
    end
  end
end
