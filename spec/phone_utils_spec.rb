require 'spec_helper'

RSpec.describe BrazilianUtils::PhoneUtils do
  describe '.format_phone' do
    context 'with the default (subscriber-number / "sn") mask' do
      it 'formats a 9-digit mobile subscriber number' do
        expect(described_class.format_phone('988887777')).to eq('98888-7777')
      end

      it 'formats a partial (8-digit) number as far as it goes' do
        expect(described_class.format_phone('98888777')).to eq('98888-777')
      end

      it 'returns an empty string for empty input' do
        expect(described_class.format_phone('')).to eq('')
      end

      it 'ignores a DDD under the default mask (keeps only the first 9 digits)' do
        expect(described_class.format_phone('1130000000')).to eq('11300-0000')
      end

      it 'returns an empty string for nil' do
        expect(described_class.format_phone(nil)).to eq('')
      end
    end

    context 'with the :ddd mask' do
      it 'formats an 11-digit mobile number' do
        expect(described_class.format_phone('11994029275', mask: :ddd)).to eq('(11) 99402-9275')
      end

      it 'formats a 10-digit landline number' do
        expect(described_class.format_phone('1635014415', mask: :ddd)).to eq('(16) 3501-4415')
      end

      it 'formats an incomplete number' do
        expect(described_class.format_phone('333333', mask: :ddd)).to eq('(33) 3333')
        expect(described_class.format_phone('333333', mask: :nanp)).to eq('(33) 3333')
      end
    end

    context 'with the :e164 mask' do
      it 'prefixes +55 with no separators' do
        expect(described_class.format_phone('11994029275', mask: :e164)).to eq('+5511994029275')
      end
    end

    context 'with the :international mask' do
      it 'formats with +55, DDD and a hyphen' do
        expect(described_class.format_phone('11994029275', mask: :international)).to eq('+55 11 99402-9275')
      end
    end

    it 'has an alias method .format' do
      expect(described_class.format('988887777')).to eq('98888-7777')
    end
  end

  describe '.is_valid' do
    context 'when validating mobile numbers (without type specified)' do
      it 'validates 11-digit mobile number' do
        expect(described_class.is_valid('11994029275')).to be true
      end

      it 'validates mobile with DDD 21' do
        expect(described_class.is_valid('21987654321')).to be true
      end

      it 'validates mobile with DDD 85' do
        expect(described_class.is_valid('85912345678')).to be true
      end

      it 'validates mobile with DDD 11 and 9 prefix' do
        expect(described_class.is_valid('11999887766')).to be true
      end

      it 'validates mobile with all digits different' do
        expect(described_class.is_valid('12987654321')).to be true
      end

      it 'validates mobile with DDD 99' do
        expect(described_class.is_valid('99987654321')).to be true
      end

      it 'accepts a leading +55 country code' do
        expect(described_class.is_valid('+5511994029275')).to be true
      end

      it 'accepts a leading 0055 country code' do
        expect(described_class.is_valid('005511994029275')).to be true
      end
    end

    context 'when validating landline numbers (without type specified)' do
      it 'validates 10-digit landline number' do
        expect(described_class.is_valid('1635014415')).to be true
      end

      it 'validates landline starting with 2' do
        expect(described_class.is_valid('1122334455')).to be true
      end

      it 'validates landline starting with 3' do
        expect(described_class.is_valid('2133445566')).to be true
      end

      it 'validates landline starting with 4' do
        expect(described_class.is_valid('8544556677')).to be true
      end

      it 'validates landline starting with 5' do
        expect(described_class.is_valid('4755667788')).to be true
      end

      it 'validates landline with DDD 11' do
        expect(described_class.is_valid('1130001234')).to be true
      end
    end

    context 'when validating with specific type :mobile' do
      it 'validates mobile number' do
        expect(described_class.is_valid('11994029275', :mobile)).to be true
      end

      it 'rejects landline as mobile' do
        expect(described_class.is_valid('1635014415', :mobile)).to be false
      end

      it 'rejects invalid number as mobile' do
        expect(described_class.is_valid('123456', :mobile)).to be false
      end

      it 'validates with string "mobile"' do
        expect(described_class.is_valid('11994029275', 'mobile')).to be true
      end
    end

    context 'when validating with specific type :landline' do
      it 'validates landline number' do
        expect(described_class.is_valid('1635014415', :landline)).to be true
      end

      it 'rejects mobile as landline' do
        expect(described_class.is_valid('11994029275', :landline)).to be false
      end

      it 'rejects invalid number as landline' do
        expect(described_class.is_valid('123456', :landline)).to be false
      end

      it 'validates with string "landline"' do
        expect(described_class.is_valid('1635014415', 'landline')).to be true
      end
    end

    context 'when validation fails' do
      it 'rejects too short number' do
        expect(described_class.is_valid('123456')).to be false
      end

      it 'rejects too long number' do
        expect(described_class.is_valid('123456789012')).to be false
      end

      it 'rejects mobile with DDD starting with 0' do
        expect(described_class.is_valid('01987654321')).to be false
      end

      it 'rejects mobile with second digit 0' do
        expect(described_class.is_valid('10987654321')).to be false
      end

      it 'rejects landline with DDD starting with 0' do
        expect(described_class.is_valid('0135014415')).to be false
      end

      it 'accepts landline with digit 6 after DDD' do
        expect(described_class.is_valid('1166778899')).to be true
      end

      it 'rejects landline with digit 7 after DDD' do
        expect(described_class.is_valid('1177889900')).to be false
      end

      it 'rejects landline with digit 8 after DDD' do
        expect(described_class.is_valid('1188990011')).to be false
      end

      it 'rejects landline with digit 9 after DDD (would be mobile without 11 digits)' do
        expect(described_class.is_valid('1199001122')).to be false
      end

      it 'rejects mobile without 7, 8 or 9 after DDD' do
        expect(described_class.is_valid('11687654321')).to be false
        expect(described_class.is_valid('11887654321')).to be true
        expect(described_class.is_valid('11787654321')).to be true
      end

      it 'rejects a DDD that is not in use' do
        expect(described_class.is_valid('20987654321')).to be false
        expect(described_class.is_valid('2334567890')).to be false
      end

      it 'rejects letters' do
        expect(described_class.is_valid('Tel. 11987654321')).to be false
        expect(described_class.is_valid_mobile('11987654321a')).to be false
        expect(described_class.is_valid_service('190x')).to be false
      end

      it 'rejects empty string' do
        expect(described_class.is_valid('')).to be false
      end

      it 'rejects nil' do
        expect(described_class.is_valid(nil)).to be false
      end

      it 'rejects numeric input' do
        expect(described_class.is_valid(11994029275)).to be false
      end

      it 'rejects alphabetic characters' do
        expect(described_class.is_valid('11ABC029275')).to be false
      end
    end

    it 'has an alias method .valid?' do
      expect(described_class.valid?('11994029275')).to be true
    end
  end

  describe '.parse' do
    it 'strips a masked mobile number' do
      expect(described_class.parse('(11) 98888-7777')).to eq('11988887777')
    end

    it 'keeps a 9-digit number without a DDD' do
      expect(described_class.parse('98888-7777')).to eq('988887777')
    end

    it 'strips a leading +55 country code' do
      expect(described_class.parse('+55 11 98888-7777')).to eq('11988887777')
    end

    it 'strips a leading 0055 country code' do
      expect(described_class.parse('005511988887777')).to eq('11988887777')
    end

    it 'strips a bare leading 55 country code from a landline' do
      expect(described_class.parse('551130000000')).to eq('1130000000')
    end

    it 'treats a leading 55 as a DDD when only 11 digits remain' do
      expect(described_class.parse('55988887777')).to eq('55988887777')
    end

    it 'keeps a service number as-is' do
      expect(described_class.parse('0800 123 4567')).to eq('08001234567')
    end

    it 'caps the result to 11 digits' do
      expect(described_class.parse('11988887777123')).to eq('11988887777')
    end

    it 'returns an empty string for empty input' do
      expect(described_class.parse('')).to eq('')
    end
  end

  describe '.is_valid_mobile / .valid_mobile?' do
    it 'validates a masked mobile number' do
      expect(described_class.is_valid_mobile('(11) 98765-4321')).to be true
    end

    it 'validates with a country code' do
      expect(described_class.is_valid_mobile('+55 11 98765-4321')).to be true
    end

    it 'validates an unmasked number with country code' do
      expect(described_class.is_valid_mobile('5511987654321')).to be true
    end

    it 'rejects a landline' do
      expect(described_class.is_valid_mobile('1130000000')).to be false
    end

    it 'rejects a 10-digit number' do
      expect(described_class.is_valid_mobile('1198765432')).to be false
    end

    it 'rejects an empty string' do
      expect(described_class.is_valid_mobile('')).to be false
    end

    it 'has an alias .valid_mobile?' do
      expect(described_class.valid_mobile?('11987654321')).to be true
    end
  end

  describe '.is_valid_landline / .valid_landline?' do
    it 'validates a masked landline number' do
      expect(described_class.is_valid_landline('(11) 3000-0000')).to be true
    end

    it 'validates an unmasked landline number' do
      expect(described_class.is_valid_landline('1130000000')).to be true
    end

    it 'validates with a country code' do
      expect(described_class.is_valid_landline('+55 11 3000-0000')).to be true
    end

    it 'rejects a mobile number' do
      expect(described_class.is_valid_landline('11987654321')).to be false
    end

    it 'rejects a 9-digit number' do
      expect(described_class.is_valid_landline('113000000')).to be false
    end

    it 'rejects an empty string' do
      expect(described_class.is_valid_landline('')).to be false
    end

    it 'has an alias .valid_landline?' do
      expect(described_class.valid_landline?('1130000000')).to be true
    end
  end

  describe '.is_valid_service / .valid_service?' do
    it 'validates an 0800 number' do
      expect(described_class.is_valid_service('08001234567')).to be true
    end

    it 'validates a masked 0800 number' do
      expect(described_class.is_valid_service('0800 123 4567')).to be true
    end

    it 'validates an abbreviated 4004 number' do
      expect(described_class.is_valid_service('40041234')).to be true
    end

    it 'rejects a mobile number' do
      expect(described_class.is_valid_service('11987654321')).to be false
    end

    it 'rejects a too-short 0800-like number' do
      expect(described_class.is_valid_service('0800123456')).to be false
    end

    it 'rejects a non-Brazilian short code' do
      expect(described_class.is_valid_service('911')).to be false
    end

    it 'rejects an empty string' do
      expect(described_class.is_valid_service('')).to be false
    end

    it 'has an alias .valid_service?' do
      expect(described_class.valid_service?('08001234567')).to be true
    end
  end

  describe '.remove_symbols_phone' do
    it 'removes parentheses from phone number' do
      expect(described_class.remove_symbols_phone('(11)994029275')).to eq('11994029275')
    end

    it 'removes hyphens from phone number' do
      expect(described_class.remove_symbols_phone('11-99402-9275')).to eq('11994029275')
    end

    it 'removes plus sign from phone number' do
      expect(described_class.remove_symbols_phone('+5511994029275')).to eq('5511994029275')
    end

    it 'removes spaces from phone number' do
      expect(described_class.remove_symbols_phone('11 99402 9275')).to eq('11994029275')
    end

    it 'removes all common symbols' do
      expect(described_class.remove_symbols_phone('+55 (11) 99402-9275')).to eq('5511994029275')
    end

    it 'removes symbols from landline' do
      expect(described_class.remove_symbols_phone('(16) 3501-4415')).to eq('1635014415')
    end

    it 'returns unchanged string if no symbols' do
      expect(described_class.remove_symbols_phone('11994029275')).to eq('11994029275')
    end

    it 'returns empty string for empty input' do
      expect(described_class.remove_symbols_phone('')).to eq('')
    end

    it 'returns empty string for nil input' do
      expect(described_class.remove_symbols_phone(nil)).to eq('')
    end

    it 'returns empty string for non-string input' do
      expect(described_class.remove_symbols_phone(123)).to eq('')
    end

    it 'has an alias method .remove_symbols' do
      expect(described_class.remove_symbols('(11)99402-9275')).to eq('11994029275')
    end

    it 'has an alias method .sieve' do
      expect(described_class.sieve('(11)99402-9275')).to eq('11994029275')
    end
  end

  describe '.generate' do
    context 'when generating with default (random type)' do
      it 'generates a valid phone number' do
        phone = described_class.generate
        expect(described_class.is_valid(phone)).to be true
      end

      it 'generates a 10 or 11 digit phone number' do
        phone = described_class.generate
        expect([10, 11]).to include(phone.length)
      end

      it 'generates different numbers on multiple calls' do
        phones = 10.times.map { described_class.generate }
        expect(phones.uniq.length).to be > 1
      end
    end

    context 'when generating mobile explicitly' do
      it 'generates a valid mobile number' do
        phone = described_class.generate(:mobile)
        expect(described_class.is_valid(phone, :mobile)).to be true
      end

      it 'generates an 11-digit number' do
        phone = described_class.generate(:mobile)
        expect(phone.length).to eq(11)
      end

      it 'generates number with 9 as 3rd digit' do
        phone = described_class.generate(:mobile)
        expect(phone[2]).to eq('9')
      end

      it 'generates with string "mobile"' do
        phone = described_class.generate('mobile')
        expect(described_class.is_valid(phone, :mobile)).to be true
      end

      it 'generates different mobile numbers' do
        phones = 10.times.map { described_class.generate(:mobile) }
        expect(phones.uniq.length).to be > 1
      end
    end

    context 'when generating landline explicitly' do
      it 'generates a valid landline number' do
        phone = described_class.generate(:landline)
        expect(described_class.is_valid(phone, :landline)).to be true
      end

      it 'generates a 10-digit number' do
        phone = described_class.generate(:landline)
        expect(phone.length).to eq(10)
      end

      it 'generates number with 2-5 as 3rd digit' do
        phone = described_class.generate(:landline)
        expect(['2', '3', '4', '5']).to include(phone[2])
      end

      it 'generates with string "landline"' do
        phone = described_class.generate('landline')
        expect(described_class.is_valid(phone, :landline)).to be true
      end

      it 'generates different landline numbers' do
        phones = 10.times.map { described_class.generate(:landline) }
        expect(phones.uniq.length).to be > 1
      end
    end

    context 'when verifying generated numbers can be formatted' do
      it 'can format generated mobile with the :ddd mask' do
        phone = described_class.generate(:mobile)
        formatted = described_class.format_phone(phone, mask: :ddd)
        expect(formatted).to match(/^\(\d{2}\) \d{5}-\d{4}$/)
      end

      it 'can format generated landline with the :ddd mask' do
        phone = described_class.generate(:landline)
        formatted = described_class.format_phone(phone, mask: :ddd)
        expect(formatted).to match(/^\(\d{2}\) \d{4}-\d{4}$/)
      end
    end
  end

  describe '.remove_international_dialing_code' do
    context 'when removing international code' do
      it 'removes 55 from phone with country code' do
        expect(described_class.remove_international_dialing_code('5511994029275')).to eq('11994029275')
      end

      it 'removes +55 from phone with country code' do
        expect(described_class.remove_international_dialing_code('+5511994029275')).to eq('11994029275')
      end

      it 'removes 55 from landline with country code' do
        expect(described_class.remove_international_dialing_code('551635014415')).to eq('1635014415')
      end

      it 'removes +55 from landline with country code' do
        expect(described_class.remove_international_dialing_code('+551635014415')).to eq('1635014415')
      end

      it 'removes only first occurrence of 55' do
        expect(described_class.remove_international_dialing_code('555511994029275')).to eq('5511994029275')
      end
    end

    context 'when not removing code' do
      it 'keeps number without international code' do
        expect(described_class.remove_international_dialing_code('11994029275')).to eq('11994029275')
      end

      it 'keeps landline without international code' do
        expect(described_class.remove_international_dialing_code('1635014415')).to eq('1635014415')
      end

      it 'keeps number with spaces (length check fails)' do
        expect(described_class.remove_international_dialing_code('+55 11 99402-9275')).to eq('+55 11 99402-9275')
      end

      it 'keeps short number even with 55 in it' do
        expect(described_class.remove_international_dialing_code('5512345')).to eq('5512345')
      end

      it 'keeps number if removing would make it <= 11 chars' do
        # 13 chars total, but with spaces removed would be exactly 11
        # However, the function checks original length without spaces
        number = '5511994029275'  # 13 chars, removing 55 = 11 chars
        expect(described_class.remove_international_dialing_code(number)).to eq('11994029275')
      end
    end

    context 'when handling edge cases' do
      it 'returns empty string for nil input' do
        expect(described_class.remove_international_dialing_code(nil)).to eq('')
      end

      it 'returns empty string for non-string input' do
        expect(described_class.remove_international_dialing_code(123)).to eq('')
      end

      it 'returns empty string for empty input' do
        expect(described_class.remove_international_dialing_code('')).to eq('')
      end

      it 'handles number starting with 5 but not 55' do
        expect(described_class.remove_international_dialing_code('511994029275')).to eq('511994029275')
      end
    end
  end

  describe 'integration scenarios' do
    it 'cleans, validates, and formats a user input mobile number' do
      user_input = '+55 (11) 99402-9275'

      # Remove symbols
      clean = described_class.remove_symbols(user_input)
      expect(clean).to eq('5511994029275')

      # Remove international code
      without_code = described_class.remove_international_dialing_code(clean)
      expect(without_code).to eq('11994029275')

      # Validate
      expect(described_class.is_valid(without_code)).to be true
      expect(described_class.is_valid(without_code, :mobile)).to be true

      # Format
      formatted = described_class.format(without_code, mask: :ddd)
      expect(formatted).to eq('(11) 99402-9275')
    end

    it 'generates, validates, and formats a random phone' do
      # Generate
      phone = described_class.generate

      # Validate
      expect(described_class.valid?(phone)).to be true

      # Format
      formatted = described_class.format_phone(phone, mask: :ddd)
      expect(formatted).to match(/^\(\d{2}\) \d{4,5}-\d{4}$/)
    end
  end

  describe 'the auto and nanp masks' do
    it 'suit the number' do
      expect(described_class.format_phone('11994029275', mask: :auto)).to eq('(11) 99402-9275')
      expect(described_class.format_phone('+5511994029275', mask: :auto)).to eq('+55 11 99402-9275')
      expect(described_class.format_phone('994029275', mask: :auto)).to eq('99402-9275')
      expect(described_class.format_phone('08001234567', mask: :auto)).to eq('0800 123 4567')
      expect(described_class.format_phone('119', mask: :nanp)).to eq('(11) 9')
    end
  end

  describe 'obfuscate' do
    it 'hides the subscriber number but its last 2 digits' do
      expect(described_class.format_phone('11994029275', mask: :auto, obfuscate: true)).to eq('(11) *****-**75')
      expect(described_class.format_phone('11994029275', mask: :e164, obfuscate: true)).to eq('+5511*******75')
      expect(described_class.format_phone('994029275', obfuscate: true)).to eq('*****-**75')
    end
  end

  describe '.is_valid with accept' do
    it 'only accepts the types listed' do
      expect(described_class.is_valid('0800 123 4567', accept: %w[service])).to be true
      expect(described_class.is_valid('11994029275', accept: [:mobile])).to be true
      expect(described_class.is_valid('11994029275', accept: %w[landline])).to be false
      expect(described_class.is_valid('11994029275', accept: [])).to be false
    end
  end

  describe 'service numbers' do
    it 'may have a country code' do
      expect(described_class.is_valid_service('+55 0800 123 4567')).to be true
      expect(described_class.is_valid_service('112')).to be true
    end

    it 'can be generated' do
      50.times { expect(described_class.is_valid_service(described_class.generate(:service))).to be true }
    end
  end

  describe '.generate' do
    it 'uses a DDD in use' do
      50.times do
        ddd = described_class.generate(:mobile)[0, 2]
        expect(BrazilianUtils::AreaCodeUtils.get_info(ddd)).not_to be_nil
      end
    end
  end

  it 'ignores options that are not a Hash' do
    expect(described_class.format_phone('994029275', nil)).to eq('99402-9275')
  end
end
