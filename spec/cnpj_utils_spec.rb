require 'spec_helper'

describe BrazilianUtils::CNPJUtils do
  describe '.remove_symbols and .sieve' do
    it 'removes dots, slashes, and dashes from CNPJ' do
      expect(BrazilianUtils::CNPJUtils.remove_symbols('12.345/6789-01')).to eq('12345678901')
    end

    it 'removes symbols from another format' do
      expect(BrazilianUtils::CNPJUtils.remove_symbols('98/76.543-2101')).to eq('98765432101')
    end

    it 'sieve method works the same as remove_symbols' do
      expect(BrazilianUtils::CNPJUtils.sieve('12.345/6789-01')).to eq('12345678901')
    end

    it 'handles CNPJ with no symbols' do
      expect(BrazilianUtils::CNPJUtils.remove_symbols('12345678901234')).to eq('12345678901234')
    end

    it 'returns empty string for nil' do
      expect(BrazilianUtils::CNPJUtils.remove_symbols(nil)).to eq('')
    end
  end

  describe '.display' do
    it 'formats valid 14-digit CNPJ' do
      expect(BrazilianUtils::CNPJUtils.display('12345678901234')).to eq('12.345.678/9012-34')
    end

    it 'formats another valid CNPJ' do
      expect(BrazilianUtils::CNPJUtils.display('98765432100100')).to eq('98.765.432/1001-00')
    end

    it 'returns nil for CNPJ with all same digits' do
      expect(BrazilianUtils::CNPJUtils.display('00000000000000')).to be_nil
      expect(BrazilianUtils::CNPJUtils.display('11111111111111')).to be_nil
    end

    it 'returns nil for CNPJ with wrong length' do
      expect(BrazilianUtils::CNPJUtils.display('123456789012')).to be_nil
      expect(BrazilianUtils::CNPJUtils.display('123456789012345')).to be_nil
    end

    it 'returns nil for CNPJ with non-digits' do
      expect(BrazilianUtils::CNPJUtils.display('1234567890123A')).to be_nil
    end
  end

  describe '.format_cnpj' do
    it 'formats valid CNPJ' do
      expect(BrazilianUtils::CNPJUtils.format_cnpj('03560714000142')).to eq('03.560.714/0001-42')
    end

    it 'formats a CNPJ with wrong check digits' do
      expect(BrazilianUtils::CNPJUtils.format_cnpj('98765432100100')).to eq('98.765.432/1001-00')
    end

    it 'formats an incomplete CNPJ as far as the digits go' do
      expect(BrazilianUtils::CNPJUtils.format_cnpj('123456789012')).to eq('12.345.678/9012')
      expect(BrazilianUtils::CNPJUtils.format_cnpj('')).to eq('')
    end

    it 'formats a CNPJ with all same digits' do
      expect(BrazilianUtils::CNPJUtils.format_cnpj('00000000000000')).to eq('00.000.000/0000-00')
    end
  end

  describe '.validate' do
    it 'validates correct CNPJ' do
      expect(BrazilianUtils::CNPJUtils.validate('03560714000142')).to be true
    end

    it 'rejects incorrect CNPJ' do
      expect(BrazilianUtils::CNPJUtils.validate('00111222000133')).to be false
    end

    it 'rejects CNPJ with all same digits' do
      expect(BrazilianUtils::CNPJUtils.validate('00000000000000')).to be false
      expect(BrazilianUtils::CNPJUtils.validate('11111111111111')).to be false
      expect(BrazilianUtils::CNPJUtils.validate('22222222222222')).to be false
    end

    it 'rejects CNPJ with wrong length' do
      expect(BrazilianUtils::CNPJUtils.validate('123456789012')).to be false
      expect(BrazilianUtils::CNPJUtils.validate('123456789012345')).to be false
    end

    it 'rejects CNPJ with non-digits' do
      expect(BrazilianUtils::CNPJUtils.validate('1234567890123A')).to be false
    end

    it 'rejects empty string' do
      expect(BrazilianUtils::CNPJUtils.validate('')).to be false
    end
  end

  describe '.valid?' do
    it 'validates correct CNPJ' do
      expect(BrazilianUtils::CNPJUtils.valid?('03560714000142')).to be true
    end

    it 'rejects incorrect CNPJ' do
      expect(BrazilianUtils::CNPJUtils.valid?('00111222000133')).to be false
    end

    it 'rejects non-string input' do
      expect(BrazilianUtils::CNPJUtils.valid?(nil)).to be false
      expect(BrazilianUtils::CNPJUtils.valid?(3560714000142)).to be false
    end

    it 'validates multiple known valid CNPJs' do
      valid_cnpjs = [
        '03560714000142',
        '11222333000181',
        '11444777000161'
      ]

      valid_cnpjs.each do |cnpj|
        expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be(true), "Expected #{cnpj} to be valid"
      end
    end

    it 'rejects multiple known invalid CNPJs' do
      invalid_cnpjs = [
        '00111222000133',
        '11222333000180',
        '11444777000160',
        '00000000000000',
        '12345678901234'
      ]

      invalid_cnpjs.each do |cnpj|
        expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be(false), "Expected #{cnpj} to be invalid"
      end
    end
  end

  describe '.generate' do
    it 'generates valid CNPJ with default branch' do
      cnpj = BrazilianUtils::CNPJUtils.generate
      expect(cnpj).to match(/^\d{14}$/)
      expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be true
    end

    it 'generates valid CNPJ with specified branch' do
      cnpj = BrazilianUtils::CNPJUtils.generate(branch: 1234)
      expect(cnpj).to match(/^\d{14}$/)
      expect(cnpj[8..11]).to eq('1234')
      expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be true
    end

    it 'generates valid CNPJ with branch 1' do
      cnpj = BrazilianUtils::CNPJUtils.generate(branch: 1)
      expect(cnpj[8..11]).to eq('0001')
      expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be true
    end

    it 'generates valid CNPJ with branch 0 (converts to 1)' do
      cnpj = BrazilianUtils::CNPJUtils.generate(branch: 0)
      expect(cnpj[8..11]).to eq('0001')
      expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be true
    end

    it 'handles branch numbers greater than 9999' do
      cnpj = BrazilianUtils::CNPJUtils.generate(branch: 12345)
      # 12345 % 10000 = 2345
      expect(cnpj[8..11]).to eq('2345')
      expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be true
    end

    it 'generates different CNPJs on multiple calls' do
      cnpjs = 10.times.map { BrazilianUtils::CNPJUtils.generate }
      expect(cnpjs.uniq.length).to be > 1
    end

    it 'all generated CNPJs are valid' do
      10.times do
        cnpj = BrazilianUtils::CNPJUtils.generate
        expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be true
      end
    end
  end

  describe '.parse' do
    it 'removes formatting' do
      expect(BrazilianUtils::CNPJUtils.parse('46.843.485/0001-86')).to eq('46843485000186')
    end

    it 'strips non-digit characters' do
      expect(BrazilianUtils::CNPJUtils.parse('46.?ABC843.485/0001-86abc')).to eq('46843485000186')
    end

    it 'returns an empty string for empty input' do
      expect(BrazilianUtils::CNPJUtils.parse('')).to eq('')
    end

    it 'caps the result to 14 characters' do
      expect(BrazilianUtils::CNPJUtils.parse('46843485000186123')).to eq('46843485000186')
    end

    it 'keeps letters upper-cased with version: 2' do
      expect(BrazilianUtils::CNPJUtils.parse('12.ABC.345/01DE-35', version: 2)).to eq('12ABC34501DE35')
    end
  end

  describe 'integration tests' do
    it 'can format a generated CNPJ' do
      cnpj = BrazilianUtils::CNPJUtils.generate
      formatted = BrazilianUtils::CNPJUtils.format_cnpj(cnpj)
      expect(formatted).to match(/^\d{2}\.\d{3}\.\d{3}\/\d{4}-\d{2}$/)
    end

    it 'can validate after removing symbols' do
      dirty_cnpj = '03.560.714/0001-42'
      clean_cnpj = BrazilianUtils::CNPJUtils.remove_symbols(dirty_cnpj)
      expect(BrazilianUtils::CNPJUtils.valid?(clean_cnpj)).to be true
    end

    it 'complete workflow: generate, format, clean, validate' do
      # Generate
      cnpj = BrazilianUtils::CNPJUtils.generate(branch: 42)
      expect(BrazilianUtils::CNPJUtils.valid?(cnpj)).to be true

      # Format
      formatted = BrazilianUtils::CNPJUtils.format_cnpj(cnpj)
      expect(formatted).not_to be_nil

      # Clean
      cleaned = BrazilianUtils::CNPJUtils.remove_symbols(formatted)
      expect(cleaned).to eq(cnpj)

      # Validate
      expect(BrazilianUtils::CNPJUtils.valid?(cleaned)).to be true
    end
  end

  describe 'edge cases' do
    it 'handles CNPJ with leading zeros' do
      expect(BrazilianUtils::CNPJUtils.valid?('00000000000191')).to be true
    end

    it 'rejects CNPJ with wrong check digits' do
      expect(BrazilianUtils::CNPJUtils.valid?('03560714000143')).to be false
      expect(BrazilianUtils::CNPJUtils.valid?('03560714000141')).to be false
    end
  end

  describe 'private methods' do
    it 'does not expose hashdigit' do
      expect(BrazilianUtils::CNPJUtils).not_to respond_to(:hashdigit)
    end

    it 'does not expose checksum' do
      expect(BrazilianUtils::CNPJUtils).not_to respond_to(:checksum)
    end

    it 'does not expose the v2 helpers' do
      expect(BrazilianUtils::CNPJUtils).not_to respond_to(:v2_hashdigit)
      expect(BrazilianUtils::CNPJUtils).not_to respond_to(:v2_char_value)
      expect(BrazilianUtils::CNPJUtils).not_to respond_to(:valid_v2?)
      expect(BrazilianUtils::CNPJUtils).not_to respond_to(:generate_v2)
    end
  end

  describe 'v2 (alphanumeric, IN RFB 2.119)' do
    describe '.valid? with version: 2' do
      it 'accepts a check-digit-correct alphanumeric CNPJ' do
        expect(BrazilianUtils::CNPJUtils.valid?('12ABC345000188', version: 2)).to be true
      end

      it 'is case-insensitive' do
        expect(BrazilianUtils::CNPJUtils.valid?('12abc345000188', version: 2)).to be true
      end

      it 'rejects wrong check digits' do
        expect(BrazilianUtils::CNPJUtils.valid?('12ABC345000199', version: 2)).to be false
      end

      it 'rejects a character outside 0-9A-Z' do
        expect(BrazilianUtils::CNPJUtils.valid?('12AB#345000188', version: 2)).to be false
      end

      it 'rejects the wrong length' do
        expect(BrazilianUtils::CNPJUtils.valid?('12ABC34500018', version: 2)).to be false
      end
    end

    describe '.valid? default/v1 behavior is unaffected' do
      it 'still rejects an alphanumeric CNPJ under the default (v1) check' do
        expect(BrazilianUtils::CNPJUtils.valid?('12ABC345000188')).to be false
      end
    end

    describe '.generate with version: 2' do
      it 'round-trips through .valid? with version: 2' do
        cnpj = BrazilianUtils::CNPJUtils.generate(version: 2)
        expect(cnpj).to match(/\A[0-9A-Z]{14}\z/)
        expect(BrazilianUtils::CNPJUtils.valid?(cnpj, version: 2)).to be true
      end

      it 'uses the given branch' do
        cnpj = BrazilianUtils::CNPJUtils.generate(branch: 42, version: 2)
        expect(cnpj[8, 4]).to eq('0042')
        expect(BrazilianUtils::CNPJUtils.valid?(cnpj, version: 2)).to be true
      end

      it 'generates different CNPJs on multiple calls' do
        cnpjs = 10.times.map { BrazilianUtils::CNPJUtils.generate(version: 2) }
        expect(cnpjs.uniq.length).to be > 1
      end
    end
  end

  describe 'the options of format_cnpj' do
    it 'mask as far as the value goes' do
      expect(described_class.format_cnpj('123456', pad: false)).to eq('12.345.6')
    end

    it 'pad with zeros' do
      expect(described_class.format_cnpj('191', pad: true)).to eq('00.000.000/0001-91')
      expect(described_class.format_cnpj('191', 'pad' => true)).to eq('00.000.000/0001-91')
    end
  end

  describe 'an alphanumeric CNPJ' do
    it 'is masked with version: 2' do
      expect(described_class.format_cnpj('12abc34501de35', version: 2)).to eq('12.ABC.345/01DE-35')
    end

    it 'is generated for a branch' do
      cnpj = described_class.generate(version: 2, branch: 2)
      expect(cnpj[8, 4]).to eq('0002')
      expect(described_class.valid?(cnpj, version: 2)).to be true
    end
  end

  describe '.get_info' do
    it 'splits the CNPJ' do
      expect(described_class.get_info('12.345.678/0001-95')).to eq(
        root: '12345678', branch: '0001', checkDigits: '95', isInitialHeadquarters: true
      )
    end

    it 'only reads an alphanumeric CNPJ with version: 2' do
      expect(described_class.get_info('12.ABC.345/01DE-35')).to be_nil
      expect(described_class.get_info('12.ABC.345/01DE-35', version: 2)).to include(root: '12ABC345', branch: '01DE')
    end
  end

  describe 'the options of valid?' do
    it 'reads the version from a keyword or from a Hash' do
      [{ version: 2 }, { 'version' => 2 }].each do |options|
        expect(described_class.valid?('12ABC34501DE35', options)).to be true
        expect(described_class.valid?('12ABC34501DE36', options)).to be false
      end
      expect(described_class.valid?('12ABC34501DE35', version: 2)).to be true
      [nil, {}, { version: 1 }].each { |options| expect(described_class.valid?('12ABC34501DE35', options)).to be false }
    end
  end

  describe 'values that are not a CNPJ' do
    it 'format to an empty string with options, and have no info' do
      [nil, 1.5, -1, '', '---'].each { |value| expect(described_class.format_cnpj(value, pad: true)).to eq('') }
      expect(described_class.get_info(12_345_678_000_195)).to be_nil
    end
  end

  describe 'a masked CNPJ' do
    it 'is valid with separators between the groups only' do
      expect(described_class.valid?('03.560.714/0001-42')).to be true
      expect(described_class.valid?(' 03 560 714 0001 42 ')).to be true
      expect(described_class.valid?('0.3560714000142')).to be false
      expect(described_class.valid?('12.abc.345/01de-35', version: 2)).to be true
      expect(described_class.valid?('00.000.000/0000-00', version: 2)).to be false
    end
  end
end
