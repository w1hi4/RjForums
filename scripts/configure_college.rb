# frozen_string_literal: true

require "yaml"

config_path = ENV.fetch("COLLEGE_CONFIG_PATH", "/src/plugins/rj-college/../../config/college_setup.yml")
config_path = "/tmp/college_setup.yml" unless File.exist?(config_path)

config = YAML.safe_load(File.read(config_path))
system_user = Discourse.system_user

puts "Applying college site settings..."
config["site_settings"].each do |key, value|
  if SiteSetting.respond_to?("#{key}=")
    SiteSetting.public_send("#{key}=", value)
    puts "  #{key} = #{value.inspect}"
  else
    puts "  WARNING: unknown setting #{key}"
  end
end

if config["translation_overrides"].is_a?(Hash)
  puts "Applying RJC Connect UI text overrides..."
  config["translation_overrides"].each do |key, value|
    TranslationOverride.upsert!("en", key, value)
    puts "  #{key} -> #{value.inspect}"
  end
end

if config["branding"].is_a?(Hash)
  images_dir = Rails.root.join("plugins", "rj-college", "public", "images")
  puts "Applying official RJ College logo branding..."
  config["branding"].each do |setting_key, filename|
    path = images_dir.join(filename)
    unless File.exist?(path)
      puts "  WARNING: image missing: #{path}"
      next
    end

    Tempfile.create(["rjc-brand-", File.extname(filename)]) do |tmp|
      tmp.binmode
      tmp.write(File.binread(path))
      tmp.rewind
      upload = UploadCreator.new(tmp, filename, type: "site_setting").create_for(system_user.id)
      if upload&.persisted?
        SiteSetting.public_send("#{setting_key}=", upload)
        puts "  #{setting_key} -> #{upload.url}"
      else
        puts "  WARNING: failed to upload #{filename}: #{upload&.errors&.full_messages}"
      end
    end
  end
end

if config["color_scheme"].is_a?(Hash)
  scheme_cfg = config["color_scheme"]
  puts "Applying official color scheme: #{scheme_cfg['name']}..."
  scheme = ColorScheme.find_by(name: scheme_cfg["name"]) || ColorScheme.new(name: scheme_cfg["name"])
  scheme.user_selectable = false
  scheme.base_scheme_id ||= "Light"
  scheme.save!

  scheme_cfg["colors"].each do |name, hex|
    color = scheme.color_scheme_colors.find_or_initialize_by(name: name)
    color.hex = hex
    color.save!
  end

  default_theme = Theme.find_by(id: SiteSetting.default_theme_id)
  if default_theme
    default_theme.update!(color_scheme_id: scheme.id)
    puts "  Default theme '#{default_theme.name}' updated to '#{scheme.name}'"
  end
end

puts "Ensuring categories exist with Ashnora palette..."
config["categories"].each do |attrs|
  parent = attrs["parent_slug"] ? Category.find_by(slug: attrs["parent_slug"]) : nil
  cat = Category.find_by(slug: attrs["slug"]) || Category.find_by(name: attrs["name"])
  if cat
    updates = {}
    updates[:color] = attrs["color"] if cat.color != attrs["color"]
    updates[:text_color] = "FFFFFF" if cat.text_color != "FFFFFF"
    updates[:parent_category_id] = parent.id if parent && cat.parent_category_id != parent.id
    cat.update!(updates) if updates.any?
    puts "  Category ready: #{cat.name} (##{cat.color}#{parent ? ", under #{parent.name}" : ""})"
  else
    cat =
      Category.create!(
        name: attrs["name"],
        slug: attrs["slug"],
        color: attrs["color"],
        text_color: "FFFFFF",
        description: attrs["description"],
        parent_category_id: parent&.id,
        user: system_user,
      )
    puts "  Created category: #{cat.name} (id=#{cat.id}, ##{cat.color}#{parent ? ", under #{parent.name}" : ""})"
  end
end

puts "Ensuring groups exist..."
config["groups"].each do |attrs|
  grp = Group.find_by(name: attrs["name"])
  if grp
    puts "  Group exists: #{grp.name}"
  else
    grp =
      Group.create!(
        name: attrs["name"],
        full_name: attrs["full_name"],
        bio_raw: attrs["bio_raw"],
        visibility_level: Group.visibility_levels[:members],
      )
    puts "  Created group: #{grp.name} (id=#{grp.id})"
  end
end

# Refresh default welcome topic (if it still exists) to match Ashnora IT Department branding
welcome_topic = Topic.where("title LIKE ?", "Welcome to %").first
if welcome_topic && welcome_topic.first_post
  welcome_topic.update!(title: "Welcome to Ashnora — IT Department Community")
  welcome_topic.first_post.revise(
    system_user,
    {
      raw: <<~MD,
        Welcome to **Ashnora**, the official community forum for the **Department of Information Technology** at **Ramniranjan Jhunjhunwala College (Empowered Autonomous)**, Ghatkopar, Mumbai.

        *Inspired by our college motto: **Vidya Amritam Ashnute** ("Through knowledge, one attains timeless mastery").*

        ### Where to Connect
        - **M.Sc. IT** — announcements, syllabus updates, and discussions
        - **B.Sc. IT** — announcements, syllabus updates, and discussions
        - **Practical Doubts** — lab practicals, code questions, and assignments
        - **Projects** — project ideas, progress updates, documentation, and viva prep
        - **Internships** — internship leads, placement tips, and interview experiences
        - **Alumni** — connect with IT graduates and share career guidance

        This community is exclusively for IT Department students, faculty, and alumni. Ask freely, help generously, and build together!
      MD
    },
    bypass_bump: true,
    bypass_rate_limiter: true,
  )
  puts "Updated welcome topic to Ashnora (IT Department)!"
end

puts "Done configuring RJ College Forum branding & setup!"
