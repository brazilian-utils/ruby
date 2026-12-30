require 'spec_helper'

# In Ruby `^` and `$` match at every line, so a valid line hid the others.
RSpec.describe 'a value with more than one line' do
  it 'is not a CPF' do
    ["82178537464\n<script>", "x\n82178537464"].each do |value|
      expect(BrazilianUtils::CPFUtils.valid?(value)).to be false
      expect(BrazilianUtils::CPFUtils.validate(value)).to be false
      expect(BrazilianUtils::CPFUtils.display(value)).to be_nil
    end
  end

  it 'is not a CNPJ' do
    ["03560714000142\n<script>", "x\n03560714000142"].each do |value|
      expect(BrazilianUtils::CNPJUtils.valid?(value)).to be false
      expect(BrazilianUtils::CNPJUtils.validate(value)).to be false
      expect(BrazilianUtils::CNPJUtils.display(value)).to be_nil
    end
  end

  it 'is not a PIS, a RENAVAM or a voter ID' do
    expect(BrazilianUtils::PISUtils.is_valid("55451207\n06")).to be false
    expect(BrazilianUtils::RENAVAMUtils.is_valid("55451207\n06")).to be false
    expect(BrazilianUtils::VoterIdUtils.is_valid_voter_id("60751892\n485")).to be false
  end

  it 'is not a legal process number' do
    ["00020802520125150049\n<script>", "x\n00020802520125150049"].each do |value|
      expect(BrazilianUtils::LegalProcessUtils.is_valid(value)).to be false
    end
    expect(BrazilianUtils::LegalProcessUtils.format_legal_process("x\n00020802520125150049")).to eq('0002080-25.2012.5.15.0049')
  end

  it 'is not a license plate' do
    ["ABC1234\n<script>", "x\nABC1234", "ABC1D23\n<script>", "x\nABC1D23"].each do |value|
      expect(BrazilianUtils::LicensePlateUtils.is_valid(value)).to be false
    end
  end

  it 'is not a date' do
    ["01/01/2024\n<script>", "x\n01/01/2024"].each do |value|
      expect(BrazilianUtils::DateUtils.convert_date_to_text(value).to_s).to eq('')
    end
  end

  it 'is not a phone number' do
    ["11987654321\n<script>", "x\n11987654321", "1133334444\n<script>", "x\n1133334444"].each do |value|
      expect(BrazilianUtils::PhoneUtils.is_valid(value)).to be false
    end
  end
end
