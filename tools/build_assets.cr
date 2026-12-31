require "./scene_extractor"
require "../src/shared/room_registry"

module SoloOasisAssetTools
  alias Media = Citrine::Importers::FluoriteMedia

  GLOBAL_OUT = File.join(OUT_ROOT, "assets/global")

  # Converts an audio file to `.vag` at `sample_rate`, returning its SPU2 byte size (64B aligned).
  def self.bake_vag(src_abs : String, dst_abs : String, sample_rate : Int32 = 11_025, max_dur : Float64? = nil) : Int32
    return 0 unless File.exists?(src_abs)
    Dir.mkdir_p(File.dirname(dst_abs))
    cfg = Media::AudioConfig.new(sample_rate: sample_rate, channels: 1, loop_audio: false, duration_seconds: max_dur)
    ok = Media.convert_audio(src_abs, dst_abs, cfg)
    return 0 unless ok && File.exists?(dst_abs)
    raw_sz = ::Math.max(0, File.size(dst_abs).to_i - 48)
    (raw_sz + 63) & ~63
  end

  # Renders multi-line text with exact per-line horizontal centering onto a POT `PSMT8` `.cbt` texture
  # using Citrine's pure-Crystal TrueType `FontImporter`!
  def self.bake_text_panel_cbt(
    lines : Array(String),
    font_abs : String,
    dst_abs : String,
    width : Int32 = 512,
    height : Int32 = 512,
    point_size : Int32 = 20,
    line_step : Int32 = 24,
    top_pad : Int32 = 12,
    r : UInt8 = 255_u8,
    g_col : UInt8 = 255_u8,
    b : UInt8 = 255_u8,
  ) : TexCond::ConditionedInfo
    Dir.mkdir_p(File.dirname(dst_abs))
    bmp_font = FontImp.import_font_file(
      font_abs,
      point_size: point_size,
      unicode: true,
      presets: [:ascii, :punctuation],
      pixel_snap: true,
      max_page_dim: 256,
      max_pages: 1
    )
    rgba = Bytes.new(width * height * 4, 0_u8)
    aw = bmp_font.atlas_width
    ah = bmp_font.atlas_height
    space_adv = bmp_font[' ']?.try(&.x_advance) || (point_size // 2)

    lines.each_with_index do |raw_line, li|
      line = raw_line.gsub('\u200b', "").rstrip
      next if line.strip.empty?
      # Measure exact pixel width of this individual line so every line centers cleanly!
      lw = 0
      line.each_char do |ch|
        if g = bmp_font[ch]?
          lw += g.x_advance
        else
          lw += space_adv
        end
      end
      pen_x = (width - lw) // 2
      base_y = top_pad + li * line_step

      line.each_char do |ch|
        if g = bmp_font[ch]?
          if g.width > 0 && g.height > 0
            pg_idx = g.page.clamp(0, bmp_font.pages.size - 1)
            apx = bmp_font.pages[pg_idx]
            ax0 = g.sx >= 0 ? g.sx : (g.u0 * aw.to_f32).round.to_i.clamp(0, aw - 1)
            ay0 = g.sy >= 0 ? g.sy : (g.v0 * ah.to_f32).round.to_i.clamp(0, ah - 1)
            g.height.times do |gy|
              dy = base_y + g.y_offset + gy
              next if dy < 0 || dy >= height
              sy = (ay0 + gy).clamp(0, ah - 1)
              g.width.times do |gx|
                dx = pen_x + g.x_offset + gx
                next if dx < 0 || dx >= width
                sx = (ax0 + gx).clamp(0, aw - 1)
                a = apx[sy * aw + sx]
                if a >= 96_u8
                  off = (dy * width + dx) << 2
                  rgba[off] = r
                  rgba[off + 1] = g_col
                  rgba[off + 2] = b
                  rgba[off + 3] = 255_u8
                end
              end
            end
          end
          pen_x += g.x_advance
        else
          pen_x += space_adv
        end
      end
    end

    tex, translucent = TexCond.quantize_psmt8_adaptive(rgba, width, height, alpha_cutout: true)
    File.write(dst_abs, tex.to_cbt)
    TexCond::ConditionedInfo.new(width, height, width, height, tex.vram_bytes, translucent)
  end

  def self.build_global_assets! : Tuple(Int32, Int32, Int32, Int32)
    puts "=== [1/3] Building Global UI & Default Footstep Assets ==="
    Dir.mkdir_p(GLOBAL_OUT)
    File.delete(File.join(GLOBAL_OUT, "ctrl.cbt")) if File.exists?(File.join(GLOBAL_OUT, "ctrl.cbt"))
    g_slots = 0
    g_vram = 0
    g_vags = 0
    g_spu = 0

    ui_tex_list = [
      {"images/in-game/main_menu/bg.png", "p_bg.cbt", 256, false},
      {"images/in-game/main_menu/title.png", "p_ttl.cbt", 512, true},
      {"images/in-game/main_menu/options-bg.png", "o_bg.cbt", 128, false},
      {"images/in-game/main_menu/ruler.png", "ruler.cbt", 256, true},
      {"images/in-game/main_menu/slider-hand.png", "s_hand.cbt", 128, true},
      {"rooms/dungeon1/hand.png", "hand.cbt", 64, true},
    ]
    ui_tex_list.each do |(src_rel, dst_fn, mdim, cut)|
      inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, src_rel), File.join(GLOBAL_OUT, dst_fn), max_dim: mdim, alpha_cutout: cut)
      g_slots += 1
      g_vram += inf.vram_bytes
    end

    # Global UI TrueType font (`font/room2font2.ttf`, baked at 1:1 16pt anti-aliased for crisp menu/options labels)
    ui_fvram = bake_font_cbf(
      File.join(SOUPJAM_ROOT, "font/room2font2.ttf"),
      File.join(GLOBAL_OUT, "ui_font.cbf"),
      point_size: 16,
      pixel_snap: false,
      bold: false,
      contrast_gamma: 0.68
    )
    if ui_fvram > 0
      g_slots += 1
      g_vram += ui_fvram
    end

    # Pack 6 PauseMenu button graphics into 1 `2x3` 256x128 sprite-sheet (`p_btn.cbt`)!
    btn_frames = ["resume.png", "options.png", "controls.png", "quit.png", "back.png", "marker.png"].map do |fn|
      File.join(SOUPJAM_ROOT, "images/in-game/main_menu", fn)
    end
    binf = TexCond.pack_spritesheet_cbt(btn_frames, File.join(GLOBAL_OUT, "p_btn.cbt"), 2, 3, 256, 128)
    g_slots += 1
    g_vram += binf.vram_bytes

    # Diegetic Boot & Loading Screen Textures:
    # 1. `boot.cbt` (256x256, opaque-trimmed 718x512): SoupJam 2026 logo (used centered at boot AND on loading bar when loading starting_room)
    boot_inf = TexCond.condition_to_cbt(
      File.join(SOUPJAM_ROOT, "images/in-game/boot-splash/boot.png"),
      File.join(GLOBAL_OUT, "boot.cbt"),
      explicit_width: 256, explicit_height: 256,
      trim_transparent: true
    )
    g_slots += 1
    g_vram += boot_inf.vram_bytes

    # 2. `l_sky.cbt` (256x256): `starting_room` sky texture center-cropped to 640:448 (10:7) screen aspect for true fill-fit!
    sky_inf = TexCond.condition_to_cbt(
      File.join(SOUPJAM_ROOT, "rooms/starting_room/walls/sky.png"),
      File.join(GLOBAL_OUT, "l_sky.cbt"),
      crop: TexCond::CropRect.new(94, 0, 771, 540),
      explicit_width: 256, explicit_height: 256
    )
    g_slots += 1
    g_vram += sky_inf.vram_bytes

    # 3. `l_soups.cbt` (256x256 `2x2` sheet, opaque-trimmed & aspect-centered): 4 soup track logos (0=Beef, 1=Chicken, 2=Veggie, 3=Mushroom)
    soup_frames = ["beef.png", "chicken.png", "veggie.png", "mushroom.png"].map do |fn|
      File.join(SOUPJAM_ROOT, "rooms/starting_room", fn)
    end
    sinf = TexCond.pack_spritesheet_cbt(soup_frames, File.join(GLOBAL_OUT, "l_soups.cbt"), 2, 2, 256, 256, trim_transparent: true)
    g_slots += 1
    g_vram += sinf.vram_bytes

    # 4 default footsteps
    (1..4).each do |i|
      spu_b = bake_vag(File.join(SOUPJAM_ROOT, "sounds/footstep#{i}.ogg"), File.join(GLOBAL_OUT, "step#{i}.vag"), 11_025)
      g_vags += 1
      g_spu += spu_b
    end

    puts "  Global UI: #{g_slots} GS slots (#{g_vram // 1024} KB VRAM), #{g_vags} VAG slots (#{g_spu // 1024} KB SPU2)"
    {g_slots, g_vram, g_vags, g_spu}
  end

  def self.build_room!(idx : Int32, slug : String) : RoomBuildResult
    dir_name = room_dir_name(idx, slug)
    pak_name = sprintf("R%02d.PAK", idx)
    out_dir = File.join(OUT_ROOT, "assets/rooms", dir_name)
    Dir.mkdir_p(out_dir)
    Dir.glob(File.join(out_dir, "*.{cbt,cbm,cbf,ccol,cseq}")).each { |old_f| File.delete(old_f) if File.exists?(old_f) }

    tscn_abs = File.join(SOUPJAM_ROOT, "rooms", slug, "room.tscn")
    scene = Tscn.parse_file(tscn_abs)
    room_node = scene.find_node("Room")

    raw_title = unquote(room_node.try(&.props["room_name"]?))
    title = raw_title.empty? ? slug : raw_title
    # Fix author copy-paste titles in Credits & Wrath's Room for clean display
    title = "Credits" if slug == "credits"
    title = "Wrath's Vape Shop" if slug == "wraths_room"

    authors_arr = parse_string_array(room_node.try(&.props["room_authors"]?))
    authors = authors_arr.empty? ? "sol.vin" : authors_arr.join(", ")
    authors = "Wrath" if slug == "wraths_room"

    next_slug = unquote(room_node.try(&.props["next_room"]?))
    next_idx = next_slug.empty? ? 0 : room_index_for_slug(next_slug)
    rsize = Tscn.parse_vec3(room_node.try(&.props["room_size"]?), {25.0_f32, 25.0_f32, 25.0_f32})
    if slug == "architect"
      # Expand Architect room from 10x5.6x10 to 22x9.6x22 (anchoring floor at y = -2.8 via enc_cy = +2.0)
      # so the player has ~6.84m behind spawn instead of 0.84m and won't accidentally back into an exit wall!
      rsize = {22.0_f32, 9.6_f32, 22.0_f32}
    end

    spawn_pos = if sp = scene.find_node("Room/Player Spawn")
                  wt = scene.world_transform(sp)
                  {wt[12], wt[13], wt[14]}
                else
                  {rsize[0] * 0.325_f32, -rsize[1] * 0.5_f32 + 3.0_f32, 0.0_f32}
                end
    # Godot `Player.move_to(spawn, PI/2)` rotates +90 deg CCW around +Y -> faces -X (-PI/2 in Citrine FPSController3D)!
    spawn_yaw = (slug == "credits") ? 1.5707964_f32 : -1.5707964_f32

    res = RoomBuildResult.new(
      index: idx, slug: slug, dir_name: dir_name, pak_name: pak_name,
      title: title, authors: authors, track: track_for_room(idx),
      next_room_index: next_idx,
      room_w: rsize[0], room_h: rsize[1], room_d: rsize[2],
      spawn_x: spawn_pos[0], spawn_y: spawn_pos[1], spawn_z: spawn_pos[2],
      spawn_yaw: spawn_yaw
    )

    # Choose per-room prop (`max_dim`) & enclosure (`wall_dim`) POT budgets to maximize PS2 GS VRAM quality
    # while keeping combined (Global 509 KB + Room) strictly inside the 1.75 MB GS VRAM budget!
    max_dim, wall_dim = case slug
                        when "starting_room"
                          {128, 256}
                        when "unknown_caller", "flyaway", "skull", "crystal", "the_press_conference", "credits"
                          {256, 256}
                        when "dungeon1", "dungeon2", "topple", "satan", "a_sunday_drive", "always_listening",
                             "ghost_room", "medieval", "architect", "bathroom", "helicopter", "marblewolf",
                             "flatgrass", "wraths_room", "workplace-2025-gh", "i_make_a_good_soup",
                             "this_scene_took_12_hours_to_make", "train", "thebuns"
                          {256, 512}
                        when "sad_cactus", "pineapple", "space_room", "ready", "error", "how_to_strip_your_baby"
                          {256, 256}
                        else
                          {256, 512}
                        end

    assembler = ModelAssembler.new(out_dir, max_tex_dim: max_dim, wall_tex_dim: wall_dim, spatial_split: slug == "starting_room")
    build_room_enclosure!(slug, scene, room_node, rsize, assembler)

    # Static 3D MeshInstance3D / CSGBox3D / Instanced Sub-Scenes
    skip_mesh_paths = [
      "Room/Wall X+", "Room/Wall X-", "Room/Wall Y+", "Room/Wall Y-", "Room/Wall Z+", "Room/Wall Z-",
      "Wall X+", "Wall X-", "Wall Y+", "Wall Y-", "Wall Z+", "Wall Z-",
      "Tumble Weed/Follower/Mesh", "Room/Sky", "Room/Board", "Path3D/PathFollow3D/BindedSkin", "Ball",
    ]
    scene.nodes.each do |n|
      fp = n.full_path
      next if skip_mesh_paths.includes?(fp)
      # Skip Godot's custom-shader horizontal light-haze planes in `dungeon2` (replaced by real PS2 GS Y-based height fog!)
      next if slug == "dungeon2" && (fp.starts_with?("Clouds/") || fp.starts_with?("Room/Clouds/"))
      if n.type == "MeshInstance3D"
        append_mesh_node!(n, scene, Tscn.identity_mat4, assembler, slug)
      elsif inst_id = n.instance_ext_id
        if ext = scene.ext_resources[inst_id]?
          # Skip dynamic instanced actors (handled separately!)
          next if ext.path.includes?("make_birds.tscn") || ext.path.includes?("apple.tscn") ||
                  ext.path.includes?("hovering_pawn.tscn") || ext.path.includes?("text_popup.tscn")
          append_instanced_scene!(res_to_abs(ext.path), scene.world_transform(n), assembler)
        end
      end
    end

    # Special CSG stage geometry for `credits` (`Stay Area` 100x100 black floor + 3.0x3.0 hollow white border)
    if slug == "credits"
      blk_mat = assembler.ensure_material("", StaticArray[8_u8, 8_u8, 10_u8, 255_u8], cull_mode: 0_u8)
      wht_mat = assembler.ensure_material("", StaticArray[245_u8, 242_u8, 232_u8, 255_u8], cull_mode: 0_u8)
      flr = MeshImp.create_box(100.0_f32, 0.1_f32, 100.0_f32, blk_mat)
      assembler.add_mesh(flr, blk_mat, StaticArray[1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, -12.44_f32, 0.0_f32, 1.0_f32])
      # 4 white border bars forming 3.0x3.0 outer minus 2.7x2.7 inner at y = -12.24
      [
        {3.0_f32, 0.12_f32, 0.15_f32, 0.0_f32, -12.24_f32, 1.425_f32},
        {3.0_f32, 0.12_f32, 0.15_f32, 0.0_f32, -12.24_f32, -1.425_f32},
        {0.15_f32, 0.12_f32, 2.7_f32, 1.425_f32, -12.24_f32, 0.0_f32},
        {0.15_f32, 0.12_f32, 2.7_f32, -1.425_f32, -12.24_f32, 0.0_f32},
      ].each do |(bx, by, bz, px, py, pz)|
        bar = MeshImp.create_box(bx, by, bz, wht_mat)
        assembler.add_mesh(bar, wht_mat, StaticArray[1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, px, py, pz, 1.0_f32])
      end
    elsif slug == "bathroom"
      # Crisp transparent-background wall graffiti decal (`source_assets/r18_bathroom/bathroom_decal.png`: "For a good time call 766-7474")
      # placed flush on a uniform bright white wall spot on `Wall X+` (`x = +7.475m`, `y = +1.28m`, `z = +2.55m`, `0.62m x 0.62m`).
      bdec_src = File.join(OUT_ROOT, "source_assets/r18_bathroom/bathroom_decal.png")
      raise "Missing bathroom_decal.png at #{bdec_src}" unless File.exists?(bdec_src)
      bdec_inf = TexCond.condition_to_cbt(
        bdec_src, File.join(out_dir, "bdec.cbt"),
        explicit_width: 128, explicit_height: 128,
        alpha_cutout: true, nearest_scale: true
      )
      assembler.tex_cache["bathroom_decal"] = {"bdec.cbt", bdec_inf.vram_bytes}
      assembler.total_vram_bytes += bdec_inf.vram_bytes
      bdec_mat = assembler.ensure_material("bdec.cbt", StaticArray[255_u8, 255_u8, 255_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
      bdec_q = MeshImp.create_subdivided_quad(0.62_f32, 0.62_f32, 1, 1, bdec_mat)
      eps128 = 0.5_f32 / 128.0_f32
      MeshImp.apply_uv_transform!(bdec_q, 1.0_f32 - 2.0_f32 * eps128, 1.0_f32 - 2.0_f32 * eps128, eps128, eps128)
      assembler.add_mesh(
        bdec_q, bdec_mat,
        StaticArray[
          0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32,
          0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32,
          -1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32,
          7.475_f32, 1.28_f32, 2.55_f32, 1.0_f32,
        ]
      )
    elsif slug == "space_room"
      # Deep-purple `THE-MOON` easter-egg ceiling decal (`256x64` transparent-background `.cbt` rendered with `room2font2.ttf`)
      # mounted facing downward (`-Y`) on the `y = +12.35m` ceiling plane (`7.6m x 1.9m` at `x = +7.5m, z = 0.0m`).
      moon_inf = bake_text_panel_cbt(
        ["THE-MOON"],
        File.join(SOUPJAM_ROOT, "font/room2font2.ttf"),
        File.join(out_dir, "m_moon.cbt"),
        width: 256,
        height: 64,
        point_size: 42,
        line_step: 48,
        top_pad: 8,
        r: 112_u8,
        g_col: 34_u8,
        b: 176_u8
      )
      assembler.tex_cache["space_moon_decal"] = {"m_moon.cbt", moon_inf.vram_bytes}
      assembler.total_vram_bytes += moon_inf.vram_bytes
      moon_mat = assembler.ensure_material("m_moon.cbt", StaticArray[255_u8, 255_u8, 255_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
      moon_q = MeshImp.create_subdivided_quad(7.6_f32, 1.9_f32, 2, 1, moon_mat)
      eps_u = 0.5_f32 / 256.0_f32
      eps_v = 0.5_f32 / 64.0_f32
      MeshImp.apply_uv_transform!(moon_q, 1.0_f32 - 2.0_f32 * eps_u, 1.0_f32 - 2.0_f32 * eps_v, eps_u, eps_v)
      assembler.add_mesh(
        moon_q, moon_mat,
        StaticArray[
          0.0_f32, 0.0_f32, -1.0_f32, 0.0_f32,
          1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32,
          0.0_f32, -1.0_f32, 0.0_f32, 0.0_f32,
          7.5_f32, 12.35_f32, 0.0_f32, 1.0_f32,
        ]
      )
    end

    # Hardware STQ + 5-plane Sutherland-Hodgman frustum clipping handles large polygons directly;
    # fogged walls/planes already build subdivided grids in scene_extractor.cr!
    subdiv_edge = (slug == "ghost_room" || slug == "always_listening") ? 14.0_f32 : 0.0_f32
    room_mdl = assembler.build_model("room_#{idx}", subdivide_edge: subdiv_edge)
    cbm_slice = room_mdl.to_cbm
    File.write(File.join(out_dir, "room.cbm"), cbm_slice)
    res.cbm_bytes = cbm_slice.size
    res.mesh_batches = room_mdl.meshes.size
    tot_v = 0
    tot_t = 0
    room_mdl.meshes.each do |m|
      tot_v += m.vertex_count
      tot_t += m.triangle_count
    end
    res.static_verts = tot_v
    res.static_tris = tot_t
    res.texture_slots += assembler.tex_cache.size
    res.vram_bytes += assembler.total_vram_bytes

    # TitleCard (`tc.cbt`)
    if tc_node = scene.find_node("Room/TitleCard")
      tc_mdim = (slug == "how_to_strip_your_baby") ? 512 : 256
      if t_inf = bake_texture_ref(tc_node.props["texture"]?, scene, File.join(out_dir, "tc.cbt"), max_dim: tc_mdim)
        res.has_titlecard = true
        res.texture_slots += 1
        res.vram_bytes += t_inf.vram_bytes
      end
    end

    # Room Music (`music.cas`) — skip for `the_press_conference` and `skull` (handled by custom timeline bakers!)
    existing_cas = File.join(out_dir, "music.cas")
    if slug != "the_press_conference" && slug != "skull"
      if ARGV.includes?("--reuse-audio") && File.exists?(existing_cas) && File.size(existing_cas) > 512
        res.music_cas = "music.cas"
        res.music_loop = (slug != "credits")
        File.open(existing_cas, "rb") do |f|
          hdr = Citrine::Importers::CasHeader.read(f)
          res.music_duration = hdr.duration_ms.to_f32 / 1000.0_f32
        end
      else
        case slug
        when "helicopter"
          # radio.ogg has volume_db = -25.0 (0.056x linear) relative to helicopter.ogg!
          dur = mix_dual_ambient_to_cas(
            File.join(SOUPJAM_ROOT, "rooms/helicopter/helicopter.ogg"),
            File.join(SOUPJAM_ROOT, "rooms/helicopter/radio.ogg"),
            File.join(out_dir, "music.cas"), 0.85_f32, 0.048_f32
          )
          res.music_cas = "music.cas"
          res.music_duration = dur
        when "always_listening"
          dur = mix_dual_ambient_to_cas(
            File.join(SOUPJAM_ROOT, "rooms/always_listening/gutteral noises.ogg"),
            File.join(SOUPJAM_ROOT, "rooms/always_listening/sfx.ogg"),
            File.join(out_dir, "music.cas"), 0.75_f32, 0.60_f32
          )
          res.music_cas = "music.cas"
          res.music_duration = dur
        when "bathroom"
          # music.ogg (-15 dB = 0.18x) + peepee.ogg (-7 dB = 0.45x) so voice lines cut through clearly!
          dur = mix_dual_ambient_to_cas(
            File.join(SOUPJAM_ROOT, "rooms/bathroom/music.ogg"),
            File.join(SOUPJAM_ROOT, "rooms/bathroom/peepee.ogg"),
            File.join(out_dir, "music.cas"), 0.18_f32, 0.45_f32
          )
          res.music_cas = "music.cas"
          res.music_duration = dur
        when "sad_cactus"
          dur = mix_dual_ambient_to_cas(
            File.join(SOUPJAM_ROOT, "rooms/sad_cactus/music.ogg"),
            File.join(SOUPJAM_ROOT, "rooms/sad_cactus/cry.ogg"),
            File.join(out_dir, "music.cas"), 0.80_f32, 0.55_f32
          )
          res.music_cas = "music.cas"
          res.music_duration = dur
        when "flyaway"
          # crows.ogg has volume_db = +6.809 dB (~2.19x linear)!
          crows_abs = File.join(SOUPJAM_ROOT, "rooms/flyaway/crows.ogg")
          if File.exists?(crows_abs)
            dur = bake_cas_gain(crows_abs, File.join(out_dir, "music.cas"), gain: 2.19_f32, loop_audio: true)
            res.music_cas = "music.cas"
            res.music_duration = dur
          end
        when "error"
          # error/music.mp3 has volume_db = -15.0 (~0.18x linear)!
          err_abs = File.join(SOUPJAM_ROOT, "rooms/error/music.mp3")
          if File.exists?(err_abs)
            dur = bake_cas_gain(err_abs, File.join(out_dir, "music.cas"), gain: 0.18_f32, loop_audio: true)
            res.music_cas = "music.cas"
            res.music_duration = dur
          end
        when "dungeon2"
          # dungeon2/music.ogg has volume_db = -9.619 (~0.33x linear)!
          d2_abs = File.join(SOUPJAM_ROOT, "rooms/dungeon2/music.ogg")
          if File.exists?(d2_abs)
            dur = bake_cas_gain(d2_abs, File.join(out_dir, "music.cas"), gain: 0.35_f32, loop_audio: true)
            res.music_cas = "music.cas"
            res.music_duration = dur
          end
        else
          mus_ref = room_node.try(&.props["music"]?) || scene.find_node("Room/Music").try(&.props["stream"]?)
          if mref = extract_ref(mus_ref)
            if mext = scene.ext_resources[mref[1]]?
              mabs = res_to_abs(mext.path)
              if File.exists?(mabs)
                loop_m = (slug != "credits")
                Media.convert_to_cas(mabs, File.join(out_dir, "music.cas"), bitrate: 96_000, channels: 1, loop_audio: loop_m)
                res.music_cas = "music.cas"
                res.music_loop = loop_m
                File.open(File.join(out_dir, "music.cas"), "rb") do |f|
                  hdr = Citrine::Importers::CasHeader.read(f)
                  res.music_duration = hdr.duration_ms.to_f32 / 1000.0_f32
                end
              end
            end
          end
        end
      end
    end

    # Custom Room Footsteps (matches both `NodePath("../...")` and `NodePath("Footsteps/...")`)
    if fs_raw = room_node.try(&.props["footsteps"]?)
      fs_idx = 0
      fs_raw.scan(/NodePath\("([^"]+)"\)/) do |md|
        raw_np = md[1]
        npath = raw_np.starts_with?("../") ? raw_np[3..-1] : "Room/#{raw_np}"
        fn = scene.find_node(npath) || scene.find_node(raw_np)
        if fn
          if sref = extract_ref(fn.props["stream"]?)
            if sext = scene.ext_resources[sref[1]]?
              next if sext.path.starts_with?("res://sounds/footstep") # covered by global step1..4!
              vag_fn = "fs#{fs_idx}.vag"
              vol_db = fn.props["volume_db"]?.try(&.strip.to_f32?) || 0.0_f32
              fs_gain = if slug == "a_sunday_drive"
                          0.28_f32
                        else
                          (10.0_f64 ** (vol_db.to_f64 / 20.0_f64)).to_f32.clamp(0.08_f32, 2.5_f32)
                        end
              spu_b, _ = bake_vag_gain(res_to_abs(sext.path), File.join(out_dir, vag_fn), 11_025, gain: fs_gain)
              if spu_b > 0
                res.footsteps << vag_fn
                res.vag_slots += 1
                res.spu_bytes += spu_b
                fs_idx += 1
              end
            end
          end
        end
      end
    end

    # Build 3D Colliders, Triggers, & Interactive Click Targets -> `world.ccol`
    colliders = [] of ColBake::ColliderSpec
    tri_specs = [] of ColBake::TriSpec
    layer_world = 1_u16
    layer_exit = 4_u16
    layer_interact = 8_u16

    # 1. Floor AABB (padded +4m in X/Z so player always touches exit wall trigger before edge)
    flr_y = -rsize[1] * 0.5_f32 - 0.25_f32
    flr_hy = 0.25_f32
    if flr_shape_node = scene.find_node("Room/Floor/Shape")
      fwt = scene.world_transform(flr_shape_node)
      flr_y = fwt[13]
      if fs_ref = extract_ref(flr_shape_node.props["shape"]?)
        if fsub = scene.sub_resources[fs_ref[1]]?
          bsz = Tscn.parse_vec3(fsub.props["size"]?, {rsize[0], 0.5_f32, rsize[2]})
          flr_hy = bsz[1] * 0.5_f32
        end
      end
    end
    colliders << ColBake::ColliderSpec.new(
      kind: ColBake::ShapeKind::AABB,
      layer: layer_world,
      cx: 0.0_f32, cy: flr_y, cz: 0.0_f32,
      ex: rsize[0] * 0.5_f32 + 4.0_f32, ey: flr_hy, ez: rsize[2] * 0.5_f32 + 4.0_f32
    )

    # 2. Room outer walls: solid in `starting_room`, `LAYER_EXIT` triggers (`WorldIds::EXIT_WALL_TRIGGER`) in all other rooms!
    hx_w = rsize[0] * 0.5_f32
    hy_w = rsize[1] * 0.6_f32
    hz_w = rsize[2] * 0.5_f32
    wall_cy = (slug == "architect") ? 2.0_f32 : 0.0_f32
    is_exit = (slug != "starting_room")
    w_layer = is_exit ? layer_exit : layer_world
    w_uid = is_exit ? SoloOasis::WorldIds::EXIT_WALL_TRIGGER.to_u16 : SoloOasis::WorldIds::SOLID_WORLD.to_u16
    [
      {hx_w, 0.0_f32, 0.5_f32, hy_w, hz_w + 1.0_f32},
      {-hx_w, 0.0_f32, 0.5_f32, hy_w, hz_w + 1.0_f32},
      {0.0_f32, hz_w, hx_w + 1.0_f32, hy_w, 0.5_f32},
      {0.0_f32, -hz_w, hx_w + 1.0_f32, hy_w, 0.5_f32},
    ].each do |(wx, wz, ex, ey, ez)|
      colliders << ColBake::ColliderSpec.new(
        kind: ColBake::ShapeKind::AABB, is_trigger: is_exit, layer: w_layer, user_id: w_uid,
        cx: wx, cy: wall_cy, cz: wz, ex: ex, ey: ey, ez: ez
      )
    end

    # Helper to append a CollisionShape3D node
    add_shape_node = ->(cs_node : Tscn::SceneNode, is_trig : Bool, layer : UInt16, uid : Int32) : Nil {
      sref = extract_ref(cs_node.props["shape"]?)
      return unless sref
      ssub = scene.sub_resources[sref[1]]?
      return unless ssub
      wt = scene.world_transform(cs_node)
      cx, cy, cz = wt[12], wt[13], wt[14]
      if slug == "the_press_conference" && cs_node.full_path.starts_with?("Stuff/Bounds/")
        # Move podium boundary colliders forward (-X) closer to the podium (`x = -6.711m`)!
        cx -= 2.65_f32
      end
      yaw = ::Math.atan2(wt[2].to_f64, wt[0].to_f64).to_f32
      uid_u16 = uid.clamp(0, 65535).to_u16

      case ssub.type
      when "BoxShape3D"
        sz = Tscn.parse_vec3(ssub.props["size"]?, {1.0_f32, 1.0_f32, 1.0_f32})
        # Extract scale magnitudes from basis columns
        sx = ::Math.sqrt((wt[0]*wt[0] + wt[1]*wt[1] + wt[2]*wt[2]).to_f64).to_f32
        sy = ::Math.sqrt((wt[4]*wt[4] + wt[5]*wt[5] + wt[6]*wt[6]).to_f64).to_f32
        sz_m = ::Math.sqrt((wt[8]*wt[8] + wt[9]*wt[9] + wt[10]*wt[10]).to_f64).to_f32
        hx = sz[0] * 0.5_f32 * (sx > 0.001_f32 ? sx : 1.0_f32)
        hy = sz[1] * 0.5_f32 * (sy > 0.001_f32 ? sy : 1.0_f32)
        hz = sz[2] * 0.5_f32 * (sz_m > 0.001_f32 ? sz_m : 1.0_f32)
        if ::Math.sin(yaw.to_f64).abs > 0.05 && ::Math.cos(yaw.to_f64).abs > 0.05
          colliders << ColBake::ColliderSpec.new(
            kind: ColBake::ShapeKind::OBBY, is_trigger: is_trig, user_id: uid_u16, layer: layer,
            cx: cx, cy: cy, cz: cz, ex: hx, ey: hy, ez: hz, yaw_rad: -yaw
          )
        elsif ::Math.sin(yaw.to_f64).abs > 0.707
          # 90-degree rotated box -> swap hx and hz as fast AABB!
          colliders << ColBake::ColliderSpec.new(
            kind: ColBake::ShapeKind::AABB, is_trigger: is_trig, user_id: uid_u16, layer: layer,
            cx: cx, cy: cy, cz: cz, ex: hz, ey: hy, ez: hx
          )
        else
          colliders << ColBake::ColliderSpec.new(
            kind: ColBake::ShapeKind::AABB, is_trigger: is_trig, user_id: uid_u16, layer: layer,
            cx: cx, cy: cy, cz: cz, ex: hx, ey: hy, ez: hz
          )
        end
      when "CylinderShape3D"
        rad = ssub.props["radius"]?.try(&.strip.to_f32?) || 0.5_f32
        hgt = ssub.props["height"]?.try(&.strip.to_f32?) || 2.0_f32
        colliders << ColBake::ColliderSpec.new(
          kind: ColBake::ShapeKind::CylinderY, is_trigger: is_trig, user_id: uid_u16, layer: layer,
          cx: cx, cy: cy, cz: cz, ex: rad, ey: hgt * 0.5_f32, ez: rad
        )
      when "SphereShape3D"
        rad = ssub.props["radius"]?.try(&.strip.to_f32?) || 0.5_f32
        colliders << ColBake::ColliderSpec.new(
          kind: ColBake::ShapeKind::Sphere, is_trigger: is_trig, user_id: uid_u16, layer: layer,
          cx: cx, cy: cy, cz: cz, ex: rad, ey: rad, ez: rad
        )
      when "ConcavePolygonShape3D"
        if !is_trig && (faces_raw = ssub.props["data"]?)
          flts = Tscn.parse_floats_inside(faces_raw)
          t_cnt = flts.size // 9
          t_cnt.times do |ti|
            pts_w = StaticArray(Float32, 9).new(0.0_f32)
            3.times do |vi|
              base = ti * 9 + vi * 3
              lx, ly, lz = flts[base], flts[base + 1], flts[base + 2]
              pts_w[vi * 3 + 0] = wt[0] * lx + wt[4] * ly + wt[8] * lz + wt[12]
              pts_w[vi * 3 + 1] = wt[1] * lx + wt[5] * ly + wt[9] * lz + wt[13]
              pts_w[vi * 3 + 2] = wt[2] * lx + wt[6] * ly + wt[10] * lz + wt[14]
            end
            tri_specs << ColBake::TriSpec.new(
              pts_w[0], pts_w[1], pts_w[2],
              pts_w[3], pts_w[4], pts_w[5],
              pts_w[6], pts_w[7], pts_w[8],
              layer: layer_world
            )
          end
        end
      end
    }

    # 3. Scan StaticBody3D & Area3D nodes for world colliders, proximity triggers, and ClickAction targets
    zone_uid_seq = SoloOasis::WorldIds::ZONE_TRIGGER_BASE
    click_uid_seq = SoloOasis::WorldIds::INTERACT_PROP_BASE
    ov_tex_seq = 0
    ov_sfx_seq = 0
    ov_tex_cache = Hash(String, Tuple(String, TexCond::ConditionedInfo)).new
    click_tex_cache = Hash(String, Tuple(String, Int32, Int32)).new

    scene.nodes.each do |n|
      fp = n.full_path
      next if fp == "Room/Floor" || fp == "Room/Wall" || fp.starts_with?("Room/Floor Navigation")

      if n.type == "StaticBody3D"
        has_click = scene.nodes.any? { |cn| cn.parent == fp && (cn.name == "ClickAction" || cn.name == "OnClick") }
        col_layer = n.props["collision_layer"]?.try(&.strip.to_i?) || 1

        if has_click || col_layer == 8
          uid = click_uid_seq
          click_uid_seq += 1
          scene.nodes.each do |cn|
            add_shape_node.call(cn, true, layer_interact, uid) if cn.parent == fp && cn.type == "CollisionShape3D"
          end
          wt = scene.world_transform(n)
          # Check if dungeon2 collectible (`Node/*`)
          if slug == "dungeon2"
            click_node = scene.nodes.find { |cn| cn.parent == fp && cn.name == "ClickAction" }
            spr_node = scene.nodes.find { |cn| cn.parent == fp && cn.type == "Sprite3D" }
            money_val = click_node.try(&.props["money"]?.try(&.strip.to_i?)) || 200_000
            t_fn = ""
            ww = 1.0_f32
            wh = 1.0_f32
            if spr_node
              psize = spr_node.props["pixel_size"]?.try(&.strip.to_f32?) || 0.01_f32
              tref = spr_node.props["texture"]? || ""
              if cached = click_tex_cache[tref]?
                t_fn, sw, sh = cached
                ww = sw.to_f32 * psize
                wh = sh.to_f32 * psize
              else
                cand_fn = sprintf("ct%02d.cbt", click_tex_cache.size)
                if inf = bake_texture_ref(tref, scene, File.join(out_dir, cand_fn), max_dim: 128, alpha_cutout: true, nearest_scale: true)
                  res.texture_slots += 1
                  res.vram_bytes += inf.vram_bytes
                  click_tex_cache[tref] = {cand_fn, inf.source_width, inf.source_height}
                  t_fn = cand_fn
                  ww = inf.source_width.to_f32 * psize
                  wh = inf.source_height.to_f32 * psize
                end
              end
            end
            res.clicks << ClickPropMeta.new(uid, t_fn, wt[12], wt[13], wt[14], ww, wh, money_val)
          else
            res.clicks << ClickPropMeta.new(uid, "", wt[12], wt[13], wt[14], 1.0_f32, 1.0_f32, 0)
          end
        else
          scene.nodes.each do |cn|
            add_shape_node.call(cn, false, layer_world, SoloOasis::WorldIds::SOLID_WORLD) if cn.parent == fp && cn.type == "CollisionShape3D"
          end
        end
      elsif n.type == "Area3D"
        col_layer = n.props["collision_layer"]?.try(&.strip.to_i?) || 0
        has_click = scene.nodes.any? { |cn| cn.parent == fp && (cn.name == "ClickAction" || cn.name == "OnClick") }
        if col_layer == 8 || has_click
          uid = click_uid_seq
          click_uid_seq += 1
          scene.nodes.each do |cn|
            add_shape_node.call(cn, true, layer_interact, uid) if cn.parent == fp && cn.type == "CollisionShape3D"
          end
          wt = scene.world_transform(n)
          res.clicks << ClickPropMeta.new(uid, "", wt[12], wt[13], wt[14], 1.0_f32, 1.0_f32, 0)
        else
          # Assign deterministic user_ids for starting_room portals vs standard proximity zones
          uid = if slug == "starting_room"
                  case fp
                  when "Beef/Info"          then SoloOasis::StartingRoomItems::ZONE_BEEF_CARD
                  when "Chicken/Info"       then SoloOasis::StartingRoomItems::ZONE_CHICKEN_CARD
                  when "Veggie/Info"        then SoloOasis::StartingRoomItems::ZONE_VEGGIE_CARD
                  when "Mushroom/Info"      then SoloOasis::StartingRoomItems::ZONE_MUSHROOM_CARD
                  when "Beef/Next Soup"     then SoloOasis::StartingRoomItems::PORTAL_BEEF_SOUP
                  when "Chicken/Next Soup"  then SoloOasis::StartingRoomItems::PORTAL_CHICKEN_SOUP
                  when "Veggie/Next Soup"   then SoloOasis::StartingRoomItems::PORTAL_VEGGIE_SOUP
                  when "Mushroom/Next Soup" then SoloOasis::StartingRoomItems::PORTAL_MUSHROOM_SOUP
                  else                           zone_uid_seq += 1
                  end
                else
                  u = zone_uid_seq
                  zone_uid_seq += 1
                  u
                end

          scene.nodes.each do |cn|
            add_shape_node.call(cn, true, layer_world, uid) if cn.parent == fp && cn.type == "CollisionShape3D"
          end

          # Extract child TextureRect / Label / AudioStreamPlayer for standard proximity overlays
          # (marblewolf renders its VBox capsule + 3 RichTextLabel rainbows directly in MarbleWolfLogic!)
          if uid < SoloOasis::WorldIds::DYNAMIC_BODY_BASE && !["skull", "sad_cactus", "crystal", "architect", "bathroom", "marblewolf"].includes?(slug)
            bg1 = ""
            bg2 = ""
            lbl_txt = ""
            sfx1 = ""
            sfx_rev = ""
            x1, y1, w1, h1 = 180, 110, 280, 220
            x2, y2, w2, h2 = 180, 110, 280, 220
            tx, ty, tw, th = 120, 180, 400, 100
            fsize = case slug
                    when "starting_room" then 18
                    when "pineapple"     then 23
                    else                      16
                    end
            talign = (slug == "pineapple") ? 0 : 1
            tblack = (slug == "starting_room")

            scene.nodes.each do |cn|
              next unless cn.parent == fp || cn.parent.starts_with?("#{fp}/")
              next if cn.props["visible"]?.try(&.strip) == "false"
              if cn.type == "TextureRect"
                tex_prop_key = "#{slug}:#{cn.props["texture"]?}"
                t_out = ""
                pad_v_num = 1
                pad_v_den = 1
                pad_v_top = 0
                from_cache = false
                ov_inf : TexCond::ConditionedInfo? = nil

                if (slug == "starting_room") && (cached_ov = ov_tex_cache[tex_prop_key]?)
                  t_out = cached_ov[0]
                  ov_inf = cached_ov[1]
                  from_cache = true
                else
                  t_out = sprintf("ov%d.cbt", ov_tex_seq)
                  ov_inf = if slug == "medieval"
                             # Bake Death of King Arthur top title banner at crisp 512x64 resolution!
                             if tref = extract_ref(cn.props["texture"]?)
                               if text_r = scene.ext_resources[tref[1]]?
                                 TexCond.condition_to_cbt(res_to_abs(text_r.path), File.join(out_dir, t_out), explicit_width: 512, explicit_height: 64)
                               end
                             end
                           elsif slug == "starting_room"
                             # Bake index notecard at crisp 256x256 POT shared across all 4 track cards!
                             if tref = extract_ref(cn.props["texture"]?)
                               if text_r = scene.ext_resources[tref[1]]?
                                 TexCond.condition_to_cbt(res_to_abs(text_r.path), File.join(out_dir, t_out), explicit_width: 256, explicit_height: 256)
                               end
                             end
                           elsif slug == "dungeon1" || slug == "dungeon2"
                             # Losslessly center 256x67 pixel-art `textbox.png` onto a 256x128 transparent PSMT8 canvas
                             # so zero pixel rows are dropped and the visible sign renders at exact 3.821:1 aspect ratio!
                             if tref = extract_ref(cn.props["texture"]?)
                               if text_r = scene.ext_resources[tref[1]]?
                                 src_p = res_to_abs(text_r.path)
                                 tw_s, th_s = TexCond.probe_image_size(src_p)
                                 if tw_s == 256 && th_s > 64 && th_s <= 128
                                   tup = FFmpeg::Image.decode_rgba(src_p, scale: FFmpeg::ScaleAlgo::Point)
                                   raise "Failed decoding #{src_p}" unless tup && tup[0].size >= tw_s * th_s * 4
                                   raw_tb = tup[0]
                                   canvas = Bytes.new(256 * 128 * 4, 0_u8)
                                   pad_v_top = (128 - th_s) // 2
                                   pad_v_num = 128
                                   pad_v_den = th_s
                                   canvas[pad_v_top * 256 * 4, tw_s * th_s * 4].copy_from(raw_tb[0, tw_s * th_s * 4])
                                   t_pad, _ = TexCond.quantize_psmt8_adaptive(canvas, 256, 128, alpha_cutout: true)
                                   File.write(File.join(out_dir, t_out), t_pad.to_cbt)
                                   TexCond::ConditionedInfo.new(tw_s, th_s, 256, 128, t_pad.vram_bytes, true)
                                 else
                                   bake_texture_ref(cn.props["texture"]?, scene, File.join(out_dir, t_out), max_dim: 256)
                                 end
                               end
                             end
                           elsif slug == "how_to_strip_your_baby"
                             if tref = extract_ref(cn.props["texture"]?)
                               if text_r = scene.ext_resources[tref[1]]?
                                 TexCond.condition_to_cbt(res_to_abs(text_r.path), File.join(out_dir, t_out), explicit_width: 512, explicit_height: 512)
                               end
                             end
                           else
                             ov_mdim = (slug == "wraths_room" || slug == "train") ? 256 : 512
                             bake_texture_ref(cn.props["texture"]?, scene, File.join(out_dir, t_out), max_dim: ov_mdim)
                           end
                end

                if ov_inf
                  unless from_cache
                    ov_tex_seq += 1
                    res.texture_slots += 1
                    res.vram_bytes += ov_inf.vram_bytes
                    ov_tex_cache[tex_prop_key] = {t_out, ov_inf} if slug == "starting_room"
                  end
                  rx, ry, rw_p, rh_p = if slug == "how_to_strip_your_baby"
                                         bg1.empty? ? {14, 8, 166, 169} : {20, 186, 152, 244}
                                       elsif slug == "starting_room"
                                         {20, 58, 288, 164}
                                       elsif slug == "pineapple"
                                         {24, 38, 396, 88}
                                       elsif slug == "medieval"
                                         {50, 396, 539, 24}
                                       else
                                         compute_control_ps2_rect(cn, is_label: false, def_w: ov_inf.source_width, def_h: ov_inf.source_height)
                                       end
                  if pad_v_num != pad_v_den
                    full_h = (rh_p * pad_v_num + (pad_v_den // 2)) // pad_v_den
                    ry = ry - ((full_h * pad_v_top + (pad_v_num // 2)) // pad_v_num)
                    rh_p = full_h
                  end
                  if bg1.empty?
                    bg1 = t_out
                    x1, y1, w1, h1 = rx, ry, rw_p, rh_p
                  else
                    bg2 = t_out
                    x2, y2, w2, h2 = rx, ry, rw_p, rh_p
                  end
                end
              elsif cn.type == "Label" || cn.type == "RichTextLabel"
                raw_t = unquote(cn.props["text"]?).gsub(/\[[^\]]+\]/, "")
                # Trim only outer blank edges while preserving internal double newlines (`\n\n`) and line indentation!
                clean_t = raw_t.gsub(/\A[\r\n]+|[\r\n]+\z/, "")
                if !clean_t.strip.empty?
                  rx, ry, rw_p, rh_p = case slug
                                       when "starting_room" then {34, 66, 260, 148}
                                       when "pineapple"     then {44, 42, 358, 80}
                                       when "wraths_room"   then {220, 316, 200, 68}
                                       else                      compute_control_ps2_rect(cn, is_label: true)
                                       end
                  tx, ty, tw, th = rx, ry, rw_p, rh_p
                  if ha = cn.props["horizontal_alignment"]?.try(&.strip.to_i?)
                    talign = ha
                  end
                  lbl_txt = lbl_txt.empty? ? clean_t : "#{lbl_txt}\n#{clean_t}"
                end
              elsif (cn.type == "AudioStreamPlayer" || cn.type == "AudioStreamPlayer3D") && cn.name != "StfuPotatoPete"
                if sref = extract_ref(cn.props["stream"]?)
                  if sext = scene.ext_resources[sref[1]]?
                    v_fn = sprintf("zs%d.vag", ov_sfx_seq)
                    ov_sfx_seq += 1
                    vol_db = cn.props["volume_db"]?.try(&.strip.to_f32?) || 0.0_f32
                    z_gain = (10.0_f64 ** (vol_db.to_f64 / 20.0_f64)).to_f32.clamp(0.15_f32, 2.5_f32)
                    sb, _ = bake_vag_gain(res_to_abs(sext.path), File.join(out_dir, v_fn), 11_025, gain: z_gain)
                    if sb > 0
                      res.vag_slots += 1
                      res.spu_bytes += sb
                      if cn.name.upcase.includes?("REVERSE")
                        sfx_rev = v_fn
                      else
                        sfx1 = v_fn
                      end
                    end
                  end
                end
              end
            end

            fade_t = (slug == "wraths_room") ? 1.0_f32 : 0.5_f32
            if !bg1.empty? || !lbl_txt.empty? || !sfx1.empty?
              res.zones << ZoneOverlayMeta.new(
                uid, bg1, bg2, lbl_txt, sfx1, sfx_rev, fade_t,
                x1, y1, w1, h1, x2, y2, w2, h2,
                tx, ty, tw, th, fsize, talign, tblack
              )
            end
          end
        end
      end
    end

    # Special HoveringPawn gaze targets in `topple` (13 instanced hovering_pawn.tscn nodes!)
    if slug == "topple"
      pawn_uid = 50
      scene.nodes.each do |n|
        if (iid = n.instance_ext_id) && scene.ext_resources[iid]?.try(&.path.includes?("hovering_pawn.tscn"))
          wt = scene.world_transform(n)
          colliders << ColBake::ColliderSpec.new(
            kind: ColBake::ShapeKind::AABB, is_trigger: true, user_id: pawn_uid.to_u16, layer: layer_interact,
            cx: wt[12], cy: wt[13] + 1.78_f32, cz: wt[14],
            ex: 0.91_f32, ey: 1.78_f32, ez: 0.93_f32
          )
          res.clicks << ClickPropMeta.new(pawn_uid, "", wt[12], wt[13], wt[14], 1.3_f32, 1.3_f32, 0)
          pawn_uid += 1
        end
      end
    end

    ccol_slice = ColBake.encode(colliders, tri_specs)
    File.write(File.join(out_dir, "world.ccol"), ccol_slice)
    res.ccol_bytes = ccol_slice.size
    res.collider_count = colliders.size
    res.bvh_tris = tri_specs.size

    # 4. Extract Standard 3D `Sprite3D` Props (skipping custom-animated sprites handled per-room)
    spr_tex_cache = Hash(String, Tuple(String, Int32, Int32)).new
    scene.nodes.each do |n|
      next unless n.type == "Sprite3D"
      fp = n.full_path
      next if slug == "the_press_conference" && (fp.includes?("Bill") || fp.includes?("List") || fp.includes?("Drawing"))
      next if slug == "skull" || slug == "space_room" || slug == "helicopter"
      next if slug == "dungeon2" && fp.starts_with?("Node/")
      next if slug == "thebuns" && fp.includes?("Mookie")
      next if slug == "wraths_room" && fp == "Wrath"

      tref = n.props["texture"]?
      next unless tref
      psize = n.props["pixel_size"]?.try(&.strip.to_f32?) || 0.01_f32
      bmode_raw = n.props["billboard"]?.try(&.strip.to_i?) || 0
      axis_raw = n.props["axis"]?.try(&.strip.to_i?) || 2
      col = Tscn.parse_color(n.props["modulate"]?)

      t_fn = ""
      sw = 64
      sh = 64
      if cached = spr_tex_cache[tref]?
        t_fn, sw, sh = cached
      else
        cand_fn = sprintf("sp%02d.cbt", spr_tex_cache.size)
        spr_mdim = case slug
                   when "medieval", "how_to_strip_your_baby", "satan", "bathroom", "workplace-2025-gh",
                        "this_scene_took_12_hours_to_make", "thebuns", "the_press_conference"
                     512
                   else
                     256
                   end
        inf = if slug == "how_to_strip_your_baby"
                if et = extract_ref(tref)
                  if text_r = scene.ext_resources[et[1]]?
                    TexCond.condition_to_cbt(res_to_abs(text_r.path), File.join(out_dir, cand_fn), explicit_width: 512, explicit_height: 512, alpha_cutout: true)
                  end
                end
              elsif slug == "sad_cactus"
                # Preserve every pixel of `cactus.png` (42x60) at crisp 2.1x..3x POT with nearest-neighbor scaling!
                if et = extract_ref(tref)
                  if text_r = scene.ext_resources[et[1]]?
                    TexCond.condition_to_cbt(
                      res_to_abs(text_r.path), File.join(out_dir, cand_fn),
                      explicit_width: 128, explicit_height: 256, alpha_cutout: true, nearest_scale: true
                    )
                  end
                end
              else
                bake_texture_ref(tref, scene, File.join(out_dir, cand_fn), max_dim: spr_mdim, alpha_cutout: true)
              end
        if inf
          res.texture_slots += 1
          res.vram_bytes += inf.vram_bytes
          spr_tex_cache[tref] = {cand_fn, inf.source_width, inf.source_height}
          t_fn = cand_fn
          sw = inf.source_width
          sh = inf.source_height
        end
      end
      next if t_fn.empty?

      wt = scene.world_transform(n)
      # Extract world basis scale magnitudes (`sx`, `sy`) so scaled Sprite3D nodes (e.g. wraths_room animals 0.164x & Wrath 0.405x) size accurately!
      sx_m = ::Math.sqrt((wt[0] * wt[0] + wt[1] * wt[1] + wt[2] * wt[2]).to_f64).to_f32
      sy_m = ::Math.sqrt((wt[4] * wt[4] + wt[5] * wt[5] + wt[6] * wt[6]).to_f64).to_f32
      sx_m = 1.0_f32 if sx_m < 0.0005_f32
      sy_m = 1.0_f32 if sy_m < 0.0005_f32

      # FixedWall yaw: extract normal orientation + axis=0 (+90 deg around Y, e.g. Podium!)
      yaw = ::Math.atan2(-wt[2].to_f64, wt[0].to_f64).to_f32
      yaw += 1.5707964_f32 if bmode_raw == 0 && axis_raw == 0

      mode = case bmode_raw
             when 1 then 1 # FullView
             when 2 then 2 # YLocked
             else        0 # FixedWall
             end

      bob_amp = 0.0_f32
      bob_per = 0.0_f32
      if (slug == "starting_room" && fp.ends_with?("/Soup")) || (slug == "satan" && fp == "Skull")
        bob_amp = 0.5_f32
        bob_per = 6.0_f32
      elsif slug == "ghost_room" && fp == "Ghost"
        bob_amp = 1.25_f32
        bob_per = 2.0_f32
      elsif slug == "ready"
        bob_amp = 0.5_f32
        bob_per = 3.5_f32 + ((res.sprites.size * 17) % 45).to_f32 * 0.1_f32
      end

      res.sprites << SpritePropMeta.new(
        t_fn, wt[12], wt[13], wt[14],
        sw.to_f32 * psize * sx_m, sh.to_f32 * psize * sy_m,
        mode, yaw, bob_amp, bob_per, col[3]
      )
    end

    # Also extract camera-billboarded `MeshInstance3D(QuadMesh)` nodes (e.g. `ghost_room` Moon!)
    scene.nodes.each do |n|
      next unless n.type == "MeshInstance3D"
      fp = n.full_path
      next if fp.starts_with?("Room/Wall ") || fp.starts_with?("Wall ") || fp == "Tumble Weed/Follower/Mesh"
      next if n.props["visible"]?.try(&.strip) == "false"
      mref = extract_ref(n.props["mesh"]?)
      next unless mref && mref[0] == "SubResource"
      qsub = scene.sub_resources[mref[1]]?
      next unless qsub && qsub.type == "QuadMesh"
      mat_expr = n.props["material_override"]? || n.props["surface_material_override/0"]? || qsub.props["material"]?
      mat_r = extract_ref(mat_expr)
      next unless mat_r && mat_r[0] == "SubResource"
      msub = scene.sub_resources[mat_r[1]]?
      next unless msub
      bm_raw = msub.props["billboard_mode"]?.try(&.strip.to_i?) || 0
      next unless bm_raw == 1 || bm_raw == 2
      tref = msub.props["albedo_texture"]?
      next unless tref

      t_fn = ""
      if cached = spr_tex_cache[tref]?
        t_fn = cached[0]
      else
        cand_fn = sprintf("sp%02d.cbt", spr_tex_cache.size)
        if inf = bake_texture_ref(tref, scene, File.join(out_dir, cand_fn), max_dim: 256, alpha_cutout: true)
          res.texture_slots += 1
          res.vram_bytes += inf.vram_bytes
          spr_tex_cache[tref] = {cand_fn, inf.source_width, inf.source_height}
          t_fn = cand_fn
        end
      end
      next if t_fn.empty?

      sz = Tscn.parse_vec2(qsub.props["size"]?, {1.0_f32, 1.0_f32})
      wt = scene.world_transform(n)
      sx = ::Math.sqrt((wt[0] * wt[0] + wt[1] * wt[1] + wt[2] * wt[2]).to_f64).to_f32
      sy = ::Math.sqrt((wt[4] * wt[4] + wt[5] * wt[5] + wt[6] * wt[6]).to_f64).to_f32
      col = Tscn.parse_color(msub.props["albedo_color"]?)
      res.sprites << SpritePropMeta.new(
        t_fn, wt[12], wt[13], wt[14],
        sz[0] * (sx > 0.001_f32 ? sx : 1.0_f32),
        sz[1] * (sy > 0.001_f32 ? sy : 1.0_f32),
        bm_raw == 1 ? 1 : 2, 0.0_f32, 0.0_f32, 0.0_f32, col[3]
      )
    end

    # 5. Per-Room Special Asset Bakers
    bake_special_room_assets!(slug, scene, out_dir, res)
    cas_p = File.join(out_dir, "music.cas")
    if File.exists?(cas_p)
      res.cas_bytes = File.size(cas_p).to_i32
    end

    puts sprintf("  [R%02d] %-32s GS=%2d slots (%4d KB) | SPU=%2d vags (%4d KB) | tris=%4d (%2d batches) | cols=%d sprs=%d",
      idx, slug, res.texture_slots, res.vram_bytes // 1024, res.vag_slots, res.spu_bytes // 1024, res.static_tris, res.mesh_batches, colliders.size, res.sprites.size)
    res
  end

  def self.bake_special_room_assets!(slug : String, scene : Tscn::SceneDocument, out_dir : String, res : RoomBuildResult) : Nil
    # Bake per-room TrueType `.cbf` bitmap fonts at exact 1:1 drawn point sizes with 16x supersampled anti-aliasing
    # (and synthetic stem-thickening on `starting_room/font.ttf`'s hairline strokes; 1:1 pixel snap on `m6x11.ttf`).
    font_spec = case slug
                when "starting_room" then {"rooms/starting_room/font.ttf", 18, false, true, 0.56}
                when "dungeon1"      then {"rooms/dungeon1/font.ttf", 16, false, false, 0.68}
                when "pineapple"     then {"font/room1font.ttf", 23, false, false, 0.65}
                when "sad_cactus"    then {"rooms/sad_cactus/font.ttf", 16, false, false, 0.68}
                when "topple"        then {"rooms/topple/PTSerif-Bold.ttf", 18, false, false, 0.68}
                when "dungeon2"      then {"rooms/dungeon2/font.ttf", 20, false, false, 0.68}
                when "marblewolf"    then {"rooms/marblewolf/MonoBold-backupz8jG0.ttf", 16, false, false, 0.68}
                when "wraths_room"   then {"rooms/wraths_room/m6x11.ttf", 16, true, false, 0.72}
                else                      nil
                end
    if fs = font_spec
      f_abs = File.join(SOUPJAM_ROOT, fs[0])
      f_abs = File.join(SOUPJAM_ROOT, "rooms", slug, "font.ttf") unless File.exists?(f_abs)
      fvram = bake_font_cbf(
        f_abs,
        File.join(out_dir, "font.cbf"),
        point_size: fs[1],
        pixel_snap: fs[2],
        bold: fs[3],
        contrast_gamma: fs[4]
      )
      if fvram > 0
        res.has_font = true
        # All 1:1 integer-positioned fonts sample exact atlas texels cleanly via nearest-neighbor!
        res.font_nearest = true
        res.texture_slots += 1
        res.vram_bytes += fvram
      end
    end

    case slug
    when "unknown_caller"
      # High-res 512x512 composite Dialpad (`d_bg.cbt`, preserving 100% of native 397x511 `ABC`/`DEF` letters!)
      # + 512x512 `4x4` tight-cropped individual button sprite-sheet (`d_keys.cbt`, 128x128 per button!)
      bg_png = File.join(SOUPJAM_ROOT, "rooms/unknown_caller/dialpad-bg.png")
      key_files = [
        "dialpad-1.png", "dialpad-2.png", "dialpad-3.png",
        "dialpad-4.png", "dialpad-5.png", "dialpad-6.png",
        "dialpad-7.png", "dialpad-8.png", "dialpad-9.png",
        "dialpad-star.png", "dialpad-zero.png", "dialpad-pound.png", "dialpad-x.png",
      ].map do |fn|
        p = File.join(SOUPJAM_ROOT, "rooms/unknown_caller", fn)
        raise "Missing unknown_caller dialpad texture: #{p}" unless File.exists?(p)
        p
      end

      src_w, src_h = TexCond.probe_image_size(bg_png)
      decode_rgba_native = ->(png_p : String) : Bytes {
        tup = FFmpeg::Image.decode_rgba(png_p, target_w: src_w, target_h: src_h, scale: FFmpeg::ScaleAlgo::Point)
        raise "Failed decoding #{png_p}" unless tup && tup[0].size >= src_w * src_h * 4
        tup[0][0, src_w * src_h * 4].dup
      }

      comp_rgba = decode_rgba_native.call(bg_png)
      key_crops = Array(TexCond::CropRect).new(13)
      sheet_w = 512
      sheet_h = 512
      cell_w = 128
      cell_h = 128
      sheet_rgba = Bytes.new(sheet_w * sheet_h * 4, 0_u8)

      key_files.each_with_index do |kp, ki|
        k_rgba = decode_rgba_native.call(kp)
        # Restrict bounding-box & composite scan to each button's own 3x4 keypad grid cell
        # (or top-right X corner for key 12) so stray faint canvas pixels on `dialpad-1.png`
        # and `dialpad-star.png` never stretch `1` or `*` highlights!
        win_x0, win_x1, win_y0, win_y1 = if ki < 12
                                           col_i = ki % 3
                                           row_i = ki // 3
                                           {
                                             (col_i * src_w) // 3,
                                             ((col_i + 1) * src_w) // 3,
                                             (row_i * src_h) // 4,
                                             ((row_i + 1) * src_h) // 4,
                                           }
                                         else
                                           {(src_w * 4) // 5, src_w, 0, src_h // 6}
                                         end
        min_x = src_w
        max_x = -1
        min_y = src_h
        max_y = -1
        (win_y0...win_y1).each do |y|
          r_off = y * src_w * 4
          (win_x0...win_x1).each do |x|
            off = r_off + x * 4
            ka = k_rgba[off + 3]
            if ka >= 32_u8
              if ka >= 48_u8
                min_x = x if x < min_x
                max_x = x if x > max_x
                min_y = y if y < min_y
                max_y = y if y > max_y
              end
              # Alpha-over composite onto native 397x511 dialpad canvas!
              if ka >= 250_u8
                comp_rgba[off] = k_rgba[off]
                comp_rgba[off + 1] = k_rgba[off + 1]
                comp_rgba[off + 2] = k_rgba[off + 2]
                comp_rgba[off + 3] = 255_u8
              else
                ia = 255 - ka.to_i
                comp_rgba[off] = ((k_rgba[off].to_i * ka.to_i + comp_rgba[off].to_i * ia) // 255).to_u8
                comp_rgba[off + 1] = ((k_rgba[off + 1].to_i * ka.to_i + comp_rgba[off + 1].to_i * ia) // 255).to_u8
                comp_rgba[off + 2] = ((k_rgba[off + 2].to_i * ka.to_i + comp_rgba[off + 2].to_i * ia) // 255).to_u8
                comp_rgba[off + 3] = ::Math.max(comp_rgba[off + 3], ka)
              end
            end
          end
        end
        cr = if max_x >= min_x && max_y >= min_y
               TexCond::CropRect.new(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
             else
               TexCond::CropRect.new(0, 0, 64, 64)
             end
        key_crops << cr

        # Nearest-neighbor blit tight button crop into `128x128` cell `ki` of `d_keys.cbt` (`512x512`)!
        cx0 = (ki % 4) * cell_w
        cy0 = (ki // 4) * cell_h
        cell_h.times do |dy|
          sy = (cr.y + (dy * cr.height) // cell_h).clamp(0, src_h - 1)
          cell_w.times do |dx|
            sx = (cr.x + (dx * cr.width) // cell_w).clamp(0, src_w - 1)
            s_off = (sy * src_w + sx) * 4
            d_off = ((cy0 + dy) * sheet_w + (cx0 + dx)) * 4
            sheet_rgba[d_off, 4].copy_from(k_rgba[s_off, 4])
          end
        end
      end

      # Nearest-neighbor upscale `397x511` composite dialpad into `512x512` `d_bg.cbt` so `ABC`/`DEF` stay crisp!
      bg_512 = Bytes.new(512 * 512 * 4, 0_u8)
      512.times do |dy|
        sy = ((dy * src_h) // 512).clamp(0, src_h - 1)
        512.times do |dx|
          sx = ((dx * src_w) // 512).clamp(0, src_w - 1)
          bg_512[(dy * 512 + dx) * 4, 4].copy_from(comp_rgba[(sy * src_w + sx) * 4, 4])
        end
      end
      t_bg, _ = TexCond.quantize_psmt8_adaptive(bg_512, 512, 512, alpha_cutout: true)
      File.write(File.join(out_dir, "d_bg.cbt"), t_bg.to_cbt)
      t_keys, _ = TexCond.quantize_psmt8_adaptive(sheet_rgba, sheet_w, sheet_h, alpha_cutout: true)
      File.write(File.join(out_dir, "d_keys.cbt"), t_keys.to_cbt)
      res.texture_slots += 2
      res.vram_bytes += t_bg.vram_bytes + t_keys.vram_bytes

      # Preloaded short phone SFX (pickup, hangup, 4 DTMF tones)
      if pnode = scene.find_node("Payphone/Dialpad/PickUp")
        if sref = extract_ref(pnode.props["streams"]?)
          if sext = scene.ext_resources[sref[1]]?
            sb = bake_vag(res_to_abs(sext.path), File.join(out_dir, "pickup.vag"), 11_025)
            res.vag_slots += 1; res.spu_bytes += sb
          end
        end
      end
      if hnode = scene.find_node("Payphone/Dialpad/HangUp")
        if sref = extract_ref(hnode.props["streams"]?)
          if sext = scene.ext_resources[sref[1]]?
            sb = bake_vag(res_to_abs(sext.path), File.join(out_dir, "hangup.vag"), 11_025)
            res.vag_slots += 1; res.spu_bytes += sb
          end
        end
      end
      (1..4).each do |bi|
        if bnode = scene.find_node("Payphone/Dialpad/Numpad #{bi * 2} Button/Sound")
          if sref = extract_ref(bnode.props["stream"]?)
            if sext = scene.ext_resources[sref[1]]?
              sb = bake_vag(res_to_abs(sext.path), File.join(out_dir, "dtmf#{bi - 1}.vag"), 11_025, max_dur: 0.35)
              res.vag_slots += 1; res.spu_bytes += sb
            end
          end
        end
      end

      # On-demand 8 kHz telephone call `.vag` files (only 1 loaded into SPU2 at a time!)
      # Explicitly mapped to each dedicated audio file in `rooms/unknown_caller/calls/` so
      # `279-7825` -> `279-7825.ogg` and `843-6397` -> `843-6397.ogg` (fixing `.tscn` duplicate stream refs!).
      call_specs = [
        {"*67", "67.ogg", 1.0_f32},
        {"*69", "69.ogg", 1.0_f32},
        {"2733487", "273-3487.ogg", 1.0_f32},
        {"2797825", "279-7825.ogg", 1.0_f32},
        {"2874527", "287-4527.ogg", 1.0_f32},
        {"4839333", "483-9333.ogg", 1.0_f32},
        {"5237483", "523-7483.ogg", 1.0_f32},
        {"5558689", "555-8689.ogg", 2.4_f32},
        {"5558986", "555-8986.ogg", 2.4_f32},
        {"8432867", "843-2867.ogg", 1.0_f32},
        {"8436397", "843-6397.ogg", 1.0_f32},
        {"8436666", "843-6666.ogg", 1.0_f32},
        {"8438775", "843-8775.ogg", 1.0_f32},
        {"8664298", "866-4298.ogg", 1.0_f32},
        {"8687867", "868-7867.ogg", 1.0_f32},
        {"7667474", "766-7474.ogg", 1.0_f32},
        {"174663#", "174663pound.ogg", 1.0_f32},
        {"5707025", "570-7025.ogg", 1.0_f32},
        {"911", "911.ogg", 1.0_f32},
        {"3621", "3621.mp3", 1.0_f32},
      ]
      max_call_spu = 0
      call_specs.each_with_index do |(num, call_fn, cgain), ci|
        src_call = File.join(SOUPJAM_ROOT, "rooms/unknown_caller/calls", call_fn)
        raise "Missing unknown_caller call audio for #{num}: #{src_call}" unless File.exists?(src_call)
        vfn = sprintf("call%02d.vag", ci)
        sb = if (cgain - 1.0_f32).abs > 0.01_f32
               bake_vag_gain(src_call, File.join(out_dir, vfn), 8_000, gain: cgain)[0]
             else
               bake_vag(src_call, File.join(out_dir, vfn), 8_000)
             end
        max_call_spu = sb if sb > max_call_spu
        # Store approximate duration in extra_floats (sb / 4571.0 bytes/sec at 8kHz ADPCM)
        res.extra_floats << (sb.to_f32 / 4571.0_f32)
      end
      # Wrong Number 0, Wrong Number 1, Busy 0
      if wn = scene.find_node("Payphone/Dialpad/Calls/Wrong Number")
        ids = [] of String
        (wn.props["streams"]? || "").scan(/ExtResource\("([^"]+)"\)/) { |m| ids << m[1] }
        2.times do |wi|
          eid = ids[wi]? || ids.first?
          if eid && (sext = scene.ext_resources[eid]?)
            sb = bake_vag(res_to_abs(sext.path), File.join(out_dir, "wrong#{wi}.vag"), 8_000)
            max_call_spu = sb if sb > max_call_spu
            res.extra_floats << (sb.to_f32 / 4571.0_f32)
          end
        end
      end
      if bn = scene.find_node("Payphone/Dialpad/Calls/Busy")
        if sref = extract_ref(bn.props["streams"]?)
          if sext = scene.ext_resources[sref[1]]?
            sb = bake_vag(res_to_abs(sext.path), File.join(out_dir, "busy0.vag"), 8_000)
            max_call_spu = sb if sb > max_call_spu
            res.extra_floats << (sb.to_f32 / 4571.0_f32)
          end
        end
      end
      # Peak SPU2 footprint includes at most 1 active phone call slot
      res.vag_slots += 1
      res.spu_bytes += max_call_spu
      # Append exact normalized (nx, ny, nw, nh) rects for all 13 buttons after the 23 call durations!
      key_crops.each do |cr|
        res.extra_floats << (cr.x.to_f32 / src_w.to_f32)
        res.extra_floats << (cr.y.to_f32 / src_h.to_f32)
        res.extra_floats << (cr.width.to_f32 / src_w.to_f32)
        res.extra_floats << (cr.height.to_f32 / src_h.to_f32)
      end
    when "dungeon1"
      # Preserve full 7-frame horizontal strip aspect (`112x16` -> `256x32`, 7 frames of 16x16)!
      inf = TexCond.condition_to_cbt(
        File.join(SOUPJAM_ROOT, "rooms/dungeon1/eyes.png"),
        File.join(out_dir, "eyes.cbt"),
        explicit_width: 256, explicit_height: 32,
        alpha_cutout: true
      )
      res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
      scene.nodes.each do |n|
        if n.type == "AnimatedSprite3D"
          wt = scene.world_transform(n)
          psize = n.props["pixel_size"]?.try(&.strip.to_f32?) || 0.01_f32
          sx_m = ::Math.sqrt((wt[0] * wt[0] + wt[1] * wt[1] + wt[2] * wt[2]).to_f64).to_f32
          sy_m = ::Math.sqrt((wt[4] * wt[4] + wt[5] * wt[5] + wt[6] * wt[6]).to_f64).to_f32
          sx_m = 1.0_f32 if sx_m < 0.001_f32
          sy_m = 1.0_f32 if sy_m < 0.001_f32
          bmode = n.props["billboard"]?.try(&.strip.to_i?) || 0
          yaw = ::Math.atan2(-wt[2].to_f64, wt[0].to_f64).to_f32
          res.extra_floats << wt[12] << wt[13] << wt[14] << (16.0_f32 * psize * sx_m) << (16.0_f32 * psize * sy_m) << (bmode == 0 ? yaw : 999.0_f32)
        end
      end
      cup_files = [
        "metal cup set down 1.wav", "metal cup set down 2.wav", "metal cup set down 3.wav", "metal cup set down 4.wav",
        "metal cup set upside down 1.wav", "metal cup set upside down 4.wav", "metal cup set upside down 9.wav", "metal cup set upside down 14.wav",
      ]
      cup_files.each_with_index do |cfn, ci|
        sb, _ = bake_vag_gain(File.join(SOUPJAM_ROOT, "rooms/dungeon1/sounds", cfn), File.join(out_dir, "cup#{ci}.vag"), 11_025, gain: 1.25_f32)
        res.vag_slots += 1; res.spu_bytes += sb
      end
    when "flyaway"
      # Silence default footsteps in flyaway (Godot `Room.footsteps` is empty!)
      res.footsteps.clear
      # Pack 32 bird frames tightly cropped to the flock's union opaque bounds with feet anchored at bottom row into `512x256`!
      bird_ordered = [
        "idle/idle001.png", "idle/idle002.png", "idle/idle003.png", "idle/idle004.png", "idle/idle005.png",
        "walk/walk001.png", "walk/walk002.png", "walk/walk003.png", "walk/walk004.png", "walk/walk005.png",
        "eat_clean/eat_clean001.png", "eat_clean/eat_clean002.png",
        "fly-off/fly-off001.png", "fly-off/fly-off002.png", "fly-off/fly-off003.png", "fly-off/fly-off004.png",
        "fly-off/fly-off005.png", "fly-off/fly-off006.png", "fly-off/fly-off007.png", "fly-off/fly-off008.png",
        "fly-on/fly-on001.png", "fly-on/fly-on002.png", "fly-on/fly-on003.png", "fly-on/fly-on004.png",
        "fly-on/fly-on005.png", "fly-on/fly-on006.png", "fly-on/fly-on007.png", "fly-on/fly-on008.png",
        "hands-on/hands-on001.png", "hands-on/hands-on002.png", "hands-on/hands-on003.png", "hands-on/hands-on004.png",
      ].map { |rel| File.join(SOUPJAM_ROOT, "rooms/flyaway/anims", rel) }
      ground_indices = (0..11).to_a + (28..31).to_a
      binf, bw_px, bh_px = pack_padded_bottom_spritesheet_cbt(
        bird_ordered, File.join(out_dir, "bird.cbt"), 8, 4, 512, 512,
        alpha_cutout: true, crop_union_opaque: true, ground_frame_indices: ground_indices
      )
      res.texture_slots += 1; res.vram_bytes += binf.vram_bytes
      res.extra_floats << (bw_px.to_f32 * 0.005_f32) << (bh_px.to_f32 * 0.005_f32)

      # Hands: 0=idle, 1=can_grab, 2..3=grab, 4..6=drop (`4x2` `512x512` crisp first-person hands)
      hand_ordered = [
        "hands-on-arms/hands-on-arms003.png",
        "hands-on-arms/hands-on-arms004.png",
        "hands-on/hands-on005.png", "hands-on/hands-on006.png",
        "hands-off/hands-off0002.png", "hands-off/hands-off0003.png", "hands-off/hands-off0004.png",
      ].map { |rel| File.join(SOUPJAM_ROOT, "rooms/flyaway/anims", rel) }
      hinf = TexCond.pack_spritesheet_cbt(hand_ordered, File.join(out_dir, "hands.cbt"), 4, 2, 512, 512, alpha_cutout: true)
      res.texture_slots += 1; res.vram_bytes += hinf.vram_bytes
    when "pineapple"
      inf_a = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/pineapple/apple/apple2.png"), File.join(out_dir, "apple.cbt"), max_dim: 64, alpha_cutout: true, nearest_scale: true)
      res.texture_slots += 1; res.vram_bytes += inf_a.vram_bytes
      if hnode = scene.find_node("Hand")
        if hinf = bake_texture_ref(hnode.props["texture"]?, scene, File.join(out_dir, "hand.cbt"), max_dim: 256, alpha_cutout: true, nearest_scale: true)
          res.texture_slots += 1; res.vram_bytes += hinf.vram_bytes
        end
      end
      if hanode = scene.find_node("Hand/AppleImage")
        if hainf = bake_texture_ref(hanode.props["texture"]?, scene, File.join(out_dir, "hand_ap.cbt"), max_dim: 64, alpha_cutout: true, nearest_scale: true)
          res.texture_slots += 1; res.vram_bytes += hainf.vram_bytes
        end
      end
      scene.nodes.each do |n|
        if n.parent == "Apples"
          wt = scene.world_transform(n)
          res.extra_floats << wt[12] << wt[13] << wt[14]
        end
      end
    when "sad_cactus"
      # Tumbleweed texture + Curve3D -> curve.cseq + Hands + Reincarnate + Hurt/Death SFX
      if tw_node = scene.find_node("Tumble Weed")
        tw_wt = scene.world_transform(tw_node)
        if cref = extract_ref(tw_node.props["curve"]?)
          if csub = scene.sub_resources[cref[1]]?
            pts = Tscn.sample_curve3d(csub, 48)
            ts = Array(Float32).new(pts.size) { |i| (i.to_f32 / (pts.size - 1).to_f32) * 20.0_f32 }
            flts = [] of Float32
            pts.each { |(px, py, pz)| flts << (px + tw_wt[12]) << (py + tw_wt[13]) << (pz + tw_wt[14]) }
            tr = TimeBake::TrackSpec.new("weed:pos", TimeBake::TrackKind::Vec3Linear, times: ts, floats: flts)
            File.write(File.join(out_dir, "curve.cseq"), TimeBake.encode(TimeBake::TimelineSpec.new(20.0_f32, true, [tr])))
            res.extra_files << "curve.cseq"
          end
        end
      end
      # Bake `tumble.png` (34x32 1px brown pixel-art branches!) at 128x128 with `nearest_scale: true`
      # so zero thin branch pixels suffer Lanczos alpha erosion!
      Dir.glob("#{SOUPJAM_ROOT}/rooms/sad_cactus/*tumble*.png").first?.try do |tp|
        inf = TexCond.condition_to_cbt(tp, File.join(out_dir, "weed.cbt"), explicit_width: 128, explicit_height: 128, alpha_cutout: true, nearest_scale: true)
        res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
      end
      if hnode = scene.find_node("Hands")
        if inf = bake_texture_ref(hnode.props["texture"]?, scene, File.join(out_dir, "hands.cbt"), max_dim: 256, alpha_cutout: true, nearest_scale: true)
          res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
        end
      end
      r_p = File.join(SOUPJAM_ROOT, "rooms/sad_cactus/reincarnate.png")
      if File.exists?(r_p)
        inf = TexCond.condition_to_cbt(r_p, File.join(out_dir, "reinc.cbt"), explicit_width: 512, explicit_height: 128, alpha_cutout: true, nearest_scale: true)
        res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
      end
      (1..3).each do |hi|
        hp = File.join(SOUPJAM_ROOT, "rooms/sad_cactus/hurt#{hi}.ogg")
        if File.exists?(hp)
          sb = bake_vag(hp, File.join(out_dir, "hurt#{hi - 1}.vag"), 11_025)
          res.vag_slots += 1; res.spu_bytes += sb
        end
      end
      if dnode = scene.find_node("Area3D/Death")
        if sref = extract_ref(dnode.props["streams"]?)
          if sext = scene.ext_resources[sref[1]]?
            sb = bake_vag(res_to_abs(sext.path), File.join(out_dir, "death0.vag"), 11_025)
            res.vag_slots += 1; res.spu_bytes += sb
          end
        end
      end
    when "topple"
      # Bake dynamic HoveringPawn `.cbm` (clean 10-segment x 11-ring lathe sampled from `improved_pawn.obj`'s exact silhouette!)
      # + animated 3D center Chessboard `board.cbm` + fractal cloud ceiling `clouds.cbt` + 3 chimes
      raw_pawn = MeshImp.import_obj(File.read(File.join(SOUPJAM_ROOT, "rooms/topple/improved_pawn.obj")), "pawn_src", flip_v: true)
      pmin_y = raw_pawn.bounds.min_y
      pmax_y = raw_pawn.bounds.max_y
      pspan_y = ::Math.max(0.01_f32, pmax_y - pmin_y)
      rings = 11
      segs = 10
      ring_r = Array(Float32).new(rings, 0.04_f32)
      nv_p = raw_pawn.vertex_count
      nv_p.times do |vi|
        vx = raw_pawn.vertices[vi * 3]
        vy = raw_pawn.vertices[vi * 3 + 1]
        vz = raw_pawn.vertices[vi * 3 + 2]
        rr = ::Math.sqrt((vx * vx + vz * vz).to_f64).to_f32
        ri = (((vy - pmin_y) / pspan_y) * (rings - 1).to_f32).round.to_i.clamp(0, rings - 1)
        ring_r[ri] = rr if rr > ring_r[ri]
      end
      ring_r[0] = ::Math.max(ring_r[0], ring_r[1] * 0.95_f32)
      ring_r[rings - 1] = 0.0_f32 # closed apex

      pawn_scale = 1.3_f32
      pawn_mesh = Citrine::Importers::Mesh.new("pawn", 0)
      rings.times do |ri|
        yy = (ri.to_f32 / (rings - 1).to_f32) * pspan_y * pawn_scale
        rr = ring_r[ri] * pawn_scale
        segs.times do |si|
          ang = (si.to_f64 / segs.to_f64) * ::Math::PI * 2.0
          px = (::Math.cos(ang) * rr.to_f64).to_f32
          pz = (::Math.sin(ang) * rr.to_f64).to_f32
          pawn_mesh.vertices << px << yy << pz
          pawn_mesh.normals << 0.0_f32 << 1.0_f32 << 0.0_f32
          pawn_mesh.texcoords << (si.to_f32 / segs.to_f32) << (ri.to_f32 / (rings - 1).to_f32)
          pawn_mesh.colors << 255_u8 << 255_u8 << 255_u8 << 255_u8
          pawn_mesh.bounds.update(px, yy, pz)
        end
      end
      # Bottom cap center vertex (rebased at y = 0.0 so pawn rests flush on top of wood platform!)
      bot_c = pawn_mesh.vertex_count.to_u16
      pawn_mesh.vertices << 0.0_f32 << 0.0_f32 << 0.0_f32
      pawn_mesh.normals << 0.0_f32 << -1.0_f32 << 0.0_f32
      pawn_mesh.texcoords << 0.5_f32 << 0.0_f32
      pawn_mesh.colors << 255_u8 << 255_u8 << 255_u8 << 255_u8
      segs.times do |si|
        sn = (si + 1) % segs
        pawn_mesh.indices << bot_c << sn.to_u16 << si.to_u16
      end
      (rings - 1).times do |ri|
        b0 = ri * segs
        b1 = (ri + 1) * segs
        segs.times do |si|
          sn = (si + 1) % segs
          v00 = (b0 + si).to_u16
          v01 = (b0 + sn).to_u16
          v10 = (b1 + si).to_u16
          v11 = (b1 + sn).to_u16
          pawn_mesh.indices << v00 << v01 << v11
          pawn_mesh.indices << v00 << v11 << v10
        end
      end

      p_mdl = Citrine::Importers::Model.new("pawn")
      p_mdl.materials << Citrine::Importers::Material.new("pawn_mat", "", StaticArray[255_u8, 255_u8, 255_u8, 255_u8], 0_u8, 0_u8, unlit: true)
      p_mdl.meshes << pawn_mesh
      p_mdl.recalculate_bounds
      File.write(File.join(out_dir, "pawn.cbm"), p_mdl.to_cbm)

      # HoveringPawn wooden platform (`Piece`: BoxMesh(1.0, 0.17, 1.0) * 1.3 = 1.30m x 0.221m x 1.30m, `textures/peice.png`)!
      pc_inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/topple/textures/peice.png"), File.join(out_dir, "piece.cbt"), max_dim: 256)
      res.texture_slots += 1; res.vram_bytes += pc_inf.vram_bytes
      pc_mdl = Citrine::Importers::Model.new("piece")
      pc_mdl.materials << Citrine::Importers::Material.new("piece_mat", "piece.cbt", StaticArray[255_u8, 255_u8, 255_u8, 255_u8], 0_u8, 0_u8, unlit: true)
      pc_mdl.meshes << MeshImp.create_box(1.30_f32, 0.221_f32, 1.30_f32, 0, inward: false, subdiv: 1)
      pc_mdl.recalculate_bounds
      File.write(File.join(out_dir, "piece.cbm"), pc_mdl.to_cbm)

      # Center 3.75m x 0.075m x 3.75m Chessboard (`board.tscn` BoxMesh(1, 0.02, 1) * 15 * 0.25 = 3.75m!)
      bd_top_inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/topple/textures/board.png"), File.join(out_dir, "bd_top.cbt"), max_dim: 256)
      bd_bot_inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/topple/textures/board.jpg"), File.join(out_dir, "bd_bot.cbt"), max_dim: 256)
      res.texture_slots += 2; res.vram_bytes += bd_top_inf.vram_bytes + bd_bot_inf.vram_bytes

      bd_mdl = Citrine::Importers::Model.new("board")
      bd_mdl.materials << Citrine::Importers::Material.new("bd_top_mat", "bd_top.cbt", StaticArray[255_u8, 255_u8, 255_u8, 255_u8], 0_u8, 0_u8, unlit: true)
      bd_mdl.materials << Citrine::Importers::Material.new("bd_bot_mat", "bd_bot.cbt", StaticArray[255_u8, 255_u8, 255_u8, 255_u8], 0_u8, 0_u8, unlit: true)
      top_box = MeshImp.create_box(3.75_f32, 0.075_f32, 3.75_f32, 0, inward: false, subdiv: 2)
      bot_quad = MeshImp.create_subdivided_quad(3.75_f32, 3.75_f32, 2, 2, 1)
      # Rotate `bot_quad` to face `-Y` at `y = -0.042_f32` (underside painting of chessboard!)
      rot_down = StaticArray[
        1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32,
        0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32,
        0.0_f32, -1.0_f32, 0.0_f32, 0.0_f32,
        0.0_f32, -0.042_f32, 0.0_f32, 1.0_f32,
      ]
      bot_mesh = Citrine::Importers::Mesh.new("board_bot", 1)
      MeshImp.transform_and_append!(bot_mesh, bot_quad, rot_down)
      bd_mdl.meshes << top_box
      bd_mdl.meshes << bot_mesh
      bd_mdl.recalculate_bounds
      File.write(File.join(out_dir, "board.cbm"), bd_mdl.to_cbm)

      cl_inf = TexCond.bake_noise_cbt(File.join(out_dir, "clouds.cbt"), 128, 128, octaves: 4, base_cells: 6, alpha_from_luma: true)
      res.texture_slots += 1; res.vram_bytes += cl_inf.vram_bytes

      (1..3).each do |li|
        sb, _ = bake_vag_gain(File.join(SOUPJAM_ROOT, "rooms/topple/sounds/and then#{li}.mp3"), File.join(out_dir, "look#{li - 1}.vag"), 11_025, gain: 0.35_f32)
        res.vag_slots += 1; res.spu_bytes += sb
      end
    when "space_room"
      [
        {"LavaPlanetOrnament.png", "lava.cbt", 128},
        {"TerraPlanetOrnament.png", "terra.cbt", 128},
        {"GasGiantOrnament.png", "gas.cbt", 256},
        {"IcePlanetOrnament.png", "ice.cbt", 128},
        {"1440986601-Sheet.png", "sun.cbt", 512},
        {"FallingStar-Sheet.png", "star.cbt", 32},
      ].each do |(src_fn, dst_fn, mdim)|
        inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/space_room", src_fn), File.join(out_dir, dst_fn), max_dim: mdim, alpha_cutout: true, nearest_scale: true)
        res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
      end
    when "dungeon2"
      if snode = scene.find_node("Interact/SFX")
        ids = [] of String
        (snode.props["streams"]? || "").scan(/ExtResource\("([^"]+)"\)/) { |m| ids << m[1] }
        ids.first(8).each_with_index do |eid, ci|
          if sext = scene.ext_resources[eid]?
            sb, _ = bake_vag_gain(res_to_abs(sext.path), File.join(out_dir, "coin#{ci}.vag"), 11_025, gain: 1.25_f32)
            res.vag_slots += 1; res.spu_bytes += sb
          end
        end
      end
    when "a_sunday_drive"
      # Vertical-priority 640:448 (10:7) screen-cover center crop on `car.png` (320x211 -> 301x211) at crisp 512x512!
      inf = TexCond.condition_to_cbt(
        File.join(SOUPJAM_ROOT, "rooms/a_sunday_drive/car.png"),
        File.join(out_dir, "car.cbt"),
        crop: TexCond::CropRect.new(9, 0, 301, 211),
        explicit_width: 512, explicit_height: 512,
        alpha_cutout: true, nearest_scale: true
      )
      res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
      (1..2).each do |hi|
        sb, _ = bake_vag_gain(File.join(SOUPJAM_ROOT, "rooms/a_sunday_drive/horn#{hi}.ogg"), File.join(out_dir, "horn#{hi - 1}.vag"), 11_025, gain: 1.25_f32)
        res.vag_slots += 1; res.spu_bytes += sb
      end
    when "always_listening"
      # Preserve 49x15 horizontal rune banner aspect -> 64x16 POT texture with crisp nearest scaling!
      inf = TexCond.condition_to_cbt(
        File.join(SOUPJAM_ROOT, "rooms/always_listening/particle.png"),
        File.join(out_dir, "part.cbt"),
        explicit_width: 64, explicit_height: 16, nearest_scale: true
      )
      res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
    when "skull"
      # All 6 skull layers are full-canvas `200x350` -> bake above native at `256x512` (`nearest_scale: true`) so zero detail is lost!
      [
        {"final/bg1.png", "sk_bg.cbt", 256, 512, true},
        {"final/face1.png", "sk_face.cbt", 256, 512, true},
        {"final/happy-eyes.png", "sk_hap.cbt", 256, 512, true},
        {"final/target-eyes.png", "sk_trg.cbt", 256, 512, true},
        {"final/regular-eyes.png", "sk_reg.cbt", 256, 512, true},
        {"final/mouth1.png", "sk_mth.cbt", 256, 512, true},
        {"vape.png", "vape.cbt", 256, 256, false},
      ].each do |(srel, dfn, ew, eh, nsc)|
        ap = File.join(SOUPJAM_ROOT, "rooms/skull", srel)
        if File.exists?(ap)
          inf = TexCond.condition_to_cbt(ap, File.join(out_dir, dfn), explicit_width: ew, explicit_height: eh, alpha_cutout: true, nearest_scale: nsc)
          res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
        end
      end
      brain_frames = ["brain2.png", "brain3.png", "brain4.png", "brain5.png", "brain6.png", "brain7.png", "brain1.png"].map do |fn|
        File.join(SOUPJAM_ROOT, "rooms/skull/final", fn)
      end
      binf = TexCond.pack_spritesheet_cbt(brain_frames, File.join(out_dir, "brain.cbt"), 4, 2, 256, 256, alpha_cutout: true)
      res.texture_slots += 1; res.vram_bytes += binf.vram_bytes
      bake_skull_timelines!(scene, out_dir, res)
    when "crystal"
      # Slice exact animated strip frames for `window1.png` (11x 96x136), `window2.png` (9x 169x212),
      # `window3.png` (9x 408x176), and `shardsinstall.png` (108x14) PLUS exact `1.0 - rgb` inverted twins!
      vb_s = bake_strip_and_inverted_cbts(
        File.join(SOUPJAM_ROOT, "rooms/crystal/shardsinstall.png"),
        108, 14, [0], 1, 1, 128, 16,
        File.join(out_dir, "shards.cbt"), File.join(out_dir, "shards_i.cbt")
      )
      vb_w1 = bake_strip_and_inverted_cbts(
        File.join(SOUPJAM_ROOT, "rooms/crystal/window1.png"),
        96, 136, (0..10).map { |i| i * 96 }, 4, 3, 256, 256,
        File.join(out_dir, "win1.cbt"), File.join(out_dir, "win1_i.cbt")
      )
      vb_w2 = bake_strip_and_inverted_cbts(
        File.join(SOUPJAM_ROOT, "rooms/crystal/window2.png"),
        169, 212, [0, 338, 507, 676, 845, 1014, 1183, 1352, 1521], 3, 3, 512, 512,
        File.join(out_dir, "win2.cbt"), File.join(out_dir, "win2_i.cbt")
      )
      vb_w3 = bake_strip_and_inverted_cbts(
        File.join(SOUPJAM_ROOT, "rooms/crystal/window3.png"),
        408, 176, (0..8).map { |i| i * 408 }, 3, 3, 512, 256,
        File.join(out_dir, "win3.cbt"), File.join(out_dir, "win3_i.cbt")
      )
      res.texture_slots += 8
      res.vram_bytes += vb_s + vb_w1 + vb_w2 + vb_w3
      (1..4).each do |ki|
        sb, _ = bake_vag_gain(File.join(SOUPJAM_ROOT, "rooms/crystal/key#{ki}.ogg"), File.join(out_dir, "key#{ki - 1}.vag"), 11_025, gain: 1.2_f32)
        res.vag_slots += 1; res.spu_bytes += sb
      end
    when "architect"
      inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/architect/lighterhand.png"), File.join(out_dir, "hand.cbt"), max_dim: 256, alpha_cutout: true, nearest_scale: true)
      res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
      if anode = scene.find_node("Area3D")
        ids = [] of String
        (anode.props["sounds"]? || "").scan(/ExtResource\("([^"]+)"\)/) { |m| ids << m[1] }
        res.extra_floats << ids.size.to_f32
        # Preload all 8 voice lines (`+5 dB` = 1.78x) directly into SPU2 (~255 KB total) so playback never pauses music!
        ids.each_with_index do |eid, vi|
          if sext = scene.ext_resources[eid]?
            sb, dur = bake_vag_gain(res_to_abs(sext.path), File.join(out_dir, "vo#{vi}.vag"), 11_025, gain: 1.78_f32)
            res.vag_slots += 1
            res.spu_bytes += sb
            res.extra_floats << dur
          end
        end
      end
    when "bathroom"
      inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/bathroom/yummers.png"), File.join(out_dir, "hand.cbt"), max_dim: 256, alpha_cutout: true, nearest_scale: true)
      res.texture_slots += 1; res.vram_bytes += inf.vram_bytes
      if anode = scene.find_node("Area3D")
        ids = [] of String
        (anode.props["sounds"]? || "").scan(/ExtResource\("([^"]+)"\)/) { |m| ids << m[1] }
        res.extra_floats << ids.size.to_f32
        # Preload all 15 voice lines (`+3 dB` = 1.41x) directly into SPU2 (~310 KB total)!
        ids.each_with_index do |eid, vi|
          if sext = scene.ext_resources[eid]?
            sb, dur = bake_vag_gain(res_to_abs(sext.path), File.join(out_dir, "vo#{vi}.vag"), 11_025, gain: 1.41_f32)
            res.vag_slots += 1
            res.spu_bytes += sb
            res.extra_floats << dur
          end
        end
      end
    when "helicopter"
      # Vertical-priority 640:448 (10:7) screen-cover center crop on `cockpit.png` (2000x1125 -> 1607x1125) at full 512x512!
      c_inf = TexCond.condition_to_cbt(
        File.join(SOUPJAM_ROOT, "rooms/helicopter/cockpit.png"),
        File.join(out_dir, "cockpit.cbt"),
        crop: TexCond::CropRect.new(196, 0, 1607, 1125),
        explicit_width: 512, explicit_height: 512,
        alpha_cutout: true
      )
      cl_inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/helicopter/cloud.png"), File.join(out_dir, "cloud.cbt"), max_dim: 256)
      res.texture_slots += 2
      res.vram_bytes += c_inf.vram_bytes + cl_inf.vram_bytes
    when "marblewolf"
      b_inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/marblewolf/Ball 005 Hamster.jpg"), File.join(out_dir, "ball.cbt"), max_dim: 512)
      cap_inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/marblewolf/Small Capsule - Search Image - Copy.png"), File.join(out_dir, "capsule.cbt"), max_dim: 512)
      res.texture_slots += 2; res.vram_bytes += b_inf.vram_bytes + cap_inf.vram_bytes
      b_mdl = Citrine::Importers::Model.new("ball")
      b_mdl.materials << Citrine::Importers::Material.new("ball_mat", "ball.cbt", StaticArray[255_u8, 255_u8, 255_u8, 255_u8], 0_u8, 0_u8, unlit: true)
      b_mdl.meshes << MeshImp.create_uv_sphere(0.50_f32, 10, 14, 0)
      b_mdl.recalculate_bounds
      File.write(File.join(out_dir, "ball.cbm"), b_mdl.to_cbm)

      if pnode = scene.find_node("Path3D")
        if cref = extract_ref(pnode.props["curve"]?)
          if csub = scene.sub_resources[cref[1]]?
            pts = Tscn.sample_curve3d(csub, 32)
            ts = Array(Float32).new(pts.size) { |i| (i.to_f32 / (pts.size - 1).to_f32) * 4.0_f32 }
            flts = [] of Float32
            pts.each { |(px, py, pz)| flts << px << (py + 7.765_f32) << pz }
            tr = TimeBake::TrackSpec.new("skin:pos", TimeBake::TrackKind::Vec3Linear, times: ts, floats: flts)
            File.write(File.join(out_dir, "curve.cseq"), TimeBake.encode(TimeBake::TimelineSpec.new(4.0_f32, true, [tr])))
            res.extra_files << "curve.cseq"
          end
        end
      end
    when "wraths_room"
      # Split `Center.png` (2500x500 shop counter + Wrath at `(-2.499445, -1.481174, 0)`, `10.125m x 2.025m`, `yaw = +PI/2`)
      # into 3 flush non-overlapping tiles so Wrath AND `"wat u want"` (`x = 1080..1580, y = 0..500`) render inside
      # the 1:1 `500x500 -> 512x512` center tile (~8x sharper) with zero Z-fighting!
      wr_png = File.join(SOUPJAM_ROOT, "rooms/wraths_room/Center.png")
      wr_l = TexCond.condition_to_cbt(
        wr_png, File.join(out_dir, "wr_l.cbt"),
        crop: TexCond::CropRect.new(0, 0, 1080, 500),
        explicit_width: 256, explicit_height: 128, alpha_cutout: true
      )
      wr_c = TexCond.condition_to_cbt(
        wr_png, File.join(out_dir, "wr_c.cbt"),
        crop: TexCond::CropRect.new(1080, 0, 500, 500),
        explicit_width: 512, explicit_height: 512, alpha_cutout: true
      )
      wr_r = TexCond.condition_to_cbt(
        wr_png, File.join(out_dir, "wr_r.cbt"),
        crop: TexCond::CropRect.new(1580, 0, 920, 500),
        explicit_width: 256, explicit_height: 128, alpha_cutout: true
      )
      res.texture_slots += 3
      res.vram_bytes += wr_l.vram_bytes + wr_c.vram_bytes + wr_r.vram_bytes
      res.sprites << SpritePropMeta.new("wr_l.cbt", -2.499445_f32, -1.481174_f32, 2.8755_f32, 4.374_f32, 2.025_f32, 0, 1.5707964_f32, 0.0_f32, 0.0_f32, 255)
      res.sprites << SpritePropMeta.new("wr_c.cbt", -2.499445_f32, -1.481174_f32, -0.324_f32, 2.025_f32, 2.025_f32, 0, 1.5707964_f32, 0.0_f32, 0.0_f32, 255)
      res.sprites << SpritePropMeta.new("wr_r.cbt", -2.499445_f32, -1.481174_f32, -3.1995_f32, 3.726_f32, 2.025_f32, 0, 1.5707964_f32, 0.0_f32, 0.0_f32, 255)
    when "workplace-2025-gh"
      st_frames = (0..4).map { |i| File.join(SOUPJAM_ROOT, "rooms/workplace-2025-gh/static/frame_#{i}_delay-0.06s.png") }
      sinf = TexCond.pack_spritesheet_cbt(st_frames, File.join(out_dir, "static.cbt"), 4, 2, 512, 256)
      res.texture_slots += 1; res.vram_bytes += sinf.vram_bytes
    when "i_make_a_good_soup"
      # stfu_potato_pete.ogg has volume_db = +10.0 (~3.16x linear)!
      sb, dur = bake_vag_gain(File.join(SOUPJAM_ROOT, "rooms/i_make_a_good_soup/stfu_potato_pete.ogg"), File.join(out_dir, "pete.vag"), 11_025, gain: 2.8_f32)
      res.vag_slots += 1; res.spu_bytes += sb
      res.extra_floats << dur
    when "thebuns"
      minf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/thebuns/mookie.png"), File.join(out_dir, "mookie.cbt"), max_dim: 256, alpha_cutout: true, nearest_scale: true)
      res.texture_slots += 1; res.vram_bytes += minf.vram_bytes
      res.extra_floats << (minf.source_width.to_f32 * 0.01_f32) << (minf.source_height.to_f32 * 0.01_f32)
      if pnode = scene.find_node("Path3D")
        if cref = extract_ref(pnode.props["curve"]?)
          if csub = scene.sub_resources[cref[1]]?
            pts = Tscn.sample_curve3d(csub, 32)
            ts = Array(Float32).new(pts.size) { |i| (i.to_f32 / (pts.size - 1).to_f32) * 4.0_f32 }
            flts = [] of Float32
            pts.each { |(px, py, pz)| flts << px << py << pz }
            tr = TimeBake::TrackSpec.new("mookie:pos", TimeBake::TrackKind::Vec3Linear, times: ts, floats: flts)
            File.write(File.join(out_dir, "curve.cseq"), TimeBake.encode(TimeBake::TimelineSpec.new(4.0_f32, true, [tr])))
            res.extra_files << "curve.cseq"
          end
        end
      end
    when "the_press_conference"
      bake_press_conference!(scene, out_dir, res)
    when "credits"
      font_abs = File.join(SOUPJAM_ROOT, "rooms/credits/font.ttf")
      cred_node = scene.find_node("Credits")
      raw_credits = unquote(cred_node.try(&.props["text"]?)).gsub('\u200b', "")
      all_lines = raw_credits.split('\n').map(&.rstrip)
      # Split the verbatim 78-line original credits evenly across 4 vertically stacked 512x512 centered panels!
      lines_per_panel = 20
      4.times do |pi|
        slice = (pi * lines_per_panel < all_lines.size) ? all_lines[pi * lines_per_panel, ::Math.min(lines_per_panel, all_lines.size - pi * lines_per_panel)] : [] of String
        c_inf = bake_text_panel_cbt(slice, font_abs, File.join(out_dir, "cred#{pi}.cbt"), 512, 512, point_size: 20, line_step: 25, top_pad: 8)
        res.texture_slots += 1
        res.vram_bytes += c_inf.vram_bytes
      end
    end
  end

  def self.emit_rooms_meta_cr!(results : Array(RoomBuildResult), out_path : String) : Nil
    Dir.mkdir_p(File.dirname(out_path))
    File.open(out_path, "w") do |f|
      f.puts "# AUTO-GENERATED BY tools/build_assets.cr — DO NOT EDIT MANUALLY"
      f.puts "# Deterministic room metadata & IPC layout for Solo Oasis : Unlimited Places (PS2)"
      f.puts ""
      f.puts "module SoloOasisMeta"
      f.puts "  ROOM_COUNT = #{results.size}"
      f.puts ""
      f.puts "  # Host <-> COV1 Overlay Persistent 64-Word IPC Mailbox Indices"
      f.puts "  IPC_HAS_BEEF       = 0"
      f.puts "  IPC_HAS_CHICKEN    = 1"
      f.puts "  IPC_HAS_VEGGIE     = 2"
      f.puts "  IPC_CUR_ROOM       = 3"
      f.puts "  IPC_NEXT_ROOM      = 4 # -1 = stay, 0..31 = transition to room"
      f.puts "  IPC_HAND_ALPHA     = 5 # 0..255 center interact HandIcon alpha"
      f.puts "  IPC_SENS_MILLI     = 6 # look sensitivity in milli-rad/sec (default 2650)"
      f.puts "  IPC_VOL_PCT        = 7 # master volume 0..100 (default 85)"
      f.puts "  IPC_HIDE_TITLECARD = 8 # 1 while dialpad/death UI wants HUD suppressed"
      f.puts "  IPC_PLAYER_X_MM    = 9"
      f.puts "  IPC_PLAYER_Y_MM    = 10"
      f.puts "  IPC_PLAYER_Z_MM    = 11"
      f.puts "  IPC_ROOM_FRAMES    = 12"
      f.puts "  IPC_AUTO_TOUR      = 13 # 1 when automated test harness drives tour"
      f.puts ""
      f.puts "  def self.room_title(id : Int32) : String"
      f.puts "    case id"
      results.each do |r|
        f.puts "    when #{r.index} then #{r.title.gsub("\n", " ").inspect}"
      end
      f.puts "    else \"Solo Oasis\""
      f.puts "    end"
      f.puts "  end"
      f.puts ""
      f.puts "  def self.room_authors(id : Int32) : String"
      f.puts "    case id"
      results.each do |r|
        f.puts "    when #{r.index} then #{r.authors.inspect}"
      end
      f.puts "    else \"sol.vin\""
      f.puts "    end"
      f.puts "  end"
      f.puts ""
      f.puts "  def self.room_track(id : Int32) : Int32"
      f.puts "    case id"
      results.each do |r|
        f.puts "    when #{r.index} then #{r.track}"
      end
      f.puts "    else 0"
      f.puts "    end"
      f.puts "  end"
      f.puts ""
      f.puts "  def self.room_ovl_path(id : Int32) : String"
      f.puts "    case id"
      results.each do |r|
        f.puts "    when #{r.index} then #{sprintf("ovl/r%02d.ovl", r.index).inspect}"
      end
      f.puts "    else \"ovl/r00.ovl\""
      f.puts "    end"
      f.puts "  end"
      f.puts ""
      f.puts "  def self.room_tc_path(id : Int32) : String"
      f.puts "    case id"
      results.each do |r|
        tc_p = r.has_titlecard ? "assets/rooms/#{r.dir_name}/tc.cbt" : ""
        f.puts "    when #{r.index} then #{tc_p.inspect}"
      end
      f.puts "    else \"\""
      f.puts "    end"
      f.puts "  end"
      f.puts "end"
    end
  end

  def self.run!(global_only : Bool = false) : Nil
    t0 = Time.instant
    g_slots, g_vram, g_vags, g_spu = build_global_assets!

    only_arg = ARGV.find(&.starts_with?("--only="))
    only_slugs = only_arg ? only_arg.sub("--only=", "").split(",").map(&.strip).reject(&.empty?).to_set : nil
    report_path = File.join(OUT_ROOT, "build/asset_report.json")

    results = if global_only && File.exists?(report_path)
                Array(RoomBuildResult).from_json(File.read(report_path))
              elsif only_slugs && File.exists?(report_path)
                puts "\n=== [2/3] Selectively Re-Conditioning Rooms: #{only_slugs.to_a.join(", ")} ==="
                prev = Array(RoomBuildResult).from_json(File.read(report_path))
                arr = [] of RoomBuildResult
                ROOM_SLUGS.each_with_index do |slug, idx|
                  if only_slugs.includes?(slug)
                    arr << build_room!(idx, slug)
                  elsif existing_r = prev.find { |pr| pr.index == idx && pr.slug == slug }
                    arr << existing_r
                  else
                    arr << build_room!(idx, slug)
                  end
                end
                arr
              else
                puts "\n=== [2/3] Conditioning All 32 Rooms (Geometry, Collisions, Audio, DSP, Timelines) ==="
                arr = [] of RoomBuildResult
                ROOM_SLUGS.each_with_index do |slug, idx|
                  arr << build_room!(idx, slug)
                end
                arr
              end

    puts "\n=== [3/3] Verifying PS2 Hardware Budgets & Writing Manifests ==="
    max_comb_slots = 0
    max_comb_vram = 0
    max_comb_spu = 0
    results.each do |r|
      c_slots = g_slots + r.texture_slots
      c_vram = g_vram + r.vram_bytes
      c_spu = g_spu + r.spu_bytes
      max_comb_slots = c_slots if c_slots > max_comb_slots
      max_comb_vram = c_vram if c_vram > max_comb_vram
      max_comb_spu = c_spu if c_spu > max_comb_spu

      if c_slots > 62
        raise "GS Texture Slot Budget Exceeded in #{r.dir_name}: #{c_slots} > 62!"
      end
      if c_vram > 1_750_000
        raise "GS VRAM Budget Exceeded in #{r.dir_name}: #{c_vram} bytes > 1.75 MB!"
      end
      if c_spu > 1_650_000
        raise "SPU2 RAM Budget Exceeded in #{r.dir_name}: #{c_spu} bytes > 1.65 MB!"
      end
    end

    if !global_only
      emit_rooms_meta_cr!(results, File.join(OUT_ROOT, "src/generated/rooms_meta.cr"))
      File.write(File.join(OUT_ROOT, "build/asset_report.json"), results.to_pretty_json)
    end

    elapsed = (Time.instant - t0).total_seconds.round(1)
    puts "  Peak Combined GS Slots : #{max_comb_slots} / 64"
    puts "  Peak Combined GS VRAM  : #{max_comb_vram // 1024} KB / 1856 KB"
    puts "  Peak Combined SPU2 RAM : #{max_comb_spu // 1904 >= 0 ? max_comb_spu // 1024 : 0} KB / 1904 KB"
    puts "=== ASSETS VERIFIED CLEANLY IN #{elapsed}s ==="
  end
end

SoloOasisAssetTools.run!(ARGV.includes?("--global-only"))
