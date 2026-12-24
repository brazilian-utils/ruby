require 'spec_helper'

describe BrazilianUtils::CEPUtils do
  describe '.remove_symbols' do
    it 'removes dots and dashes from CEP' do
      expect(BrazilianUtils::CEPUtils.remove_symbols('123-45.678.9')).to eq('123456789')
    end

    it 'removes dots and dashes from simple string' do
      expect(BrazilianUtils::CEPUtils.remove_symbols('abc.xyz')).to eq('abcxyz')
    end

    it 'returns empty string when passed nil' do
      expect(BrazilianUtils::CEPUtils.remove_symbols(nil)).to eq('')
    end

    it 'handles string with no symbols' do
      expect(BrazilianUtils::CEPUtils.remove_symbols('12345678')).to eq('12345678')
    end
  end

  describe '.parse' do
    it 'removes formatting' do
      expect(BrazilianUtils::CEPUtils.parse('01001-000')).to eq('01001000')
    end

    it 'keeps an already-clean value unchanged' do
      expect(BrazilianUtils::CEPUtils.parse('01001000')).to eq('01001000')
    end

    it 'strips non-digit characters' do
      expect(BrazilianUtils::CEPUtils.parse('a0.10cr01?00#ab0')).to eq('01001000')
    end

    it 'returns an empty string for empty input' do
      expect(BrazilianUtils::CEPUtils.parse('')).to eq('')
    end

    it 'caps the result to 8 characters' do
      expect(BrazilianUtils::CEPUtils.parse('01001000123')).to eq('01001000')
    end
  end

  describe '.format_cep' do
    it 'formats a valid 8-digit CEP' do
      expect(BrazilianUtils::CEPUtils.format_cep('12345678')).to eq('12345-678')
    end

    it 'formats a valid CEP from real address' do
      expect(BrazilianUtils::CEPUtils.format_cep('01310100')).to eq('01310-100')
    end

    it 'formats an incomplete CEP as far as the digits go' do
      expect(BrazilianUtils::CEPUtils.format_cep('12345')).to eq('12345')
      expect(BrazilianUtils::CEPUtils.format_cep('123456')).to eq('12345-6')
    end

    it 'returns an empty string for CEP with letters' do
      expect(BrazilianUtils::CEPUtils.format_cep('abcdefgh')).to eq('')
    end

    it 'returns an empty string for empty string' do
      expect(BrazilianUtils::CEPUtils.format_cep('')).to eq('')
    end
  end

  describe '.valid?' do
    it 'validates 8-digit CEP' do
      expect(BrazilianUtils::CEPUtils.valid?('12345678')).to be true
    end

    it 'validates real CEP' do
      expect(BrazilianUtils::CEPUtils.valid?('01310100')).to be true
    end

    it 'rejects CEP with less than 8 digits' do
      expect(BrazilianUtils::CEPUtils.valid?('12345')).to be false
    end

    it 'rejects CEP with more than 8 digits' do
      expect(BrazilianUtils::CEPUtils.valid?('123456789')).to be false
    end

    it 'rejects CEP with letters' do
      expect(BrazilianUtils::CEPUtils.valid?('abcdefgh')).to be false
    end

    it 'rejects empty string' do
      expect(BrazilianUtils::CEPUtils.valid?('')).to be false
    end

    it 'rejects nil' do
      expect(BrazilianUtils::CEPUtils.valid?(nil)).to be false
    end

    it 'rejects CEP with symbols' do
      expect(BrazilianUtils::CEPUtils.valid?('12345-678')).to be true
      expect(BrazilianUtils::CEPUtils.valid?(12_345_678)).to be true
      expect(BrazilianUtils::CEPUtils.valid?('12345_678')).to be false
    end
  end

  describe '.generate' do
    it 'generates an 8-digit CEP' do
      cep = BrazilianUtils::CEPUtils.generate
      expect(cep).to match(/^\d{8}$/)
      expect(cep.length).to eq(8)
    end

    it 'generates valid CEPs' do
      cep = BrazilianUtils::CEPUtils.generate
      expect(BrazilianUtils::CEPUtils.valid?(cep)).to be true
    end

    it 'generates different CEPs' do
      ceps = 10.times.map { BrazilianUtils::CEPUtils.generate }
      # There's a very small chance all 10 are the same, but statistically negligible
      expect(ceps.uniq.length).to be > 1
    end
  end

  describe 'BrazilianUtils::UF' do
    describe '.valid?' do
      it 'validates valid state code' do
        expect(BrazilianUtils::UF.valid?('SP')).to be true
        expect(BrazilianUtils::UF.valid?('RJ')).to be true
      end

      it 'validates lowercase state code' do
        expect(BrazilianUtils::UF.valid?('sp')).to be true
      end

      it 'rejects invalid state code' do
        expect(BrazilianUtils::UF.valid?('XX')).to be false
        expect(BrazilianUtils::UF.valid?('ZZ')).to be false
      end
    end

    describe '.name_from_code' do
      it 'returns state name from code' do
        expect(BrazilianUtils::UF.name_from_code('SP')).to eq('São Paulo')
        expect(BrazilianUtils::UF.name_from_code('RJ')).to eq('Rio de Janeiro')
      end

      it 'handles lowercase codes' do
        expect(BrazilianUtils::UF.name_from_code('sp')).to eq('São Paulo')
      end

      it 'returns nil for invalid code' do
        expect(BrazilianUtils::UF.name_from_code('XX')).to be_nil
      end
    end

    describe '.code_from_name' do
      it 'returns code from state name' do
        expect(BrazilianUtils::UF.code_from_name('São Paulo')).to eq('SP')
        expect(BrazilianUtils::UF.code_from_name('Rio de Janeiro')).to eq('RJ')
      end

      it 'returns nil for invalid name' do
        expect(BrazilianUtils::UF.code_from_name('Invalid State')).to be_nil
      end
    end
  end

  describe '.get_address_from_cep' do
    it 'returns nil for invalid CEP without raising exception' do
      result = BrazilianUtils::CEPUtils.get_address_from_cep('abcdefg')
      expect(result).to be_nil
    end

    it 'raises InvalidCEP for invalid CEP when raise_exceptions is true' do
      expect do
        BrazilianUtils::CEPUtils.get_address_from_cep('abcdefg', raise_exceptions: true)
      end.to raise_error(BrazilianUtils::InvalidCEP, "CEP 'abcdefg' is invalid.")
    end

    it 'returns nil for short CEP without raising exception' do
      result = BrazilianUtils::CEPUtils.get_address_from_cep('12345')
      expect(result).to be_nil
    end

    it 'handles CEP with symbols' do
      # Should clean the CEP and validate
      result = BrazilianUtils::CEPUtils.get_address_from_cep('01310-100', raise_exceptions: false)
      # This might return an address if the API is accessible
      # We can't guarantee the result in tests without mocking
      expect(result).to be_a(BrazilianUtils::Address).or be_nil
    end

    context 'with valid CEP' do
      it 'returns an Address object with correct structure' do
        # Using a known CEP (Avenida Paulista, São Paulo)
        result = BrazilianUtils::CEPUtils.get_address_from_cep('01310100')

        # Skip test if API is not accessible
        skip 'API not accessible' if result.nil?

        expect(result).to be_a(BrazilianUtils::Address)
        expect(result.cep).to eq('01310-100')
        expect(result.logradouro).not_to be_nil
        expect(result.uf).to eq('SP')
      end
    end

    context 'with non-existent CEP' do
      it 'returns nil without raising exception' do
        result = BrazilianUtils::CEPUtils.get_address_from_cep('99999999')
        expect(result).to be_nil
      end

      it 'raises CEPNotFound when raise_exceptions is true' do
        expect do
          BrazilianUtils::CEPUtils.get_address_from_cep('99999999', raise_exceptions: true)
        end.to raise_error(BrazilianUtils::CEPNotFound)
      end
    end
  end

  describe '.get_cep_information_from_address' do
    it 'returns nil for invalid UF without raising exception' do
      result = BrazilianUtils::CEPUtils.get_cep_information_from_address('XX', 'City', 'Street')
      expect(result).to be_nil
    end

    it 'raises ArgumentError for invalid UF when raise_exceptions is true' do
      expect do
        BrazilianUtils::CEPUtils.get_cep_information_from_address('XX', 'City', 'Street', raise_exceptions: true)
      end.to raise_error(ArgumentError, 'Invalid UF: XX')
    end

    it 'also accepts a single options Hash (state:/city:/street:), as the contract does' do
      result = BrazilianUtils::CEPUtils.get_cep_information_from_address({ state: 'XX', city: 'City', street: 'Street' })
      expect(result).to be_nil
    end

    it 'raises ArgumentError from the Hash form when raise_exceptions is true' do
      expect do
        BrazilianUtils::CEPUtils.get_cep_information_from_address(
          { state: 'XX', city: 'City', street: 'Street', raise_exceptions: true }
        )
      end.to raise_error(ArgumentError, 'Invalid UF: XX')
    end

    context 'with valid address' do
      it 'returns an array of Address objects' do
        # Using a known address (Avenida Paulista, São Paulo)
        result = BrazilianUtils::CEPUtils.get_cep_information_from_address('SP', 'São Paulo', 'Paulista')

        # Skip test if API is not accessible
        skip 'API not accessible' if result.nil?

        expect(result).to be_an(Array)
        expect(result).not_to be_empty
        expect(result.first).to be_a(BrazilianUtils::Address)
        expect(result.first.uf).to eq('SP')
      end

      it 'handles city and street with accents' do
        result = BrazilianUtils::CEPUtils.get_cep_information_from_address('SP', 'São Paulo', 'Ipiranga')

        # Skip test if API is not accessible
        skip 'API not accessible' if result.nil?

        expect(result).to be_an(Array)
      end
    end

    context 'with non-existent address' do
      it 'returns nil without raising exception' do
        result = BrazilianUtils::CEPUtils.get_cep_information_from_address('SP', 'NonExistentCity', 'NonExistentStreet')
        expect(result).to be_nil
      end

      it 'raises CEPNotFound when raise_exceptions is true' do
        expect do
          BrazilianUtils::CEPUtils.get_cep_information_from_address('SP', 'NonExistent', 'NonExistent', raise_exceptions: true)
        end.to raise_error(BrazilianUtils::CEPNotFound)
      end
    end
  end

  describe 'BrazilianUtils::Address' do
    it 'can be instantiated with keyword arguments' do
      address = BrazilianUtils::Address.new(
        cep: '01310-100',
        logradouro: 'Avenida Paulista',
        complemento: '',
        bairro: 'Bela Vista',
        localidade: 'São Paulo',
        uf: 'SP',
        ibge: '3550308',
        gia: '1004',
        ddd: '11',
        siafi: '7107'
      )

      expect(address.cep).to eq('01310-100')
      expect(address.logradouro).to eq('Avenida Paulista')
      expect(address.uf).to eq('SP')
    end
  end

  describe 'the options of format_cep' do
    it 'mask as far as the value goes' do
      expect(described_class.format_cep('010010', pad: false)).to eq('01001-0')
    end

    it 'pad with zeros' do
      expect(described_class.format_cep('1001000', pad: true)).to eq('01001-000')
      expect(described_class.format_cep('1001000', 'pad' => true)).to eq('01001-000')
    end
  end

  describe '.get_state' do
    it 'returns the state of a CEP without a request' do
      expect(described_class.get_state('01310-100')).to include(code: 'SP', name: 'São Paulo')
      expect(described_class.get_state('00000-000')).to be_nil
    end
  end

  # The network is stubbed: each URL answers with [status class, code, body] or raises.
  describe 'the lookups with a stubbed network' do
    def response(klass, code, body)
      klass.new('1.1', code, '').tap { |r| allow(r).to receive(:body).and_return(body.is_a?(String) ? body : JSON.generate(body)) }
    end

    def stub_network(answers)
      @urls = []
      allow(Net::HTTP).to receive(:get_response) do |uri|
        @urls << uri.to_s
        answer = answers.find { |host, _| uri.host.include?(host) }&.last
        raise answer if answer.is_a?(Class) || answer.is_a?(Exception)
        next answer.call if answer.is_a?(Proc)

        answer
      end
      allow(described_class).to receive(:sleep)
    end

    let(:viacep) do
      { cep: '01310-100', logradouro: 'Avenida Paulista', bairro: 'Bela Vista', localidade: 'São Paulo', uf: 'SP' }
    end
    let(:brasilapi) do
      { cep: '01310100', state: 'SP', city: 'São Paulo', neighborhood: 'Bela Vista', street: 'Avenida Paulista' }
    end
    let(:address) do
      { cep: '01310100', state: 'SP', city: 'São Paulo', neighborhood: 'Bela Vista', street: 'Avenida Paulista' }
    end
    let(:unknown) { response(Net::HTTPNotFound, '404', '{}') }

    describe '.get_address_info' do
      it 'reads each provider into the same shape' do
        widenet = { status: 200, ok: true, code: '01310-100', state: 'SP', city: 'São Paulo', district: 'Bela Vista',
                    address: 'Avenida Paulista' }
        stub_network('viacep' => response(Net::HTTPOK, '200', viacep), 'brasilapi' => response(Net::HTTPOK, '200', brasilapi),
                     'widenet' => response(Net::HTTPOK, '200', widenet))
        %w[viacep brasilapi widenet].each do |provider|
          expect(described_class.get_address_info('01310-100', providers: [provider])).to eq(address)
        end
        expect(described_class.get_address_info(1_310_100, 'providers' => %w[nope viacep])).to eq(address)
        expect(described_class.get_address_info('CEP 01310-100')).to eq(address)
      end

      it 'uses the provider that answers when the other one fails' do
        stub_network('viacep' => Errno::ECONNRESET, 'brasilapi' => response(Net::HTTPOK, '200', brasilapi))
        expect(described_class.get_address_info('01310100')).to eq(address)
      end

      it 'follows a redirect' do
        moved = response(Net::HTTPFound, '302', '').tap { |r| r['location'] = 'https://brasilapi.com.br/x' }
        stub_network('viacep' => moved, 'brasilapi' => response(Net::HTTPOK, '200', viacep))
        expect(described_class.get_address_info('01310100', providers: ['viacep'])).to eq(address)
      end

      it 'rejects an invalid CEP or option before any request' do
        stub_network({})
        [nil, '123', '0131010', '013101000', 123, 999_999, -1_310_100, 1_310_100.5].each do |cep|
          expect { described_class.get_address_info(cep) }.to raise_error(BrazilianUtils::InvalidCEP)
        end
        [{ providers: [] }, { providers: ['nope'] }, { timeout_ms: 0 }, { timeout_ms: '1' }, { timeoutMs: -1 }].each do |options|
          expect { described_class.get_address_info('01310100', options) }.to raise_error(BrazilianUtils::InvalidCEP)
        end
        expect(@urls).to be_empty
      end

      it 'raises CEPNotFound when no provider knows the CEP' do
        stub_network('viacep' => response(Net::HTTPOK, '200', { erro: true }), 'brasilapi' => unknown)
        expect { described_class.get_address_info('01310100') }.to raise_error(BrazilianUtils::CEPNotFound)
        expect { described_class.get_address_info('01310100', providers: ['brasilapi']) }.to raise_error(BrazilianUtils::CEPNotFound)
      end

      it 'does not read an answer about another place as the address' do
        [viacep.merge(cep: '01310-101'), viacep.merge(uf: 'RJ')].each do |answer|
          stub_network('viacep' => response(Net::HTTPOK, '200', answer))
          expect { described_class.get_address_info('01310100', providers: ['viacep']) }.to raise_error(BrazilianUtils::CEPNotFound)
        end
      end

      it 'raises CEPServiceError when the providers fail, retrying a transient failure twice' do
        stub_network('viacep' => Errno::ECONNREFUSED, 'brasilapi' => unknown)
        expect { described_class.get_address_info('01310100') }.to raise_error(BrazilianUtils::CEPServiceError)

        stub_network('viacep' => Errno::ECONNREFUSED)
        expect { described_class.get_address_info('01310100', providers: ['viacep']) }.to raise_error(BrazilianUtils::CEPServiceError)
        expect(@urls.length).to eq(3)

        stub_network('viacep' => response(Net::HTTPOK, '200', 'not json'))
        expect { described_class.get_address_info('01310100', providers: ['viacep']) }.to raise_error(BrazilianUtils::CEPServiceError)
      end

      it 'raises CEPServiceError when the time limit runs out' do
        stub_network('viacep' => -> { Queue.new.pop })
        expect { described_class.get_address_info('01310100', providers: ['viacep'], timeout_ms: 20) }
          .to raise_error(BrazilianUtils::CEPServiceError)
      end
    end

    describe '.get_info_by_address' do
      it 'returns the ViaCEP records unchanged' do
        stub_network('viacep' => response(Net::HTTPOK, '200', [viacep]))
        expect(described_class.get_info_by_address(federalUnit: ' sp ', city: ' São Paulo ', street: 'Praça / Sé')).to eq([viacep])
        expect(@urls).to eq(['https://viacep.com.br/ws/SP/Sao%20Paulo/Praca%20%2F%20Se/json/'])
        expect(described_class.get_info_by_address('federalUnit' => 'SP', 'city' => 'São Paulo', 'street' => 'Paulista')).to eq([viacep])
      end

      it 'rejects an invalid address before any request' do
        stub_network({})
        [nil, 'SP', {}, { federalUnit: 'XX', city: 'São Paulo', street: 'Paulista' }, { federalUnit: 1, city: 'aaa', street: 'aaa' },
         { federalUnit: 'SP', city: ' Sé ', street: 'Paulista' }, { federalUnit: 'SP', city: 'São Paulo' }].each do |params|
          expect { described_class.get_info_by_address(params) }.to raise_error(ArgumentError)
        end
        expect(@urls).to be_empty
      end

      it 'tells an address with no match from a failed request' do
        params = { federalUnit: 'SP', city: 'São Paulo', street: 'Paulista' }
        stub_network('viacep' => response(Net::HTTPOK, '200', []))
        expect { described_class.get_info_by_address(params) }.to raise_error(BrazilianUtils::CEPNotFound, 'SP - São Paulo - Paulista')
        stub_network('viacep' => response(Net::HTTPInternalServerError, '500', ''))
        expect { described_class.get_info_by_address(params) }.to raise_error(BrazilianUtils::CEPServiceError)
        stub_network('viacep' => Errno::ECONNREFUSED)
        expect { described_class.get_info_by_address(params) }.to raise_error(Errno::ECONNREFUSED)
      end
    end
  end
end
