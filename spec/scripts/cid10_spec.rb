require 'spec_helper'
require_relative '../../scripts/data/cid10'

RSpec.describe Datasets::CID10 do
  def files(subcategories)
    {
      'CID-10-CATEGORIAS.CSV' => "CAT;CLASSIF;DESCRICAO;\r\nA00;;Cólera ;\r\n".encode('ISO-8859-1'),
      'CID-10-SUBCATEGORIAS.CSV' => "SUBCAT;CLASSIF;DESCRICAO;\r\n#{subcategories}\r\n".encode('ISO-8859-1')
    }
  end

  it 'reads categories and subcategories and adds the codes of the SIM' do
    codes = described_class.parse(files("A001;+;Biótipo El Tor;\r\nA0012;;Inválido;\r\nA009;;;"))

    expect(codes.keys).to eq(%w[A00 A001 U07 U070 U071 U072])
    expect(codes).to include('A00' => 'Cólera', 'A001' => 'Biótipo El Tor')
  end

  it 'rejects a table that already has the added codes, or lost a column' do
    expect { described_class.parse(files('U071;;Covid;')) }.to raise_error(/already have U071/)
    expect { described_class.parse_table('X.CSV', 'CAT', "A;B\n") }.to raise_error(/X.CSV has no CAT/)
  end
end
