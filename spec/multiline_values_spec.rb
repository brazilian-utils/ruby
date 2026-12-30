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
end
