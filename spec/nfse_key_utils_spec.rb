require 'spec_helper'

RSpec.describe BrazilianUtils::NfseKeyUtils do
  let(:cnpj_key) { '35503082258716523000119000000000001226011357924683' }

  it 'validates a key, with the NFS prefix or not' do
    expect(described_class.is_valid(cnpj_key)).to be true
    expect(described_class.valid?("NFS#{cnpj_key}")).to be true
    expect(described_class.is_valid("#{cnpj_key[0..-2]}4")).to be false
    expect(described_class.is_valid(nil)).to be false
  end

  it 'strips the prefix' do
    expect(described_class.parse("NFS#{cnpj_key}")).to eq(cnpj_key)
  end

  it 'splits the key of a CNPJ' do
    expect(described_class.get_info(cnpj_key)).to eq(
      municipalityCode: '3550308', stateCode: 'SP', generatorEnvironment: 2, taxIdType: 'cnpj',
      taxId: '58716523000119', number: 12, year: 2026, month: 1, code: '135792468', checkDigit: 3
    )
  end

  it 'splits the key of a CPF and of an alphanumeric CNPJ' do
    expect(described_class.get_info('43149021100040364478829000000000105725120484407255')).to include(
      taxIdType: 'cpf', taxId: '40364478829'
    )
    expect(described_class.get_info('35503082212ABC34501DE35000000000001226091357924682')).to include(
      taxIdType: 'cnpj', taxId: '12ABC34501DE35'
    )
  end

  it 'does not read a key of another length or a number' do
    expect(described_class.get_info(cnpj_key[0..-2])).to be_nil
    expect(described_class.is_valid(cnpj_key.to_i)).to be false
  end
end
