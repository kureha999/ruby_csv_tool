# frozen_string_literal: true

module Helpers
  ROOT = File.expand_path('../..', __dir__)

  def path(name)
    File.join(@dir, name)
  end

  def files_in_folder
    Dir.children(@dir)
  end

  def write_file(name, content)
    File.binwrite(path(name), content)
    path(name)
  end

  # BOM を除いた中身を返す
  def read_csv(name)
    CSV.parse(File.read(path(name), encoding: 'BOM|UTF-8'))
  end

  def table(text)
    Csvtool::CsvReader.read(write_file('table.csv', text))
  end

  # bin/csvtool を別のプロセスとして実際に起動する。[標準出力, 標準エラー, 終了コード] を返す
  def run_csvtool(*, env: {})
    out, err, status = Open3.capture3(env, File.join(ROOT, 'bin/csvtool'), *, chdir: @dir)
    [out.force_encoding('UTF-8'), err.force_encoding('UTF-8'), status.exitstatus]
  end

  def fixture(name)
    File.read(File.join(ROOT, 'spec/fixtures', name))
  end
end
