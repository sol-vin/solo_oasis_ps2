require "./asset_helpers"

module SoloOasisAssetTools
  struct SpritePropMeta
    include JSON::Serializable
    property tex_file : String
    property x : Float32
    property y : Float32
    property z : Float32
    property world_w : Float32
    property world_h : Float32
    property mode : Int32 # 0=FixedWall, 1=FullView, 2=YLocked
    property yaw : Float32
    property bob_amp : Float32
    property bob_period : Float32
    property alpha : UInt8

    def initialize(
      @tex_file, @x, @y, @z, @world_w, @world_h,
      @mode = 2, @yaw = 0.0_f32, @bob_amp = 0.0_f32, @bob_period = 0.0_f32, @alpha = 255_u8,
    )
    end
  end

  struct ZoneOverlayMeta
    include JSON::Serializable
    property user_id : Int32
    property bg_tex : String
    property bg2_tex : String
    property text : String
    property sfx_file : String
    property rev_sfx_file : String
    property fade_time : Float32
    property x1 : Int32
    property y1 : Int32
    property w1 : Int32
    property h1 : Int32
    property x2 : Int32
    property y2 : Int32
    property w2 : Int32
    property h2 : Int32
    property tx : Int32
    property ty : Int32
    property tw : Int32
    property th : Int32
    property font_size : Int32
    property text_align : Int32
    property text_black : Bool

    def initialize(
      @user_id, @bg_tex = "", @bg2_tex = "", @text = "",
      @sfx_file = "", @rev_sfx_file = "", @fade_time = 0.5_f32,
      @x1 = 180, @y1 = 110, @w1 = 280, @h1 = 220,
      @x2 = 180, @y2 = 110, @w2 = 280, @h2 = 220,
      @tx = 120, @ty = 180, @tw = 400, @th = 100,
      @font_size = 16, @text_align = 1, @text_black = false,
    )
    end
  end

  struct ClickPropMeta
    include JSON::Serializable
    property user_id : Int32
    property tex_file : String
    property x : Float32
    property y : Float32
    property z : Float32
    property world_w : Float32
    property world_h : Float32
    property value : Int32

    def initialize(@user_id, @tex_file, @x, @y, @z, @world_w, @world_h, @value = 0)
    end
  end

  class RoomBuildResult
    include JSON::Serializable
    property index : Int32
    property slug : String
    property dir_name : String
    property pak_name : String
    property title : String
    property authors : String
    property track : Int32
    property next_room_index : Int32
    property room_w : Float32
    property room_h : Float32
    property room_d : Float32
    property spawn_x : Float32
    property spawn_y : Float32
    property spawn_z : Float32
    property spawn_yaw : Float32
    property has_titlecard : Bool
    property has_font : Bool
    property font_nearest : Bool
    property music_cas : String
    property music_loop : Bool
    property music_duration : Float32
    property footsteps : Array(String)
    property sprites : Array(SpritePropMeta)
    property zones : Array(ZoneOverlayMeta)
    property clicks : Array(ClickPropMeta)
    property extra_floats : Array(Float32)
    property extra_files : Array(String)
    property texture_slots : Int32
    property vram_bytes : Int32
    property vag_slots : Int32
    property spu_bytes : Int32
    property static_verts : Int32
    property static_tris : Int32
    property mesh_batches : Int32
    property cbm_bytes : Int32
    property ccol_bytes : Int32
    property collider_count : Int32
    property bvh_tris : Int32
    property cas_bytes : Int32

    def initialize(
      @index : Int32,
      @slug : String,
      @dir_name : String,
      @pak_name : String,
      @title : String,
      @authors : String,
      @track : Int32,
      @next_room_index : Int32,
      @room_w : Float32,
      @room_h : Float32,
      @room_d : Float32,
      @spawn_x : Float32,
      @spawn_y : Float32,
      @spawn_z : Float32,
      @spawn_yaw : Float32,
    )
      @has_titlecard = false
      @has_font = false
      @font_nearest = false
      @music_cas = ""
      @music_loop = true
      @music_duration = 0.0_f32
      @footsteps = [] of String
      @sprites = [] of SpritePropMeta
      @zones = [] of ZoneOverlayMeta
      @clicks = [] of ClickPropMeta
      @extra_floats = [] of Float32
      @extra_files = [] of String
      @texture_slots = 0
      @vram_bytes = 0
      @vag_slots = 0
      @spu_bytes = 0
      @static_verts = 0
      @static_tris = 0
      @mesh_batches = 0
      @cbm_bytes = 0
      @ccol_bytes = 0
      @collider_count = 0
      @bvh_tris = 0
      @cas_bytes = 0
    end
  end

  struct ResolvedMaterial
    property mat_idx : Int32
    property tex_rel : String
    property uv_scale : Tuple(Float32, Float32, Float32)
    property uv_offset : Tuple(Float32, Float32, Float32)
    property triplanar : Bool
    property world_triplanar : Bool
    property billboard_mode : Int32

    def initialize(
      @mat_idx,
      @tex_rel = "",
      @uv_scale = {1.0_f32, 1.0_f32, 1.0_f32},
      @uv_offset = {0.0_f32, 0.0_f32, 0.0_f32},
      @triplanar = false,
      @world_triplanar = false,
      @billboard_mode = 0,
    )
    end
  end

  # Applies `ResolvedMaterial` UV transform or local/world triplanar projection to `mesh`.
  # Note: In Godot 4 `StandardMaterial3D`, `uv1_world_triplanar` ONLY changes coordinate space when `uv1_triplanar == true`!
  def self.apply_material_uvs!(
    mesh : Citrine::Importers::Mesh,
    rmat : ResolvedMaterial,
    world_m : StaticArray(Float32, 16),
  ) : Nil
    if rmat.triplanar
      MeshImp.subdivide_large_triangles!(mesh, max_edge: 10.0_f32, max_passes: 2) if mesh.triangle_count < 32
      MeshImp.apply_triplanar_uvs!(mesh, world_m, rmat.world_triplanar, rmat.uv_scale, rmat.uv_offset)
    elsif rmat.uv_scale[0] != 1.0_f32 || rmat.uv_scale[1] != 1.0_f32 ||
          rmat.uv_offset[0] != 0.0_f32 || rmat.uv_offset[1] != 0.0_f32
      MeshImp.apply_uv_transform!(mesh, rmat.uv_scale[0], rmat.uv_scale[1], rmat.uv_offset[0], rmat.uv_offset[1])
    end
  end

  # Extracts albedo texture ref, color, alpha-cutout, UV scale/offset, triplanar flags, and billboard mode
  # from a Godot `StandardMaterial3D` reference.
  def self.resolve_material_props(
    mat_ref : String?,
    scene : Tscn::SceneDocument,
    assembler : ModelAssembler,
    cache_tag : String,
  ) : ResolvedMaterial
    tex_rel = ""
    col = StaticArray[255_u8, 255_u8, 255_u8, 255_u8]
    uv_sc = {1.0_f32, 1.0_f32, 1.0_f32}
    uv_off = {0.0_f32, 0.0_f32, 0.0_f32}
    tri = false
    wtri = false
    bmode = 0
    alpha_cut = false

    if ref = extract_ref(mat_ref)
      kind, id = ref
      if kind == "SubResource"
        if sub = scene.sub_resources[id]?
          if ac_str = sub.props["albedo_color"]?
            col = Tscn.parse_color(ac_str, col)
          end
          if tr_str = sub.props["transparency"]?
            tr = tr_str.strip.to_i? || 0
            alpha_cut = (tr != 0)
          end
          if uvs_str = sub.props["uv1_scale"]?
            uv_sc = Tscn.parse_vec3(uvs_str, uv_sc)
          end
          if uvo_str = sub.props["uv1_offset"]?
            uv_off = Tscn.parse_vec3(uvo_str, uv_off)
          end
          tri = (sub.props["uv1_triplanar"]?.try(&.strip) == "true")
          wtri = (sub.props["uv1_world_triplanar"]?.try(&.strip) == "true")
          bmode = sub.props["billboard_mode"]?.try(&.strip.to_i?) || 0
          if at_str = sub.props["albedo_texture"]?
            tex_rel = assembler.ensure_cbt_from_ref(at_str, scene, cache_tag, alpha_cutout: alpha_cut)
          end
        end
      elsif kind == "ExtResource"
        if ext = scene.ext_resources[id]?
          abs_p = res_to_abs(ext.path)
          if ext.path.ends_with?(".tres") || ext.path.ends_with?(".material")
            if File.exists?(abs_p)
              head = File.open(abs_p, "rb") { |f| b = Bytes.new(4); n = f.read(b); String.new(b[0, n]) }
              if head == "RSCC" || head == "RSRC"
                # Compressed binary Godot 4 StandardMaterial3D (e.g. starting_room/meshes/materials/*.material):
                # resolve exact matching sibling `../textures/*.png`, tint, and `uv1_scale`!
                bname = File.basename(abs_p, ".material").downcase
                mapped = case bname
                         when "fabric"
                           {"Fabric_Plain_01_Red_5.png", StaticArray[242_u8, 240_u8, 240_u8, 255_u8], {1.0_f32, 1.0_f32, 1.0_f32}}
                         when "red_metal1"
                           {"Metal_04_Yellow_01.png", StaticArray[250_u8, 96_u8, 42_u8, 255_u8], {4.42_f32, 4.42_f32, 4.42_f32}}
                         when "fabric-blue"
                           {"Metal_01_White_1.png", StaticArray[95_u8, 224_u8, 236_u8, 255_u8], {2.0_f32, 2.0_f32, 2.0_f32}}
                         when "yellow_fabric"
                           {"Fabric_Plain_01_Yellow_2.png", StaticArray[248_u8, 238_u8, 210_u8, 255_u8], {4.0_f32, 4.0_f32, 4.0_f32}}
                         when "wood"
                           {"Wood_Pattern_02_Brown_1.png", StaticArray[215_u8, 198_u8, 182_u8, 255_u8], {3.0_f32, 3.0_f32, 3.0_f32}}
                         when "lightwood"
                           {"Wood_Pattern_02_Brown_1.png", StaticArray[250_u8, 232_u8, 204_u8, 255_u8], {3.0_f32, 3.0_f32, 3.0_f32}}
                         when "foliage"
                           {"Foliage_Leaves_01_Green_1.png", StaticArray[235_u8, 245_u8, 235_u8, 255_u8], {4.0_f32, 4.0_f32, 4.0_f32}}
                         when "dirt"
                           {"Dirt_Silt_01_Yellow_2.png", StaticArray[185_u8, 150_u8, 110_u8, 255_u8], {3.0_f32, 3.0_f32, 3.0_f32}}
                         when "grey_metal1"
                           {"Metal_01_Grey_2.png", StaticArray[165_u8, 170_u8, 176_u8, 255_u8], {4.42_f32, 4.42_f32, 4.42_f32}}
                         when "light_grey_metal1"
                           {"Metal_01_White_1.png", StaticArray[238_u8, 240_u8, 244_u8, 255_u8], {4.42_f32, 4.42_f32, 4.42_f32}}
                         else
                           {"", StaticArray[195_u8, 190_u8, 182_u8, 255_u8], {1.0_f32, 1.0_f32, 1.0_f32}}
                         end
                col = mapped[1]
                uv_sc = mapped[2]
                if !mapped[0].empty?
                  ["../textures", "../../textures"].each do |rel_td|
                    cand_png = File.join(File.expand_path(rel_td, File.dirname(abs_p)), mapped[0])
                    if File.exists?(cand_png)
                      tex_rel = assembler.ensure_cbt_from_file(cand_png, dim_override: 128)
                      break
                    end
                  end
                end
              else
                mdoc = Tscn.parse_file(abs_p)
                if ac_str = mdoc.resource_props["albedo_color"]?
                  col = Tscn.parse_color(ac_str, col)
                end
                if tr_str = mdoc.resource_props["transparency"]?
                  alpha_cut = ((tr_str.strip.to_i? || 0) != 0)
                end
                if uvs_str = mdoc.resource_props["uv1_scale"]?
                  uv_sc = Tscn.parse_vec3(uvs_str, uv_sc)
                end
                if uvo_str = mdoc.resource_props["uv1_offset"]?
                  uv_off = Tscn.parse_vec3(uvo_str, uv_off)
                end
                tri = (mdoc.resource_props["uv1_triplanar"]?.try(&.strip) == "true")
                wtri = (mdoc.resource_props["uv1_world_triplanar"]?.try(&.strip) == "true")
                bmode = mdoc.resource_props["billboard_mode"]?.try(&.strip.to_i?) || 0
                if at_str = mdoc.resource_props["albedo_texture"]?
                  tex_rel = assembler.ensure_cbt_from_ref(at_str, mdoc, abs_p, alpha_cutout: alpha_cut)
                end
              end
            end
          end
        end
      end
    end

    mat_idx = assembler.ensure_material(tex_rel, col, cull_mode: 0_u8, blend_mode: 0_u8)
    ResolvedMaterial.new(mat_idx, tex_rel, uv_sc, uv_off, tri, wtri, bmode)
  end

  # Appends a single Godot `MeshInstance3D` node into `ModelAssembler`.
  def self.append_mesh_node!(
    node : Tscn::SceneNode,
    scene : Tscn::SceneDocument,
    parent_mat : StaticArray(Float32, 16),
    assembler : ModelAssembler,
    cache_tag : String,
  ) : Nil
    return if node.props["visible"]?.try(&.strip) == "false"
    mesh_expr = node.props["mesh"]?
    return unless mesh_expr
    mref = extract_ref(mesh_expr)
    return unless mref

    world_m = Tscn.mul_mat4(parent_mat, scene.world_transform(node))
    override_mat_ref = node.props["material_override"]? || node.props["surface_material_override/0"]?

    kind, id = mref
    if kind == "SubResource"
      sub = scene.sub_resources[id]?
      return unless sub
      case sub.type
      when "ArrayMesh"
        ct_low = cache_tag.downcase.gsub('\\', '/')
        is_r00 = ct_low.includes?("starting_room/")
        is_carpet = ct_low.includes?("carpet_1") || ct_low.includes?("carpet_2")
        # Use built-in Godot ArrayMesh LODs on starting_room's dense kitchen/sofa/cactus props while keeping chairs/tables 100% full!
        use_lod = ct_low.ends_with?("starting_room/meshes/sink.tscn") ||
                  ct_low.ends_with?("starting_room/meshes/sofa.tscn") ||
                  ct_low.ends_with?("starting_room/meshes/oven.tscn") ||
                  ct_low.ends_with?("starting_room/meshes/cupboard_f.tscn") ||
                  ct_low.ends_with?("starting_room/meshes/cactus.tscn")
        Tscn.decode_array_mesh(sub, node.name, prefer_lod: use_lod).each_with_index do |surf, s_i|
          s_ovr = node.props["surface_material_override/#{s_i}"]? || override_mat_ref || surf.material_ref
          rmat = resolve_material_props(s_ovr, scene, assembler, cache_tag)
          smesh = surf.mesh
          if is_r00 && !is_carpet && !ct_low.ends_with?("chair.tscn") && !ct_low.ends_with?("table.tscn") && !ct_low.ends_with?("coffee_table.tscn")
            sb = smesh.bounds
            max_ext = ::Math.max(sb.max_x - sb.min_x, ::Math.max(sb.max_y - sb.min_y, sb.max_z - sb.min_z))
            if (max_ext < 0.011_f32 && smesh.triangle_count >= 36) ||
               (ct_low.ends_with?("drawer.tscn") && node.name.includes?("_00"))
              # Replace tiny 3mm-6mm 92..172-triangle round knobs, cabinet handles, & beveled drawer fronts with crisp 12-tri boxes!
              smesh = MeshImp.replace_with_bounds_box(smesh)
            elsif ct_low.ends_with?("oven.tscn") && smesh.triangle_count >= 140
              MeshImp.simplify_vertex_grid!(smesh, 9)
            elsif ct_low.ends_with?("sofa.tscn") && smesh.triangle_count >= 200
              MeshImp.simplify_vertex_grid!(smesh, 13)
            elsif smesh.triangle_count >= 170
              MeshImp.simplify_vertex_grid!(smesh, 14)
            end
          end
          surf_world = world_m
          if is_carpet
            # Lift rug base (`s_i == 0`) +3.5 cm above floor (`y = -7.4575`) and inner inlay (`s_i >= 1`) +5.2 cm
            # so carpets draw cleanly with priority over the floor and inlays never Z-fight the rug base!
            surf_world = world_m.dup
            surf_world[13] = surf_world[13] + (s_i == 0 ? 0.035_f32 : 0.052_f32)
          end
          apply_material_uvs!(smesh, rmat, surf_world)
          assembler.add_mesh(smesh, rmat.mat_idx, surf_world)
        end
      when "QuadMesh"
        sz = Tscn.parse_vec2(sub.props["size"]?, {1.0_f32, 1.0_f32})
        m_ref = override_mat_ref || sub.props["material"]?
        rmat = resolve_material_props(m_ref, scene, assembler, cache_tag)
        # Skip camera-billboarded QuadMeshes (e.g. ghost_room Moon); emitted as live 3D SpriteProps!
        return if rmat.billboard_mode == 1 || rmat.billboard_mode == 2
        sub_x = ::Math.max(1, (sz[0].abs / 5.0_f32).ceil.to_i).clamp(1, 10)
        sub_y = ::Math.max(1, (sz[1].abs / 5.0_f32).ceil.to_i).clamp(1, 10)
        qm = MeshImp.create_subdivided_quad(sz[0], sz[1], sub_x, sub_y, rmat.mat_idx)
        apply_material_uvs!(qm, rmat, world_m)
        assembler.add_mesh(qm, rmat.mat_idx, world_m)
      when "PlaneMesh"
        sz = Tscn.parse_vec2(sub.props["size"]?, {2.0_f32, 2.0_f32})
        m_ref = override_mat_ref || sub.props["material"]?
        rmat = resolve_material_props(m_ref, scene, assembler, cache_tag)
        fogged_plane = (cache_tag == "flatgrass" || cache_tag == "ghost_room" || cache_tag == "always_listening")
        sub_x = fogged_plane ? ::Math.max(2, (sz[0].abs / 12.0_f32).ceil.to_i).clamp(2, 12) : 1
        sub_z = fogged_plane ? ::Math.max(2, (sz[1].abs / 12.0_f32).ceil.to_i).clamp(2, 12) : 1
        qm = MeshImp.create_subdivided_quad(sz[0], sz[1], sub_x, sub_z, rmat.mat_idx)
        rot_x = StaticArray[
          1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32,
          0.0_f32, 0.0_f32, -1.0_f32, 0.0_f32,
          0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32,
          0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32,
        ]
        plane_world = Tscn.mul_mat4(world_m, rot_x)
        apply_material_uvs!(qm, rmat, plane_world)
        assembler.add_mesh(qm, rmat.mat_idx, plane_world)
      when "BoxMesh"
        sz = Tscn.parse_vec3(sub.props["size"]?, {1.0_f32, 1.0_f32, 1.0_f32})
        m_ref = override_mat_ref || sub.props["material"]?
        rmat = resolve_material_props(m_ref, scene, assembler, cache_tag)
        bm = MeshImp.create_box(sz[0], sz[1], sz[2], rmat.mat_idx, inward: false, subdiv: 1)
        apply_material_uvs!(bm, rmat, world_m)
        assembler.add_mesh(bm, rmat.mat_idx, world_m)
      when "SphereMesh"
        rad = sub.props["radius"]?.try(&.strip.to_f32?) || 0.5_f32
        m_ref = override_mat_ref || sub.props["material"]?
        rmat = resolve_material_props(m_ref, scene, assembler, cache_tag)
        sm = MeshImp.create_uv_sphere(rad, 8, 12, rmat.mat_idx, inward: false)
        apply_material_uvs!(sm, rmat, world_m)
        assembler.add_mesh(sm, rmat.mat_idx, world_m)
      end
    elsif kind == "ExtResource"
      if ext = scene.ext_resources[id]?
        abs_p = res_to_abs(ext.path)
        if ext.path.ends_with?(".obj") && File.exists?(abs_p)
          # Godot's OBJ importer converts Wavefront bottom-left `vt.y` to `1.0 - vt.y`!
          obj_mesh = MeshImp.import_obj(File.read(abs_p), File.basename(abs_p, ".obj"), flip_v: true)
          rmat = resolve_material_props(override_mat_ref, scene, assembler, cache_tag)
          apply_material_uvs!(obj_mesh, rmat, world_m)
          assembler.add_mesh(obj_mesh, rmat.mat_idx, world_m)
        end
      end
    end
  end

  # Appends an instanced `.tscn`, `.fbx`, or `.glb` sub-scene into `ModelAssembler`.
  def self.append_instanced_scene!(
    abs_path : String,
    instance_world : StaticArray(Float32, 16),
    assembler : ModelAssembler,
  ) : Nil
    norm_p = abs_path.downcase.gsub('\\', '/')
    if norm_p.ends_with?("starting_room/meshes/sofa.tscn")
      new_sofa_glb = File.join(OUT_ROOT, "source_assets/r00_starting_room/new_sofa.glb")
      if File.exists?(new_sofa_glb)
        append_starting_room_new_sofa!(new_sofa_glb, abs_path, instance_world, assembler)
        return
      end
    end

    return unless File.exists?(abs_path)
    if norm_p.ends_with?(".glb") || norm_p.ends_with?(".gltf") || norm_p.ends_with?(".dae") || norm_p.ends_with?(".stl")
      mdl = ModelImp.load_source_model(abs_path)
      mat_remap = Hash(Int32, Int32).new
      mdl.materials.each_with_index do |gm, gi|
        tex_rel = ""
        if emb = gm.embedded_image_bytes
          tex_rel = assembler.ensure_cbt_from_embedded_bytes(
            emb,
            "#{File.basename(abs_path)}_mat#{gi}",
            alpha_cutout: gm.alpha_mask || gm.blend_mode != 0_u8,
            nearest_scale: gm.nearest_filter
          )
        elsif !gm.texture_path.empty?
          if resolved_tex = ModelImp.resolve_material_texture(gm.texture_path, abs_path)
            tex_rel = assembler.ensure_cbt_from_file(resolved_tex, alpha_cutout: gm.alpha_mask || gm.blend_mode != 0_u8)
          end
        end
        mat_remap[gi] = assembler.ensure_material(
          tex_rel,
          gm.diffuse_color,
          cull_mode: 0_u8,
          blend_mode: gm.blend_mode,
          nearest_filter: gm.nearest_filter,
          clamp_u: gm.clamp_u,
          clamp_v: gm.clamp_v,
          alpha_mask: gm.alpha_mask,
          alpha_cutoff: gm.alpha_cutoff,
          unlit: gm.unlit
        )
      end
      default_mat = assembler.ensure_material("", StaticArray[215_u8, 210_u8, 200_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
      mdl.meshes.each do |m|
        if gm = mdl.materials[m.material_index]?
          if gm.uv_scale[0] != 1.0_f32 || gm.uv_scale[1] != 1.0_f32 || gm.uv_offset[0] != 0.0_f32 || gm.uv_offset[1] != 0.0_f32
            MeshImp.apply_uv_transform!(m, gm.uv_scale[0], gm.uv_scale[1], gm.uv_offset[0], gm.uv_offset[1])
          end
        end
        midx = mat_remap[m.material_index]? || default_mat
        assembler.add_mesh(m, midx, instance_world)
      end
    elsif norm_p.ends_with?(".fbx")
      fbx_mdl = FbxImp.import(File.read(abs_path).to_slice, File.basename(abs_path, ".fbx"))
      mat_remap = Hash(Int32, Int32).new
      fbx_mdl.materials.each_with_index do |fm, fi|
        tex_rel = ""
        if emb = fm.embedded_image_bytes
          tex_rel = assembler.ensure_cbt_from_embedded_bytes(emb, "#{File.basename(abs_path)}_fbx#{fi}")
        elsif !fm.texture_path.empty?
          cand = File.exists?(fm.texture_path) ? fm.texture_path : File.join(File.dirname(abs_path), File.basename(fm.texture_path))
          if File.exists?(cand)
            tex_rel = assembler.ensure_cbt_from_file(cand)
          end
        end
        mat_remap[fi] = assembler.ensure_material(
          tex_rel,
          fm.diffuse_color,
          cull_mode: 0_u8,
          blend_mode: fm.blend_mode,
          nearest_filter: fm.nearest_filter,
          clamp_u: fm.clamp_u,
          clamp_v: fm.clamp_v,
          alpha_mask: fm.alpha_mask,
          alpha_cutoff: fm.alpha_cutoff,
          unlit: fm.unlit
        )
      end
      default_mat = assembler.ensure_material("", StaticArray[215_u8, 210_u8, 200_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
      is_r00_fbx = abs_path.downcase.gsub('\\', '/').includes?("starting_room/")
      fbx_mdl.meshes.each do |m|
        MeshImp.simplify_vertex_grid!(m, 14) if is_r00_fbx && m.triangle_count >= 140
        midx = mat_remap[m.material_index]? || default_mat
        assembler.add_mesh(m, midx, instance_world)
      end
    elsif abs_path.downcase.ends_with?(".tscn")
      sub_doc = Tscn.parse_file(abs_path)
      sub_doc.nodes.each do |sn|
        if sn.type == "MeshInstance3D"
          append_mesh_node!(sn, sub_doc, instance_world, assembler, abs_path)
        elsif inst_id = sn.instance_ext_id
          if ext = sub_doc.ext_resources[inst_id]?
            child_w = Tscn.mul_mat4(instance_world, sub_doc.world_transform(sn))
            append_instanced_scene!(res_to_abs(ext.path), child_w, assembler)
          end
        end
      end
    end
  end

  # Replaces `starting_room/meshes/sofa.tscn` with `Z:/solo_oasis_ps2/source_assets/r00_starting_room/new_sofa.glb`:
  # - Centers local X (`[-0.98..0.0] -> [-0.49..+0.49]`) & Z (`[0.0..0.41] -> [-0.205..+0.205]`),
  # - Rotates 180 deg around +Y so the open seat front faces `+Z` and the tall backrest sits at `-Z`
  #   (matching `sofa.tscn` so Sofa A, Sofa A2, and Sofa A3 all face inward toward the coffee table & Veggie soup!),
  # - Scales by `10.617` (`3.12m x 1.46m x 1.31m` after `0.3x` room scale) with `y_offset = -1.7974` so legs sit flush on `y = -7.4575`,
  # - Applies `starting_room` red fabric & brown wood textures with 3-band normal shading (0 extra VRAM slots!).
  private def self.append_starting_room_new_sofa!(
    glb_path : String,
    orig_sofa_tscn : String,
    instance_world : StaticArray(Float32, 16),
    assembler : ModelAssembler,
  ) : Nil
    glb_mdl = MeshImp.import_glb(File.read(glb_path).to_slice, "new_sofa")
    s = 10.617_f32
    sofa_align_m = StaticArray[
      -s, 0.0_f32, 0.0_f32, 0.0_f32,
      0.0_f32, s, 0.0_f32, 0.0_f32,
      0.0_f32, 0.0_f32, -s, 0.0_f32,
      -0.49_f32 * s, -1.7974_f32, 0.205_f32 * s, 1.0_f32,
    ]
    eff_world = Tscn.mul_mat4(instance_world, sofa_align_m)

    tex_dir = File.expand_path("../textures", File.dirname(orig_sofa_tscn))
    fab_png = File.join(tex_dir, "Fabric_Plain_01_Red_5.png")
    wood_png = File.join(tex_dir, "Wood_Pattern_02_Brown_1.png")
    fab_tex = File.exists?(fab_png) ? assembler.ensure_cbt_from_file(fab_png, dim_override: 128) : ""
    wood_tex = File.exists?(wood_png) ? assembler.ensure_cbt_from_file(wood_png, dim_override: 128) : ""

    mat_fab_top = assembler.ensure_material(fab_tex, StaticArray[248_u8, 242_u8, 242_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
    mat_fab_side = assembler.ensure_material(fab_tex, StaticArray[202_u8, 186_u8, 186_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
    mat_fab_bot = assembler.ensure_material(fab_tex, StaticArray[148_u8, 134_u8, 134_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
    mat_wood = assembler.ensure_material(wood_tex, StaticArray[206_u8, 168_u8, 138_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)

    glb_mdl.meshes.each do |src_m|
      MeshImp.apply_uv_transform!(src_m, 0.06_f32, 0.06_f32, 0.0_f32, 0.0_f32)
      m_name = glb_mdl.materials[src_m.material_index]?.try(&.name.downcase) || ""
      if m_name.includes?("wood")
        assembler.add_mesh(src_m, mat_wood, eff_world)
      else
        # Split fabric cushion/armrest/backrest triangles into top / side / bottom normal shading bands
        top_m = Citrine::Importers::Mesh.new("#{src_m.name}_top", mat_fab_top)
        side_m = Citrine::Importers::Mesh.new("#{src_m.name}_side", mat_fab_side)
        bot_m = Citrine::Importers::Mesh.new("#{src_m.name}_bot", mat_fab_bot)

        t_cnt = src_m.triangle_count
        t_cnt.times do |ti|
          i0 = src_m.indices[ti * 3].to_i
          i1 = src_m.indices[ti * 3 + 1].to_i
          i2 = src_m.indices[ti * 3 + 2].to_i
          ny_avg = ((src_m.normals[i0 * 3 + 1]? || 0.0_f32) +
                    (src_m.normals[i1 * 3 + 1]? || 0.0_f32) +
                    (src_m.normals[i2 * 3 + 1]? || 0.0_f32)) / 3.0_f32
          dst = ny_avg > 0.52_f32 ? top_m : (ny_avg < -0.45_f32 ? bot_m : side_m)
          base_vi = dst.vertex_count.to_u16
          {i0, i1, i2}.each do |vi|
            vx = src_m.vertices[vi * 3]
            vy = src_m.vertices[vi * 3 + 1]
            vz = src_m.vertices[vi * 3 + 2]
            dst.vertices << vx << vy << vz
            dst.normals << (src_m.normals[vi * 3]? || 0.0_f32) << (src_m.normals[vi * 3 + 1]? || 1.0_f32) << (src_m.normals[vi * 3 + 2]? || 0.0_f32)
            dst.texcoords << (src_m.texcoords[vi * 2]? || 0.0_f32) << (src_m.texcoords[vi * 2 + 1]? || 0.0_f32)
            dst.bounds.update(vx, vy, vz)
          end
          dst.indices << base_vi << (base_vi + 1_u16) << (base_vi + 2_u16)
        end

        assembler.add_mesh(top_m, mat_fab_top, eff_world) if top_m.triangle_count > 0
        assembler.add_mesh(side_m, mat_fab_side, eff_world) if side_m.triangle_count > 0
        assembler.add_mesh(bot_m, mat_fab_bot, eff_world) if bot_m.triangle_count > 0
      end
    end
  end

  # Builds the 6 room walls + optional 6-face equirectangular fake-cubemap skybox into `ModelAssembler`.
  def self.build_room_enclosure!(
    slug : String,
    scene : Tscn::SceneDocument,
    room_node : Tscn::SceneNode?,
    rsize : Tuple(Float32, Float32, Float32),
    assembler : ModelAssembler,
  ) : Nil
    rx, ry, rz = rsize
    enc_cy = (slug == "architect") ? 2.0_f32 : 0.0_f32
    wall_defs = [
      {"Wall X+", "wall_x_plus_visible", "wall_x_plus_texture", {rz, ry}, {1.0_f32, 1.0_f32, 1.0_f32}, false,
       StaticArray[0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, -1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, rx * 0.5_f32, enc_cy, 0.0_f32, 1.0_f32]},
      {"Wall X-", "wall_x_minus_visible", "wall_x_minus_texture", {rz, ry}, {-1.0_f32, 1.0_f32, 1.0_f32}, false,
       StaticArray[0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, -1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, -rx * 0.5_f32, enc_cy, 0.0_f32, 1.0_f32]},
      {"Wall Y+", "wall_y_plus_visible", "wall_y_plus_texture", {rz, rx}, {1.0_f32, 1.0_f32, 1.0_f32}, false,
       StaticArray[0.0_f32, 0.0_f32, -1.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, -1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, enc_cy + ry * 0.5_f32, 0.0_f32, 1.0_f32]},
      {"Wall Y-", "wall_y_minus_visible", "wall_y_minus_texture", {rz, rx}, {1.0_f32, 1.0_f32, 1.0_f32}, true,
       StaticArray[0.0_f32, 0.0_f32, -1.0_f32, 0.0_f32, -1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, enc_cy - ry * 0.5_f32, 0.0_f32, 1.0_f32]},
      {"Wall Z-", "wall_z_minus_visible", "wall_z_minus_texture", {rx, ry}, {1.0_f32, 1.0_f32, 1.0_f32}, false,
       StaticArray[1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, enc_cy, -rz * 0.5_f32, 1.0_f32]},
      {"Wall Z+", "wall_z_plus_visible", "wall_z_plus_texture", {rx, ry}, {-1.0_f32, 1.0_f32, 1.0_f32}, false,
       StaticArray[1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32, 0.0_f32, enc_cy, rz * 0.5_f32, 1.0_f32]},
    ]

    any_hidden = false
    wall_defs.each do |(wname, vis_prop, tex_prop, def_sz, def_uv_sc, def_wtri, def_mat)|
      wnode = scene.find_node("Room/#{wname}")
      vis = true
      if room_node && room_node.props[vis_prop]?.try(&.strip) == "false"
        vis = false
      end
      if wnode && wnode.props["visible"]?.try(&.strip) == "false"
        vis = false
      end
      unless vis
        any_hidden = true
        next
      end

      tex_ref = room_node.try(&.props[tex_prop]?)
      quad_sz = def_sz
      uv_sc = def_uv_sc
      uv_off = {0.0_f32, 0.0_f32, 0.0_f32}
      tri_local = false
      tri_world = def_wtri
      alpha_cut = false

      if wnode
        if m_ref = extract_ref(wnode.props["mesh"]?)
          if qsub = scene.sub_resources[m_ref[1]]?
            quad_sz = Tscn.parse_vec2(qsub.props["size"]?, def_sz) unless slug == "architect"
            if qmat_ref = extract_ref(qsub.props["material"]?)
              if msub = scene.sub_resources[qmat_ref[1]]?
                tex_ref ||= msub.props["albedo_texture"]?
                uv_sc = Tscn.parse_vec3(msub.props["uv1_scale"]?, {1.0_f32, 1.0_f32, 1.0_f32})
                uv_off = Tscn.parse_vec3(msub.props["uv1_offset"]?, uv_off)
                tri_local = (msub.props["uv1_triplanar"]?.try(&.strip) == "true")
                tri_world = (msub.props["uv1_world_triplanar"]?.try(&.strip) == "true")
                if tr_s = msub.props["transparency"]?
                  alpha_cut = ((tr_s.strip.to_i? || 0) != 0)
                end
              end
            end
          end
        end
      end

      # `marblewolf` inherited `wall-secret.png` on `Wall X+` from `crystal`; use the purple `wall.png`
      # (`wall_x_minus_texture`) here so all 4 walls in `marblewolf` are purple while `crystal` keeps its secret wall.
      # `bathroom` replaces `walls-secret.png`'s tiny blurry baked-in smudge with crisp `bathroom_decal.png` on clean `walls.jpg`.
      if (slug == "marblewolf" || slug == "bathroom") && wname == "Wall X+"
        tex_ref = room_node.try(&.props["wall_x_minus_texture"]?)
      end

      tex_rel = if tex_ref
                  assembler.ensure_cbt_from_ref(
                    tex_ref, scene, "#{slug}_wall",
                    alpha_cutout: alpha_cut,
                    dim_override: assembler.wall_tex_dim
                  )
                else
                  def_tres = "res://templates/default_#{tex_prop.sub("_texture", "")}.tres"
                  abs_def = res_to_abs(def_tres)
                  if File.exists?(abs_def)
                    tdoc = Tscn.parse_file(abs_def)
                    gsub = tdoc.sub_resources.values.find { |s| s.type == "Gradient" }
                    short = sprintf("m%02d.cbt", assembler.tex_counter)
                    assembler.tex_counter += 1
                    info = TexCond.bake_gradient_cbt(parse_gradient_stops(gsub), File.join(assembler.out_dir, short), 32, 32)
                    assembler.total_vram_bytes += info.vram_bytes
                    short
                  else
                    ""
                  end
                end

      mat_idx = assembler.ensure_material(tex_rel, StaticArray[255_u8, 255_u8, 255_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
      if slug == "flatgrass" && wname == "Wall Y-"
        # Clamp 500m x 500m infinite grass floor to 104m x 104m (well past the 38m opaque white fog horizon
        # beyond ±12.5m while preserving exact world-triplanar UVs) and subdivide finely (28x28 = 3.71m tiles)
        # so PS2 GS affine screen-space fog interpolation never pulls distant white fog onto nearby grass!
        quad_sz = {::Math.min(quad_sz[0], 104.0_f32), ::Math.min(quad_sz[1], 104.0_f32)}
      else
        # Extend tangential wall/floor/ceiling span slightly behind neighboring perpendicular walls
        # while popping each face slightly inward below so corner edges overlap cleanly without seams!
        quad_sz = {quad_sz[0] + 0.032_f32, quad_sz[1] + 0.032_f32}
      end
      fogged_room = (slug == "flatgrass" || slug == "ghost_room" || slug == "always_listening")
      height_fog_wall = (slug == "dungeon2" && wname != "Wall Y+" && wname != "Wall Y-")
      sub_x = if slug == "flatgrass" && wname == "Wall Y-"
                28
              elsif height_fog_wall
                4
              elsif fogged_room
                ::Math.max(4, (quad_sz[0] / 10.0_f32).ceil.to_i).clamp(4, 10)
              else
                2
              end
      sub_y = if slug == "flatgrass" && wname == "Wall Y-"
                28
              elsif height_fog_wall
                16
              elsif fogged_room
                ::Math.max(4, (quad_sz[1] / 10.0_f32).ceil.to_i).clamp(4, 10)
              else
                2
              end
      raw_wmat = (wnode && slug != "architect") ? scene.world_transform(wnode) : def_mat
      wmat = raw_wmat.dup
      # Snap Godot `cos(PI/2) = -4.371139e-08` basis drift to exact orthogonal 0 / ±1
      12.times do |bi|
        bv = wmat[bi]
        if bv.abs < 1.0e-5_f32
          wmat[bi] = 0.0_f32
        elsif (bv.abs - 1.0_f32).abs < 1.0e-5_f32
          wmat[bi] = bv > 0.0_f32 ? 1.0_f32 : -1.0_f32
        end
      end
      # Pop wall/floor/ceiling vertices slightly inward along inward face normal (8 mm walls/ceiling,
      # 4 mm floor to preserve 31 mm clearance beneath starting_room's +35 mm rugs) to seal corner seams!
      case wname
      when "Wall X+" then wmat[12] = wmat[12] - 0.008_f32
      when "Wall X-" then wmat[12] = wmat[12] + 0.008_f32
      when "Wall Y+" then wmat[13] = wmat[13] - 0.008_f32
      when "Wall Y-" then wmat[13] = wmat[13] + 0.004_f32
      when "Wall Z-" then wmat[14] = wmat[14] + 0.008_f32
      when "Wall Z+" then wmat[14] = wmat[14] - 0.008_f32
      end
      qm = MeshImp.create_subdivided_quad(quad_sz[0], quad_sz[1], sub_x, sub_y, mat_idx)
      if tri_local
        MeshImp.apply_triplanar_uvs!(qm, wmat, tri_world, uv_sc, uv_off)
      else
        if uv_sc[0] != 1.0_f32 || uv_sc[1] != 1.0_f32 || uv_off[0] != 0.0_f32 || uv_off[1] != 0.0_f32
          MeshImp.apply_uv_transform!(qm, uv_sc[0], uv_sc[1], uv_off[0], uv_off[1])
        end
        # Inset single-tile [0..1] wall/floor UVs by half a texel so bilinear REPEAT never bleeds opposite-edge texels!
        if uv_sc[0].abs == 1.0_f32 && uv_sc[1].abs == 1.0_f32 && uv_off[0] == 0.0_f32 && uv_off[1] == 0.0_f32
          eps = 0.5_f32 / 256.0_f32
          MeshImp.apply_uv_transform!(qm, 1.0_f32 - 2.0_f32 * eps, 1.0_f32 - 2.0_f32 * eps, eps, eps)
        end
      end
      assembler.add_mesh(qm, mat_idx, wmat)
    end

    # Wrap open-wall / open-ceiling levels in a 6-face Equirectangular Fake-Cubemap Skybox!
    sky_ref = room_node.try(&.props["skybox_texture"]?)
    sky_yaw = 1.5707964_f32
    sky_nearest = false
    scene.sub_resources.each_value do |sr|
      if sr.type == "PanoramaSkyMaterial"
        sky_ref ||= sr.props["panorama"]?
        if sr.props["filter"]?.try(&.strip) == "false"
          sky_nearest = true
        end
      elsif sr.type == "Environment"
        if srot_str = sr.props["sky_rotation"]?
          sky_yaw = Tscn.parse_vec3(srot_str, {0.0_f32, 1.5707964_f32, 0.0_f32})[1]
        end
      end
    end

    if any_hidden && !skybox_is_pure_black?(sky_ref, scene)
      sky_img_abs = ""
      if sref = extract_ref(sky_ref)
        if sref[0] == "ExtResource"
          if sext = scene.ext_resources[sref[1]]?
            cand = res_to_abs(sext.path)
            sky_img_abs = cand if File.exists?(cand) && !cand.ends_with?(".tres")
          end
        elsif sref[0] == "SubResource"
          if ssub = scene.sub_resources[sref[1]]?
            if ssub.type == "CompressedTexture2D"
              if lp = ssub.props["load_path"]?
                cand = res_to_abs(unquote(lp))
                sky_img_abs = cand if File.exists?(cand) && !cand.ends_with?(".ctex")
              end
            end
          end
        end
      end

      if !sky_img_abs.empty?
        # Full 256x256 per face across all skybox levels (including pineapple) + nearest-neighbor texel sampling
        # when Godot `PanoramaSkyMaterial` specifies `filter = false` (e.g. `sad_cactus` pixel-art clouds)!
        face_dim = 256
        cubemap_faces = TexCond.bake_equirectangular_cubemap_cbts(
          sky_img_abs, assembler.out_dir, prefix: "sky", face_dim: face_dim, yaw_rad: sky_yaw, nearest_sample: sky_nearest
        )
        face_mats = StaticArray(Int32, 6).new(0)
        cubemap_faces.each_with_index do |(fn, inf), fi|
          assembler.tex_cache["sky_cube:#{slug}:#{fi}"] = {fn, inf.vram_bytes}
          assembler.total_vram_bytes += inf.vram_bytes
          face_mats[fi] = assembler.ensure_material(fn, StaticArray[255_u8, 255_u8, 255_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
        end
        sky_half = (::Math.max(rx, ::Math.max(ry, rz)) * 3.0_f32).clamp(120.0_f32, 320.0_f32)
        MeshImp.create_skybox_cubemap_meshes(sky_half, face_mats, subdiv: 6, face_tex_dim: face_dim).each do |sm|
          assembler.add_mesh(sm, sm.material_index, Tscn.identity_mat4)
        end
      else
        sky_tex = assembler.ensure_cbt_from_ref(sky_ref, scene, "#{slug}_sky", dim_override: 64)
        if !sky_tex.empty?
          sky_mat = assembler.ensure_material(sky_tex, StaticArray[255_u8, 255_u8, 255_u8, 255_u8], cull_mode: 0_u8, blend_mode: 0_u8)
          face_mats = StaticArray[sky_mat, sky_mat, sky_mat, sky_mat, sky_mat, sky_mat]
          sky_half = (::Math.max(rx, ::Math.max(ry, rz)) * 3.0_f32).clamp(120.0_f32, 320.0_f32)
          MeshImp.create_skybox_cubemap_meshes(sky_half, face_mats, subdiv: 4, face_tex_dim: 64).each do |sm|
            assembler.add_mesh(sm, sky_mat, Tscn.identity_mat4)
          end
        end
      end
    end
  end

  # Offline studio DSP audio + `.cseq` baker for `r30_the_press_conference` (`22m 47.37s`)
  def self.bake_press_conference!(scene : Tscn::SceneDocument, out_dir : String, res : RoomBuildResult) : Nil
    puts "  [DSP] Mixing 22m 47s 4-bus studio DSP timeline for the_press_conference..."
    anim = scene.sub_resources.values.find { |s| s.type == "Animation" && unquote(s.props["resource_name"]?) == "timeline" }
    raise "Missing timeline Animation in the_press_conference!" unless anim

    duration = anim.props["length"]?.try(&.strip.to_f32?) || 1367.3667_f32
    sr = 24_000
    stuff_x = 3.1728191_f32 # Parent `Stuff` Node3D world X offset!

    # Parse audio clip track helper
    parse_audio_clips = ->(track_idx : Int32) : Array(TimeBake::AudioClipPlacement) {
      keys_raw = anim.props["tracks/#{track_idx}/keys"]?
      return [] of TimeBake::AudioClipPlacement unless keys_raw
      times_md = keys_raw.match(/"times":\s*PackedFloat32Array\(([^)]*)\)/)
      return [] of TimeBake::AudioClipPlacement unless times_md
      times = times_md[1].split(',').compact_map(&.strip.to_f32?)

      clips = [] of TimeBake::AudioClipPlacement
      clip_idx = 0
      keys_raw.scan(/\{\s*"end_offset":\s*([0-9.eE+-]+),\s*"start_offset":\s*([0-9.eE+-]+),\s*"stream":\s*ExtResource\("([^"]+)"\)\s*\}/m) do |md|
        end_off = md[1].to_f32
        start_off = md[2].to_f32
        ext_id = md[3]
        t_start = times[clip_idx]? || 0.0_f32
        clip_idx += 1
        if ext = scene.ext_resources[ext_id]?
          abs_p = res_to_abs(ext.path)
          if File.exists?(abs_p)
            # Boost `Night Tempo - Entertainment System` (`dance.ogg`) +7.5 dB so the dance break cuts through!
            clip_gain_db = abs_p.downcase.ends_with?("dance.ogg") ? 7.5_f32 : 0.0_f32
            clips << TimeBake::AudioClipPlacement.new(abs_p, t_start, start_off, end_off, clip_gain_db)
          end
        end
      end
      clips
    }

    parse_vol_auto = ->(track_idx : Int32, def_db : Float32) : TimeBake::VolumeAutomation {
      keys_raw = anim.props["tracks/#{track_idx}/keys"]?
      return TimeBake::VolumeAutomation.new([0.0_f32], [def_db]) unless keys_raw
      t_md = keys_raw.match(/"times":\s*PackedFloat32Array\(([^)]*)\)/)
      v_md = keys_raw.match(/"values":\s*\[([^\]]*)\]/)
      return TimeBake::VolumeAutomation.new([0.0_f32], [def_db]) unless t_md && v_md
      ts = t_md[1].split(',').compact_map(&.strip.to_f32?)
      vs = v_md[1].split(',').compact_map(&.strip.to_f32?)
      TimeBake::VolumeAutomation.new(ts, vs)
    }

    speech_clips = parse_audio_clips.call(2)
    music_clips = parse_audio_clips.call(3)
    sfx_clips = parse_audio_clips.call(10)
    thought_clips = parse_audio_clips.call(13)

    music_vol = parse_vol_auto.call(4, -20.0_f32)
    sfx_vol = parse_vol_auto.call(11, 7.5_f32)
    speech_vol = parse_vol_auto.call(12, 7.5_f32)
    thought_vol = parse_vol_auto.call(14, -60.0_f32)

    # Exact default_bus_layout.tres DSP chains:
    # 1. "In Head Thoughts" bus: 21-band EQ (low warmth + nasal 2.8..5.6 kHz boost + steep >10 kHz cut) + tight 0.08 room reverb
    thoughts_dsp = Dsp::Chain.new
    thoughts_dsp.add(Dsp::MultiBandEq.new([
      {110.0_f32, 2.8_f32},
      {220.0_f32, 3.1_f32},
      {3200.0_f32, 2.8_f32},
      {5000.0_f32, 3.1_f32},
      {10000.0_f32, -9.2_f32},
    ]))
    thoughts_dsp.add(Dsp::LowPassFilter.new(cutoff_hz: 8200.0_f32, resonance: 0.707_f32))
    thoughts_dsp.add(Dsp::Reverb.new(room_size: 0.08_f32, damping: 0.10_f32, wet: 0.08_f32, dry: 0.96_f32))

    # 2. "Speech" bus: Overdrive podium mic grit + Stage PA Reverb + 5952 Hz PA Low-Pass + Sidechain ducking from Thoughts!
    speech_dsp = Dsp::Chain.new
    speech_dsp.add(Dsp::Distortion.new(
      mode: Dsp::Distortion::Mode::Overdrive,
      pre_gain_db: 5.4_f32,
      drive: 0.16_f32,
      post_gain_db: -2.0_f32
    ))
    speech_dsp.add(Dsp::Reverb.new(room_size: 0.20_f32, damping: 0.33_f32, wet: 0.32_f32, dry: 0.88_f32))
    speech_dsp.add(Dsp::LowPassFilter.new(cutoff_hz: 5952.0_f32, resonance: 0.56_f32))

    speech_sidechain = Dsp::Compressor.new(threshold_db: -24.0_f32, ratio: 4.5_f32, attack_ms: 8.0_f32, release_ms: 180.0_f32)

    buses = [
      TimeBake::AudioBusSpec.new("In Head Thoughts", base_volume_db: 0.0_f32, clips: thought_clips, automation: thought_vol, dsp_chain: thoughts_dsp),
      TimeBake::AudioBusSpec.new("Speech", base_volume_db: -3.5_f32, clips: speech_clips, automation: speech_vol, dsp_chain: speech_dsp, sidechain_from: "In Head Thoughts", sidechain_compressor: speech_sidechain),
      TimeBake::AudioBusSpec.new("Music", base_volume_db: 0.0_f32, clips: music_clips, automation: music_vol),
      TimeBake::AudioBusSpec.new("SFX", base_volume_db: -3.0_f32, clips: sfx_clips, automation: sfx_vol),
    ]

    cas_out = File.join(out_dir, "timeline.cas")
    dur = if ARGV.includes?("--reuse-audio") && File.exists?(cas_out) && File.size(cas_out) > 1_000_000
            duration
          else
            master_snd = TimeBake.mix_buses(duration, buses, sample_rate: sr)
            cas_cfg = Citrine::Importers::CasConfig.new(bitrate: 96_000, channels: 1, loop_audio: false)
            File.write(cas_out, Citrine::Importers::CasEncoder.encode(master_snd, cas_cfg))
            master_snd.pcm_samples.size.to_f32 / sr.to_f32
          end
    res.music_cas = "timeline.cas"
    res.music_loop = false
    res.music_duration = dur

    # Parse visual property tracks into `timeline.cseq`
    parse_vec3_track = ->(t_idx : Int32, name : String, x_offset : Float32) : TimeBake::TrackSpec {
      kr = anim.props["tracks/#{t_idx}/keys"].not_nil!
      ts = kr.match(/"times":\s*PackedFloat32Array\(([^)]*)\)/).not_nil![1].split(',').compact_map(&.strip.to_f32?)
      flts = [] of Float32
      kr.scan(/Vector3\(([^)]+)\)/) do |md|
        v = md[1].split(',').compact_map(&.strip.to_f32?)
        flts << (v[0] + x_offset) << v[1] << v[2]
      end
      TimeBake::TrackSpec.new(name, TimeBake::TrackKind::Vec3Linear, times: ts, floats: flts)
    }

    parse_int_track = ->(t_idx : Int32, name : String) : TimeBake::TrackSpec {
      kr = anim.props["tracks/#{t_idx}/keys"].not_nil!
      ts = kr.match(/"times":\s*PackedFloat32Array\(([^)]*)\)/).not_nil![1].split(',').compact_map(&.strip.to_f32?)
      vs = kr.match(/"values":\s*\[([^\]]*)\]/).not_nil![1].split(',').compact_map(&.strip.to_i?)
      TimeBake::TrackSpec.new(name, TimeBake::TrackKind::IntStep, times: ts, ints: vs)
    }

    parse_bool_track = ->(t_idx : Int32, name : String) : TimeBake::TrackSpec {
      kr = anim.props["tracks/#{t_idx}/keys"].not_nil!
      ts = kr.match(/"times":\s*PackedFloat32Array\(([^)]*)\)/).not_nil![1].split(',').compact_map(&.strip.to_f32?)
      vs = kr.match(/"values":\s*\[([^\]]*)\]/).not_nil![1].split(',').map { |s| s.strip == "true" ? 1 : 0 }
      TimeBake::TrackSpec.new(name, TimeBake::TrackKind::BoolStep, times: ts, ints: vs)
    }

    parse_alpha_track = ->(t_idx : Int32, name : String) : TimeBake::TrackSpec {
      kr = anim.props["tracks/#{t_idx}/keys"].not_nil!
      ts = kr.match(/"times":\s*PackedFloat32Array\(([^)]*)\)/).not_nil![1].split(',').compact_map(&.strip.to_f32?)
      alphas = [] of Float32
      kr.scan(/Color\(([^)]+)\)/) do |md|
        v = md[1].split(',').compact_map(&.strip.to_f32?)
        alphas << (v[3]? || 1.0_f32)
      end
      TimeBake::TrackSpec.new(name, TimeBake::TrackKind::FloatLinear, times: ts, floats: alphas)
    }

    cseq_tracks = [
      parse_vec3_track.call(0, "trump:pos", stuff_x),
      parse_int_track.call(1, "trump:frame"),
      parse_alpha_track.call(5, "bill2:alpha"),
      parse_alpha_track.call(6, "bill1:alpha"),
      parse_bool_track.call(7, "trump:flip_h"),
      parse_vec3_track.call(8, "badlist:pos", stuff_x),
      parse_vec3_track.call(9, "goodlist:pos", stuff_x),
      parse_vec3_track.call(15, "drawing:pos", stuff_x),
      parse_int_track.call(16, "trump:alpha_cut"),
    ]
    cseq_bytes = TimeBake.encode(TimeBake::TimelineSpec.new(duration, false, cseq_tracks))
    File.write(File.join(out_dir, "timeline.cseq"), cseq_bytes)
    res.extra_files << "timeline.cseq"

    # Pack 10 Trump frames into 1 `4x4` 512x512 PSMT8 sprite-sheet (`trump.cbt`), bottom-aligned & aspect-padded
    # onto uniform `249x387` cells so feet stay anchored and wide poses never squish!
    trump_frames = [
      "walk.png", "dance1.png", "dance2.png", "dance3.png", "mic-hold.png",
      "holding-podium.png", "phone.png", "phone2.png", "hand-up.png", "thumbsup.png",
    ].map { |fn| File.join(SOUPJAM_ROOT, "rooms/the_press_conference", fn) }
    t_info, tw_px, th_px = pack_padded_bottom_spritesheet_cbt(
      trump_frames, File.join(out_dir, "trump.cbt"), 4, 4, 512, 512, alpha_cutout: false
    )
    res.texture_slots += 1
    res.vram_bytes += t_info.vram_bytes
    res.extra_floats << (tw_px.to_f32 * 0.01_f32) << (th_px.to_f32 * 0.01_f32)

    # Condition animated props: bill1, bill2, badlist, goodlist, drawing (all alpha_cutout: true for clean transparent backgrounds!)
    [
      {"bill1.png", "bill1.cbt", 256, true, 0.008_f32},
      {"bill2.png", "bill2.cbt", 256, true, 0.008_f32},
      {"redacted.png", "bad.cbt", 256, true, 0.01_f32},
      {"goodlist.png", "good.cbt", 256, true, 0.01_f32},
      {"trump-drawing.png", "draw.cbt", 256, true, 0.01_f32},
    ].each do |(src_fn, dst_fn, mdim, cut, psize)|
      inf = TexCond.condition_to_cbt(File.join(SOUPJAM_ROOT, "rooms/the_press_conference", src_fn), File.join(out_dir, dst_fn), max_dim: mdim, alpha_cutout: cut, nearest_scale: mdim >= 256)
      res.texture_slots += 1
      res.vram_bytes += inf.vram_bytes
      res.extra_floats << (inf.source_width.to_f32 * psize) << (inf.source_height.to_f32 * psize)
    end
    puts "  [DSP] Baked timeline.cas (#{File.size(cas_out) // 1024} KB, #{dur.round(1)}s) + timeline.cseq (#{cseq_bytes.size} B)"
  end

  # Offline audio + RMS lip-sync `.cseq` baker for `r12_skull`
  def self.bake_skull_timelines!(scene : Tscn::SceneDocument, out_dir : String, res : RoomBuildResult) : Nil
    sr = 24_000
    anim_map = {
      "get_attention"  => {"att.cas", "att.cseq", true},
      "give_quest"     => {"give.cas", "give.cseq", false},
      "check_on_quest" => {"chk.cas", "chk.cseq", true},
      "complete_quest" => {"done.cas", "done.cseq", true},
    }

    anim_map.each do |anim_name, (cas_fn, cseq_fn, loop_flag)|
      anim = scene.sub_resources.values.find { |s| s.type == "Animation" && unquote(s.props["resource_name"]?) == anim_name }
      next unless anim
      dur = anim.props["length"]?.try(&.strip.to_f32?) || 35.0_f32
      kr = anim.props["tracks/0/keys"]? || ""
      ts = kr.match(/"times":\s*PackedFloat32Array\(([^)]*)\)/).try(&.[1].split(',').compact_map(&.strip.to_f32?)) || [] of Float32

      clips = [] of TimeBake::AudioClipPlacement
      cidx = 0
      kr.scan(/"stream":\s*ExtResource\("([^"]+)"\)/) do |md|
        ext_id = md[1]
        t0 = ts[cidx]? || 0.0_f32
        cidx += 1
        if ext = scene.ext_resources[ext_id]?
          abs_p = res_to_abs(ext.path)
          clips << TimeBake::AudioClipPlacement.new(abs_p, t0) if File.exists?(abs_p)
        end
      end

      bus = TimeBake::AudioBusSpec.new("Skull", clips: clips)
      mixed_snd = TimeBake.mix_buses(dur, [bus], sample_rate: sr)
      cas_cfg = Citrine::Importers::CasConfig.new(bitrate: 96_000, channels: 1, loop_audio: loop_flag)
      File.write(File.join(out_dir, cas_fn), Citrine::Importers::CasEncoder.encode(mixed_snd, cas_cfg))
      res.extra_files << cas_fn

      # Convert SoundAsset Int16 PCM to Float32 for 15 Hz RMS mouth envelope -> map through Curve_pldii (0..0.704 -> 0..1) * -0.145m
      f32_pcm = mixed_snd.pcm_samples.map { |s| s.to_f32 / 32768.0_f32 }
      env_t, env_v = Dsp.extract_rms_envelope(f32_pcm, sr, 15.0_f32)
      mouth_y = env_v.map do |lin|
        curved = (lin / 0.704_f32).clamp(0.0_f32, 1.0_f32)
        curved * -0.145_f32
      end
      tr = TimeBake::TrackSpec.new("mouth:y", TimeBake::TrackKind::FloatLinear, times: env_t, floats: mouth_y)
      File.write(File.join(out_dir, cseq_fn), TimeBake.encode(TimeBake::TimelineSpec.new(dur, loop_flag, [tr])))
      res.extra_files << cseq_fn
    end
  end
end
