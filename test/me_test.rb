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
    write("folders", FOLDER, "type" => "folder:album", "of" => "object", "name" => "Lichterfest 2026")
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

  def build(extra = {})
    config = Me::Config.new({ "CONTENTS_DIR" => @dir, "FILES_BASE_URL" => "https://files.example.de" }.merge(extra))
    config.instance_variable_set(:@out_dir, @out)
    capture_io { Me::Builder.new(config).call }
    Dir[File.join(@out, "**", "*")].select { |f| File.file?(f) }.to_h { |f| [f.delete_prefix("#{@out}/"), File.read(f)] }
  end

  def test_the_pages_of_test_environments_say_when_they_were_built
    assert_match(/Gebaut am \d\d\.\d\d\.\d{4}, \d\d:\d\d · Code \w+ · Daten \w+/, build("NOINDEX" => "1")["index.html"])
  end

  def test_only_people_with_a_profile_have_a_page
    files = build
    assert files.key?("anna/index.html")
    refute files.key?("bert/index.html")
    assert_includes files["index.html"], "Anna Beispiel"
    refute_includes files["index.html"], "Bert Ohne"
    refute_includes files["index.html"], "build-toggle"
  end

  def test_profile_shows_the_pictures_of_the_person_linking_to_photos
    photo("01dddddddddddddddddddddd01", by: ANNA)
    photo("01dddddddddddddddddddddd02", by: ANNA, license: nil)
    photo("01dddddddddddddddddddddd03", by: BERT)
    write("folders", "01fffffffffffffffffffffff0", "type" => "folder:collection", "of" => "object", "name" => "Archiv")
    write("objects", "01dddddddddddddddddddddd04", "type" => "object:image", "title" => "Archivbild", "parent" => "01fffffffffffffffffffffff0",
                                                  "origin" => { "by" => [ANNA] }, "files" => [{ "role" => "main", "path" => "files/04/original.jpg" }])
    page = build["anna/index.html"]
    assert_includes page, "2 Fotos auf"
    assert_includes page, 'href="https://fotos.schnackenburg.de/album/lichterfest-2026/bild-01/"'
    assert_includes page, "files/02/original.jpg"
    refute_includes page, "files/03/original.jpg"
    refute_includes page, "files/04/original.jpg"
  end

  def test_the_pictures_a_person_uploaded_are_theirs_unless_a_credit_names_somebody_else
    write("objects", "01dddddddddddddddddddddd06", "type" => "object:image", "title" => "Hochgeladen", "parent" => FOLDER, "owner" => ANNA, "tags" => ["_upload"],
                                                  "files" => [{ "role" => "main", "path" => "files/06/original.jpg" }])
    write("objects", "01dddddddddddddddddddddd07", "type" => "object:image", "title" => "Mit Credit", "parent" => FOLDER, "owner" => ANNA, "tags" => ["_upload"], "credit" => "Foto: Jemand",
                                                  "files" => [{ "role" => "main", "path" => "files/07/original.jpg" }])
    page = build["anna/index.html"]
    assert_includes page, "files/06/original.jpg"
    refute_includes page, "files/07/original.jpg"
  end

  def test_a_handle_that_is_not_valid_gets_no_page
    write("entities", "01eeeeeeeeeeeeeeeeeeeeeeee", "type" => "person", "name" => "Böse", "handle" => "../x", "profile" => true)
    refute(build.keys.any? { |k| k.include?("..") })
  end

  def test_every_page_has_the_sign_in_link_and_the_script_that_replaces_it
    index = build["index.html"]
    assert_includes index, '<nav class="account" data-id="https://id.schnackenburg.de" data-photos="'
    assert_match(%r{<script defer src="/assets/account\.js\?v=\d+"></script>}, index)
  end
  def test_favicon_is_green_and_grey_for_test_deployments
    { nil => "me.svg", "1" => "me-dev.svg" }.each do |flag, icon|
      config = Me::Config.new("CONTENTS_DIR" => @dir, "FILES_BASE_URL" => "https://files.example.de", "NOINDEX" => flag)
      config.instance_variable_set(:@out_dir, @out)
      capture_io { Me::Builder.new(config).call }
      assert_match %r{<link rel="icon" type="image/svg\+xml" href="/assets/shared/icons/#{Regexp.escape(icon)}\?v=\d+">}, File.read(File.join(@out, "index.html"))
    end
    %w[me.svg me.png me-dev.svg me-dev.png].each { |f| assert File.exist?(File.join(Me::ROOT, "assets", "shared", "icons", f)), f }
  end

end

