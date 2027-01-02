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
    default_theme.update!(color_scheme_id: scheme.id, dark_color_scheme_id: nil)
    puts "  Default theme '#{default_theme.name}' locked to light scheme '#{scheme.name}' (dark mode disabled)"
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
    grp.update!(
      visibility_level: Group.visibility_levels[:logged_on_users],
      members_visibility_level: Group.visibility_levels[:logged_on_users],
    )
    puts "  Group ready: #{grp.name} (visibility=logged_on_users)"
  else
    grp =
      Group.create!(
        name: attrs["name"],
        full_name: attrs["full_name"],
        bio_raw: attrs["bio_raw"],
        visibility_level: Group.visibility_levels[:logged_on_users],
        members_visibility_level: Group.visibility_levels[:logged_on_users],
      )
    puts "  Created group: #{grp.name} (id=#{grp.id}, visibility=logged_on_users)"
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
        - **M.Sc. IT** (`M.Sc. IT Part I`, `M.Sc. IT Part II`) — announcements, syllabus updates, and discussions
        - **B.Sc. IT** (`FY B.Sc. IT`, `SY B.Sc. IT`, `TY B.Sc. IT`) — announcements, syllabus updates, and discussions
        - **Practical Doubts** — lab practicals, code questions, and assignments
        - **Projects** — project ideas, progress updates, documentation, and viva prep
        - **Internships** — internship leads, placement tips, and interview experiences
        - **Jobs** — job openings, campus placement drives, fresher roles, and alumni referrals
        - **Alumni** — connect with IT graduates and share career guidance

        This community is exclusively for IT Department students, faculty, and alumni. Ask freely, help generously, and build together!
      MD
    },
    bypass_bump: true,
    bypass_rate_limiter: true,
  )
  puts "Updated welcome topic to Ashnora (IT Department)!"
end

# Rewrite default Guidelines topic (/guidelines) for Ashnora (private IT Department community)
guidelines_topic = Topic.find_by(id: SiteSetting.guidelines_topic_id)
if guidelines_topic && guidelines_topic.first_post
  guidelines_raw = <<~MD.strip
    ## Welcome to Ashnora — Community Guidelines

    **Ashnora** is a private academic community for the **Department of Information Technology** (M.Sc. IT & B.Sc. IT students, faculty, and alumni) at **Hindi Vidya Prachar Samiti's Ramniranjan Jhunjhunwala College of Arts, Science & Commerce (Empowered Autonomous)**.

    These guidelines help keep discussions respectful, helpful, and focused for everyone in the department.

    ---

    ## 1. Be Respectful & Professional

    * Treat classmates, seniors, juniors, faculty, and alumni with courtesy.
    * Critique ideas, code, and approaches — never people.
    * Avoid harassment, offensive language, impersonation, or sharing anyone's personal information without consent.

    ## 2. Keep Discussions Academic & Constructive

    * Search existing topics before creating a new one to avoid duplicates.
    * Post in the right category (**M.Sc. IT**, **B.Sc. IT**, **Practical Doubts**, **Projects**, **Internships**, **Jobs**, or **Alumni**).
    * Share clear context, code snippets, or error messages when asking for help — and mark helpful answers as **Solved**.
    * Use likes and reactions instead of empty replies like "+1" or "same".

    ## 3. Privacy & Department Access

    * Ashnora is a **private community** restricted to verified IT Department members and approved alumni.
    * Do not share internal college notices, exam materials, private posts, or member contact details outside the department.
    * Do not post confidential credentials, API keys, or passwords in any topic or message.

    ## 4. Academic Integrity & Original Work

    * Share only content, notes, code, and projects you have permission to share.
    * Never post leaked exam papers, pirated software, or dishonest shortcuts — focus on learning, debugging, and understanding.

    ## 5. Posting Opportunities & Referrals

    * When sharing **Internships** or **Jobs**, include the role, company, eligibility, location/mode, and official application link.
    * Do not post spam, promotional links, or unverified recruitment schemes.

    ## 6. Reporting Issues

    * If you see spam, inappropriate content, or anything that violates these guidelines, **flag the post** instead of arguing in the thread.
    * Department administrators and moderators review flagged items and may edit, move, or remove content to keep Ashnora safe and useful.

    ---

    Need help with your account or have a suggestion? Reach out to the IT Department administrators via the [About](/about) page.
  MD
  gp = guidelines_topic.first_post
  gp.raw = guidelines_raw
  gp.save!(validate: false)
  gp.rebake!
  puts "Updated Guidelines topic for Ashnora!"
end

# Hide empty Search dashboard section on /admin
if defined?(AdminDashboardSection)
  AdminDashboardSection.where(section_id: "search").update_all(visible: false)
  puts "Hidden Search section on /admin dashboard."
end

# Brand the built-in system user (id=-1) display name for outgoing group/system emails
# Keep username="system" untouched so Discourse internals stay intact.
if (sys = User.find_by(id: -1)) && sys.name != "Ashnora Team"
  sys.update_column(:name, "Ashnora Team")
  puts "Updated system user (id=-1) display name to 'Ashnora Team'."
end

# Deactivate discobot (id=-2) cleanly without deleting the reserved ID row
if (bot = User.find_by(id: -2))
  bot.update_columns(active: false, admin: false, name: "Ashnora Assistant")
  GroupUser.where(user_id: -2).delete_all
  puts "Deactivated discobot (id=-2) and removed from all groups."
end

# Disable discobot narrative-bot tutorial badges (Certified / Licensed)
Badge.where(name: %w[Certified Licensed]).update_all(enabled: false)
puts "Disabled discobot tutorial badges (Certified, Licensed)."

# Permanently remove seeded Discourse Admin Guide topic & post if still present
Topic.with_deleted.where(title: "Admin Guide: Getting Started").find_each do |guide|
  Post.with_deleted.where(topic_id: guide.id).delete_all
  guide.delete
  puts "Permanently removed seeded 'Admin Guide: Getting Started' topic (id=#{guide.id})."
end

# Apply branded Ashnora HTML email wrapper (header logo + RJ College footer) for all outgoing emails
email_template_path =
  [
    File.join(File.dirname(config_path), "email_template.html"),
    File.expand_path("../config/email_template.html", __dir__),
  ].find { |p| File.exist?(p) }

if email_template_path && SiteSetting.respond_to?(:email_custom_template=)
  rendered_template = File.read(email_template_path).gsub("__ASHNORA_BASE_URL__", Discourse.base_url)
  SiteSetting.email_custom_template = rendered_template
  puts "Applied branded Ashnora HTML email template (#{rendered_template.bytesize} bytes)."
end

if SiteSetting.respond_to?(:email_custom_css=)
  SiteSetting.email_custom_css = <<~CSS
    a { color: #c81e45; }
    .body a { color: #c81e45; }
    h1, h2, h3 { color: #0f172a; }
    p { margin: 0 0 14px 0; color: #1e293b; }
    hr { border: none; border-top: 1px solid #e2e8f0; margin: 20px 0; }
    .footer { color: #64748b; font-size: 12px; }
    a.button, .button a {
      background-color: #c81e45 !important;
      color: #ffffff !important;
      border-radius: 8px !important;
      padding: 10px 20px !important;
      font-weight: 600 !important;
      text-decoration: none !important;
    }
  CSS
  puts "Applied branded Ashnora email custom CSS."
end

puts "Done configuring RJ College Forum branding & setup!"
