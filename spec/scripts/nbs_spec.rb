require 'spec_helper'
require_relative '../../scripts/data/nbs'

RSpec.describe Datasets::NBS do
  it 'reads the codes with 9 digits, in order' do
    csv = "NBS 2.0;DESCRIÇÃO\r\n1.01;Capítulo\r\n1.0101.12.00;\"Serviços\nde \"\"x\"\"; y\"\r\n1.0101.11.00; Um  dois \r\n1.0101.13.00;\r\n"

    expect(described_class.parse(csv).to_a).to eq([['101011100', 'Um dois'], ['101011200', 'Serviços de "x"; y']])
  end

  it 'rejects another header' do
    expect { described_class.parse("NBS 3.0;DESCRIÇÃO\n") }.to raise_error(/header/)
  end
end
