require 'zlib'

# Builds the zip and xlsx files the specs of the generators read.
module ZipBuilder
  module_function

  def zip(files)
    body = ''.b
    directory = ''.b
    files.each do |name, content|
      data = Zlib::Deflate.new(nil, -Zlib::MAX_WBITS).deflate(content.b, Zlib::FINISH)
      common = [20, 0x800, 8, 0, 0, Zlib.crc32(content.b), data.bytesize, content.bytesize, name.bytesize, 0].pack('v5V3v2')
      directory << "PK\x01\x02\x14\x00".b << common << [0, 0, 0, 0, body.bytesize].pack('v3V2') << name.b
      body << "PK\x03\x04".b << common << name.b << data
    end
    body + directory + "PK\x05\x06".b + [0, 0, files.size, files.size, directory.bytesize, body.bytesize, 0].pack('v4V2v')
  end

  # The first sheet uses shared strings; the others, inline ones.
  def xlsx(sheets)
    strings = []
    files = sheets.each_with_index.to_h do |(_, rows), index|
      ["xl/worksheets/sheet#{index + 1}.xml", sheet(rows, index.zero? ? strings : nil)]
    end
    names = sheets.keys.each_with_index.map { |name, i| %(<sheet name="#{escape(name)}" sheetId="#{i + 1}" r:id="rId#{i + 1}"/>) }
    links = sheets.keys.each_index.map { |i| %(<Relationship Id="rId#{i + 1}" Type="worksheet" Target="worksheets/sheet#{i + 1}.xml"/>) }
    files['xl/workbook.xml'] = "<workbook><sheets>#{names.join}</sheets></workbook>"
    files['xl/_rels/workbook.xml.rels'] = "<Relationships>#{links.join}</Relationships>"
    files['xl/sharedStrings.xml'] = "<sst>#{strings.map { |text| "<si><t>#{escape(text)}</t></si>" }.join}</sst>"
    zip(files)
  end

  def sheet(rows, strings)
    body = rows.each_with_index.map do |row, y|
      cells = row.each_with_index.map { |value, x| value && cell("#{column(x)}#{y + 1}", value, strings) }
      %(<row r="#{y + 1}">#{cells.join}</row>)
    end
    "<worksheet><sheetData>#{body.join}</sheetData></worksheet>"
  end

  def cell(reference, value, strings)
    return %(<c r="#{reference}"><v>#{value}</v></c>) if value.is_a?(Numeric)
    return %(<c r="#{reference}" t="inlineStr"><is><t>#{escape(value)}</t></is></c>) unless strings

    strings << value
    %(<c r="#{reference}" s="1" t="s"><v>#{strings.size - 1}</v></c>)
  end

  def column(index)
    index < 26 ? (65 + index).chr : column(index / 26 - 1) + (65 + index % 26).chr
  end

  def escape(text)
    text.gsub('&', '&amp;').gsub('<', '&lt;').gsub('"', '&quot;')
  end
end
