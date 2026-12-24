require 'spec_helper'
require_relative '../../scripts/data/municipality_area_codes'

RSpec.describe Datasets::MunicipalityAreaCodes do
  let(:header) { "\uFEFF#{described_class::HEADER.join(';')}\r\n" }

  it 'reads the area codes in force' do
    csv = "#{header}3550308;SP;São Paulo;\"São; Paulo\";11;1;;x;Sim\r\n1100015;RO;x;y;69;1;;x;Sim\r\n1100015;RO;x;y;68;1;2;x;Não\r\n"

    expect(described_class.parse(csv).to_a).to eq([['1100015', 69], ['3550308', 11]])
  end

  it 'rejects another header, a bad row and two codes in force' do
    row = "3550308;SP;x;y;11;1;;x;Sim\n"

    expect { described_class.parse("a;b\n") }.to raise_error(/header/)
    expect { described_class.parse(header + row.sub(';11;', ';10;')) }.to raise_error(/unexpected row/)
    expect { described_class.parse(header + row * 2) }.to raise_error(/two area codes/)
  end
end
