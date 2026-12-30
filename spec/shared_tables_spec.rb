require 'spec_helper'
require 'rbconfig'

# The tables are loaded once and shared by every caller of the process.
RSpec.describe 'the tables of the gem' do
  def overwrite(value)
    case value
    when Hash then value.each_value { |item| overwrite(item) }
    when Array then value.each { |item| overwrite(item) }.clear
    when String then value.replace('overwritten') unless value.frozen?
    end
  end

  {
    'AreaCodeUtils.get_info' => -> { BrazilianUtils::AreaCodeUtils.get_info(11) },
    'BankUtils.get_by_code' => -> { BrazilianUtils::BankUtils.get_by_code('341') },
    'BankUtils.list' => -> { BrazilianUtils::BankUtils.list },
    'CBOUtils.get' => -> { BrazilianUtils::CBOUtils.get('212405') },
    'CertidaoUtils.get_info' => -> { BrazilianUtils::CertidaoUtils.get_info('10453901552013100012021000012321') },
    'CESTUtils.get' => -> { BrazilianUtils::CESTUtils.get('0100100') },
    'CFOPUtils.get' => -> { BrazilianUtils::CFOPUtils.get('5102') },
    'CID10Utils.get' => -> { BrazilianUtils::CID10Utils.get('F32') },
    'ClassTribUtils.get' => -> { BrazilianUtils::ClassTribUtils.get('200001') },
    'CNAEUtils.get' => -> { BrazilianUtils::CNAEUtils.get('6201501') },
    'CPFUtils.get_info' => -> { BrazilianUtils::CPFUtils.get_info('123.456.789-09') },
    'CSOSNUtils.list' => -> { BrazilianUtils::CSOSNUtils.list },
    'CSTIBSCBSUtils.get' => -> { BrazilianUtils::CSTIBSCBSUtils.get('000') },
    'DateUtils.get_holidays of a year' => -> { BrazilianUtils::DateUtils.get_holidays(2024) },
    'DateUtils.get_holidays of a state' => -> { BrazilianUtils::DateUtils.get_holidays(year: 2024, stateCode: 'SP') },
    'ISBNUtils.get_info' => -> { BrazilianUtils::ISBNUtils.get_info('9788535902778') },
    'LegalNatureUtils.get' => -> { BrazilianUtils::LegalNatureUtils.get('3042') },
    'LegalNatureUtils.list' => -> { BrazilianUtils::LegalNatureUtils.list(include_retired: true) },
    'LegalProcessUtils.get_info' => -> { BrazilianUtils::LegalProcessUtils.get_info('0002080-25.2012.5.15.0049') },
    'MunicipalityUtils.get_code_by_name' => -> { BrazilianUtils::MunicipalityUtils.get_code_by_name(municipalityName: 'Santos', stateCode: 'SP') },
    'MunicipalityUtils.get_by_code' => -> { BrazilianUtils::MunicipalityUtils.get_by_code('3550308') },
    'NBSUtils.get' => -> { BrazilianUtils::NBSUtils.get('101011100') },
    'ServiceItemUtils.get' => -> { BrazilianUtils::ServiceItemUtils.get('0102') },
    'StateUtils.get_capital' => -> { BrazilianUtils::StateUtils.get_capital('SP') },
    'StateUtils.get_regions' => -> { BrazilianUtils::StateUtils.get_regions },
    'StateUtils.get_timezone' => -> { BrazilianUtils::StateUtils.get_timezone('SP') },
    'StateUtils.list' => -> { BrazilianUtils::StateUtils.list }
  }.each do |name, call|
    it "do not change when the result of #{name} is changed" do
      before = Marshal.dump(call.call)
      expect(before).not_to eq(Marshal.dump(nil))

      overwrite(call.call)

      expect(Marshal.dump(call.call)).to eq(before)
    end
  end

  it 'are read as UTF-8 whatever the locale is' do
    script = <<~RUBY
      Dir[File.join(ARGV[0], '*-utils.rb')].sort.each { |file| require file }
      exit 1 unless BrazilianUtils::MunicipalityUtils.get_by_code('3550308')[:name] == "S\\u00e3o Paulo"
      exit 1 unless BrazilianUtils::CESTUtils.get('0100100')[:segment] == "Autope\\u00e7as"
    RUBY
    lib = File.expand_path('../lib/brazilian-utils', __dir__)

    expect(system({ 'LC_ALL' => 'C', 'RUBYOPT' => nil }, RbConfig.ruby, '-e', script, lib)).to be true
  end
end
