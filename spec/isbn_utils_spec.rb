require 'spec_helper'

RSpec.describe BrazilianUtils::ISBNUtils do
  it 'validates an ISBN-13, hyphenated or not' do
    expect(described_class.is_valid('9788535902778')).to be true
    expect(described_class.valid?('978-85-359-0277-8')).to be true
    expect(described_class.is_valid('9788535902779')).to be false
    expect(described_class.is_valid(nil)).to be false
  end

  it 'hyphenates by the ranges of the ISBN agency' do
    expect(described_class.format('9788535902778')).to eq('978-85-359-0277-8')
    expect(described_class.parse('978-85-359-0277-8')).to eq('9788535902778')
  end

  it 'splits the number' do
    expect(described_class.get_info('9788535902778')).to include(
      registrationGroup: '85', registrant: '359', publication: '0277', isBrazilian: true
    )
    expect(described_class.get_info('9788535902779')).to be_nil
  end
end
