require "minitest/autorun"
require "tmpdir"
require "yaml"
require_relative "../lib/me"

class MeTest < Minitest::Test
  FOLDER = "01aaaaaaaaaaaaaaaaaaaaaaaa"
  ANNA   = "01bbbbbbbbbbbbbbbbbbbbbbbb"
  BERT   = "01cccccccccccccccccccccc"

  def setup
    @dir = Dir.mktmpdir
    @out = Dir.mktmpdir
    write("folders", FOLDER, "type" => "folder:collection", "of" => "object", "name" => "Lichterfest 2026")
    write("entities", ANNA, "type" => "person", "name" => "Anna Beispiel", "handle" => "anna", "profile" => true)
    write("entities", BERT, "type" => "person", "name" => "Bert Ohne", "handle" => "bert")
  end

  def teardown
    FileUtils.rm_rf([@dir, @out])
  end

  def write(dir, id, record)
    path = File.join(@dir, dir, id[-2], id[-1], "#{id}.yaml")
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, YAML.dump({ "id" => id }.merge(record)))
  end

  def photo(id, by:, license: "cc_by")
    write("objects", id, { "type" => "object:image", "title" => "Bild #{id[-2..]}", "parent" => FOLDER, "origin" => { "by" => [by] },
                           "files" => [{ "role" => "main", "path" => "files/#{id[-2..]}/original.jpg" }] }.merge(license ? { "license" => license } : {}))
  end

  def build
    config = Me::Config.new("CONTENTS_DIR" => @dir, "FILES_BASE_URL" => "https://files.example.de")
    config.instance_variable_set(:@out_dir, @out)
    capture_io { Me::Builder.new(config).call }
    Dir[File.join(@out, "**", "*")].select { |f| File.file?(f) }.to_h { |f| [f.delete_prefix("#{@out}/"), File.read(f)] }
  end

  def test_only_people_with_a_profile_have_a_page
    files = build
    assert files.key?("anna/index.html")
    refute files.key?("bert/index.html")
    assert_includes files["index.html"], "Anna Beispiel"
    refute_includes files["index.html"], "Bert Ohne"
  end

  def test_profile_shows_the_pictures_of_the_person_with_a_license_linking_to_photos
    photo("01dddddddddddddddddddddd01", by: ANNA)
    photo("01dddddddddddddddddddddd02", by: ANNA, license: nil)
    photo("01dddddddddddddddddddddd03", by: BERT)
    page = build["anna/index.html"]
    assert_includes page, "1 Foto auf"
    assert_includes page, 'href="https://fotos.schnackenburg.de/lichterfest-2026/bild-01/"'
    refute_includes page, "files/02/original.jpg"
    refute_includes page, "files/03/original.jpg"
  end

  def test_a_handle_that_is_not_valid_gets_no_page
    write("entities", "01eeeeeeeeeeeeeeeeeeeeeeee", "type" => "person", "name" => "Böse", "handle" => "../x", "profile" => true)
    refute(build.keys.any? { |k| k.include?("..") })
  end
end
