#!/usr/bin/env bash
# Cozy Café — b7707e25a7405186417bc3d5b6a0c51883536938
# Local, reversible Git patch; does not push, commit, reset, or alter binary assets.
set -euo pipefail

usage() {
cat <<'HELP'
Cozy Café — patch para o commit b7707e2 (minor fix and dialogs).

Uso (na raiz do projeto Godot):
  bash patch_cafe_audio_estados_furniture.sh --check [audio|states|furniture|all]
  bash patch_cafe_audio_estados_furniture.sh --apply [audio|states|furniture|all]
  bash patch_cafe_audio_estados_furniture.sh --reverse [audio|states|furniture|all]
  bash patch_cafe_audio_estados_furniture.sh --diff [audio|states|furniture|all]

Sem seleção, usa "all". Recomenda-se aplicar audio, states, furniture nessa ordem.
Para reverter partes individuais, use a ordem inversa: furniture, states, audio.
Não misture --apply all com partes já aplicadas, a não ser que revertidas.
--check verifica sem escrever. --apply verifica antes de alterar.
Se houver alterações conflitantes, o patch para sem sobrescrever o teu trabalho.
Não executa git add, commit, push, reset ou downloads.

AUDIO: 12 referências já existentes passam de Minigames às Stations.
  BaseStation possui o player SFX; BaseMiniGame recebe referência.
  Sons curtos continuam após fechar a interface; os contínuos terminam/cancelam
  com o minigame. Amostras de trabalho selecionadas repetem até concluir.
  Novos buses Master, Music, SFX, Ambience; sem alterar volumes ou faixas do rádio.
  O campo Station Sound no Inspector da estação escolhe o recurso de áudio.
  Sons curtos devem ter Loop desativado nas opções de importação.

STATES: estado global no GameManager, propagado pelo main.
  F = decorar/fechar. R = livro. M = rádio. O = pedidos (também no minigame).
  Esc fecha livro/rádio. Durante minigame/diálogo não se abre outro menu.
  Decorar permite andar para mover a câmara, mas bloqueia estações e trocas de mapa.
  DIALOGUE é reservado para integração futura; relógio e clientes continuam.
  O texto descritivo da receita torna-se não editável.

FURNITURE: 4 estados de edição; preserva os botões e as imagens existentes.
  F = entrar/sair do modo. Escolher catálogo = preview. Clicar no chão = validar/colocar.
  Clicar móvel existente = selecionar; G = mover. Confirmar = aceitar ajustes.
  Esc ou botão direito = cancelar, F = sair cancelando alterações não confirmadas.
  Remover somente através do botão existente. O slider usa limites 0.2–3.0.
  Preview verde/vermelho; colisões testadas na camada 1 (configurável no Inspector
  de FurnitureManager: Prevent Overlaps / Placement Collision Mask).
  Objetos decorativos que precisam de sobreposição podem usar essa opção desativada.
  Não inclui validação de limites sem colisor, nem bloqueia resize de móvel parado.
  A lista do catálogo mantém-se no painel e faz scroll.

Chá, diálogos, receitas, mapas, sprites e animações não foram alterados.
Teste estático baseado no GitHub; executar no Godot com os assets locais é necessário.
HELP
}

case "${1:---help}" in
  --help|-h) usage; exit 0 ;;
  --check|--apply|--reverse|--diff) mode="$1" ;;
  *) usage >&2; exit 2 ;;
esac
stage="${2:-all}"
if (( $# > 2 )); then usage >&2; exit 2; fi
case "$stage" in audio|states|furniture|all) ;; *) usage >&2; exit 2;; esac

temp="$(mktemp 2>/dev/null || mktemp "$PWD/.cafe_patch.XXXXXXXX")"
trap 'rm -f -- "$temp"' EXIT

case "$stage" in
  audio) cat >"$temp" <<'PATCH_AUDIO_B7707E2'
diff --git a/Minigames/AddIngredients.tscn b/Minigames/AddIngredients.tscn
index 82b1d32..641d018 100644
--- a/Minigames/AddIngredients.tscn
+++ b/Minigames/AddIngredients.tscn
@@ -18,7 +18,6 @@
 [ext_resource type="Resource" uid="uid://c24xackij7ta" path="res://Recipes/Ingredients/Water.tres" id="17_4hibj"]
 [ext_resource type="Resource" uid="uid://d3gd6ly5ko34y" path="res://Recipes/Ingredients/WippCream.tres" id="18_g5kp1"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/add_ingredients/animation.tres" id="18_isliu"]
-[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="19_iaexj"]
 
 [node name="AddIngredientMG" unique_id=1832348019 instance=ExtResource("1_0kiqm")]
 anchors_preset = 8
@@ -35,6 +34,3 @@ text = "Add Ingredients"
 [node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnimationSlot" parent_id_path=PackedInt32Array(1456100981) index="0" unique_id=444467282]
 sprite_frames = ExtResource("18_isliu")
 frame_progress = 0.81425065
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("19_iaexj")
diff --git a/Minigames/BaseMiniGame.tscn b/Minigames/BaseMiniGame.tscn
index 070e77f..bc32c9b 100644
--- a/Minigames/BaseMiniGame.tscn
+++ b/Minigames/BaseMiniGame.tscn
@@ -49,5 +49,3 @@ unique_name_in_owner = true
 custom_minimum_size = Vector2(500, 200)
 layout_mode = 2
 size_flags_vertical = 3
-
-[node name="AudioStreamPlayer" type="AudioStreamPlayer" parent="." unique_id=213563657]
diff --git a/Minigames/BoilWaterMG.tscn b/Minigames/BoilWaterMG.tscn
index f240ca6..a6170db 100644
--- a/Minigames/BoilWaterMG.tscn
+++ b/Minigames/BoilWaterMG.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_u14h0"]
 [ext_resource type="Script" uid="uid://ee0n0bvix7wn" path="res://Minigames/scripts/BoilWaterMG.gd" id="2_f3e3c"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/boil_water/animation.tres" id="3_8ivwj"]
-[ext_resource type="AudioStream" uid="uid://cde6j1wxqmy74" path="res://Audio/Stations/BoilWater/kettle_boiling.mp3" id="4_l4rk6"]
 
 [node name="BoilWaterMG" unique_id=1832348019 instance=ExtResource("1_u14h0")]
 script = ExtResource("2_f3e3c")
@@ -30,8 +29,6 @@ text = "Exit"
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1184923686]
 unique_name_in_owner = true
 
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_l4rk6")
 
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/On" to="." method="_on_on_pressed"]
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Cancel" to="." method="_on_cancel_pressed"]
diff --git a/Minigames/CleaningMinigame.tscn b/Minigames/CleaningMinigame.tscn
index 164cdbc..1c2792e 100644
--- a/Minigames/CleaningMinigame.tscn
+++ b/Minigames/CleaningMinigame.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_0dfjf"]
 [ext_resource type="Script" uid="uid://ds5jnl3nmrr1v" path="res://Minigames/scripts/CleningMG.gd" id="2_0kj4l"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/cleaning/animation.tres" id="3_6oiwy"]
-[ext_resource type="AudioStream" uid="uid://p4gd0a05q8kq" path="res://Audio/Stations/Cleaning/234470__beansqueso31__dishes.wav" id="4_jdxwb"]
 
 [node name="CleaningMG" unique_id=1832348019 instance=ExtResource("1_0dfjf")]
 script = ExtResource("2_0kj4l")
@@ -29,8 +28,6 @@ text = "Exit"
 [node name="Timer" type="Timer" parent="." index="1" unique_id=75132466]
 one_shot = true
 
-[node name="AudioStreamPlayer2D" parent="." index="2" unique_id=570765975]
-stream = ExtResource("4_jdxwb")
 
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Button" to="." method="_on_button_pressed"]
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Button2" to="." method="_on_button_2_pressed"]
diff --git a/Minigames/DoseBeans.tscn b/Minigames/DoseBeans.tscn
index e7561c5..ff00bc5 100644
--- a/Minigames/DoseBeans.tscn
+++ b/Minigames/DoseBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_21ilu"]
 [ext_resource type="Script" uid="uid://dyds8iq3q07b2" path="res://Minigames/scripts/DoseBeanMG.gd" id="2_xfgr0"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/dose/animation.tres" id="3_xfgr0"]
-[ext_resource type="AudioStream" uid="uid://dw3i3b84sjvxl" path="res://Audio/Stations/SelectBeans/scoop.mp3" id="4_rf73u"]
 
 [node name="DoseMG" unique_id=1832348019 instance=ExtResource("1_21ilu")]
 script = ExtResource("2_xfgr0")
@@ -33,9 +32,6 @@ text = "Exit"
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1255452499]
 unique_name_in_owner = true
 
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_rf73u")
-parameters/looping = true
 
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/On" to="." method="_on_on_pressed"]
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Cancel" to="." method="_on_cancel_pressed"]
diff --git a/Minigames/ExtractCofee.tscn b/Minigames/ExtractCofee.tscn
index f9da048..9d869ca 100644
--- a/Minigames/ExtractCofee.tscn
+++ b/Minigames/ExtractCofee.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_4rls7"]
 [ext_resource type="Script" uid="uid://b7yan4voi2tgr" path="res://Minigames/scripts/ExtractCoffeMG.gd" id="2_4rls7"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/extract/animation.tres" id="3_kruti"]
-[ext_resource type="AudioStream" uid="uid://cjp8tb1wa5ux0" path="res://Audio/Stations/ExtractCoffee/espresso_machine.mp3" id="4_uvsg6"]
 
 [node name="ExtractCoffe" unique_id=1832348019 instance=ExtResource("1_4rls7")]
 script = ExtResource("2_4rls7")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1054054280]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_uvsg6")
diff --git a/Minigames/FetchMinigame.tscn b/Minigames/FetchMinigame.tscn
index a65e275..9cfba62 100644
--- a/Minigames/FetchMinigame.tscn
+++ b/Minigames/FetchMinigame.tscn
@@ -17,7 +17,6 @@
 [ext_resource type="Resource" uid="uid://csdsp2sys3m7c" path="res://Recipes/Toasts.tres" id="14_food"]
 [ext_resource type="Resource" uid="uid://dptm0vx1gafel" path="res://Recipes/VanillaIce.tres" id="15_food"]
 [ext_resource type="Resource" uid="uid://dmpiwt1veec52" path="res://Recipes/VanillaIceCoup.tres" id="16_food"]
-[ext_resource type="AudioStream" uid="uid://cyn4xb660i3nj" path="res://Audio/Stations/Fetch/cup_saucer_02.mp3" id="18_4p7s6"]
 
 [node name="FetchMG" unique_id=895867098 instance=ExtResource("1_base")]
 script = ExtResource("2_script")
@@ -28,6 +27,3 @@ text = "Fetch food"
 
 [node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnimationSlot" parent_id_path=PackedInt32Array(1456100981) index="0" unique_id=444467282]
 sprite_frames = ExtResource("3_animation")
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("18_4p7s6")
diff --git a/Minigames/GrindeBeans.tscn b/Minigames/GrindeBeans.tscn
index e57ff49..84ec03c 100644
--- a/Minigames/GrindeBeans.tscn
+++ b/Minigames/GrindeBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_v8sop"]
 [ext_resource type="Script" uid="uid://o6477cc8gqls" path="res://Minigames/scripts/grindingMG.gd" id="2_asbec"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/grind/animation.tres" id="3_wfy52"]
-[ext_resource type="AudioStream" uid="uid://bju7rgwab1lot" path="res://Audio/Stations/Grind/coffee_grinder.mp3" id="4_sh2hd"]
 
 [node name="GrindBeansMG" unique_id=1832348019 instance=ExtResource("1_v8sop")]
 script = ExtResource("2_asbec")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=909473243]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_sh2hd")
diff --git a/Minigames/PaymentMinigame.tscn b/Minigames/PaymentMinigame.tscn
index 9324d54..c285a69 100644
--- a/Minigames/PaymentMinigame.tscn
+++ b/Minigames/PaymentMinigame.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_ql3ho"]
 [ext_resource type="Script" uid="uid://cs0f4744w43xd" path="res://Minigames/scripts/PaymentMG.gd" id="2_ql3ho"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/serve_payment/animation.tres" id="3_rhpi4"]
-[ext_resource type="AudioStream" uid="uid://45vhqbax5qs8" path="res://Audio/Stations/Payment/cash_register_variations.mp3" id="4_honol"]
 
 [node name="PaymentMinigame" unique_id=1832348019 instance=ExtResource("1_ql3ho")]
 script = ExtResource("2_ql3ho")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=870504236]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_honol")
diff --git a/Minigames/SelectBeans.tscn b/Minigames/SelectBeans.tscn
index e318347..94b7ea8 100644
--- a/Minigames/SelectBeans.tscn
+++ b/Minigames/SelectBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_g34uj"]
 [ext_resource type="Script" uid="uid://dg2qr4ct6ukdt" path="res://Minigames/scripts/SelectBeansMG.gd" id="2_7imiq"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/select_beans/animation.tres" id="3_7imiq"]
-[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="4_aj1ir"]
 
 [node name="SelectBeans" unique_id=1832348019 instance=ExtResource("1_g34uj")]
 script = ExtResource("2_7imiq")
@@ -28,6 +27,3 @@ text = "House Blend"
 layout_mode = 2
 size_flags_vertical = 3
 text = "Robusta"
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_aj1ir")
diff --git a/Minigames/SteamCofee.tscn b/Minigames/SteamCofee.tscn
index c05cabf..2ff239f 100644
--- a/Minigames/SteamCofee.tscn
+++ b/Minigames/SteamCofee.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_isrtm"]
 [ext_resource type="Script" uid="uid://do5hwovwr6nbw" path="res://Minigames/scripts/SteamMG.gd" id="2_k6lur"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/steam_milk/animation.tres" id="3_lllej"]
-[ext_resource type="AudioStream" uid="uid://dd1hlt5y8g5b4" path="res://Audio/Stations/Steam/milk_steaming.mp3" id="4_k6lur"]
 
 [node name="SteamMG" unique_id=1832348019 instance=ExtResource("1_isrtm")]
 script = ExtResource("2_k6lur")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1967344074]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_k6lur")
diff --git a/Minigames/TampBeans.tscn b/Minigames/TampBeans.tscn
index 737fa78..6924d51 100644
--- a/Minigames/TampBeans.tscn
+++ b/Minigames/TampBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_j887n"]
 [ext_resource type="Script" uid="uid://bist5u4holbdc" path="res://Minigames/scripts/TampMg.gd" id="2_nm6r6"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/tamp/animation.tres" id="3_rko7w"]
-[ext_resource type="AudioStream" uid="uid://c3bj1edsb51m" path="res://Audio/Stations/press/186389__jeicob22__photoprinting-button-pressing.wav" id="4_nm6r6"]
 
 [node name="TampMG" unique_id=1832348019 instance=ExtResource("1_j887n")]
 script = ExtResource("2_nm6r6")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1756902089]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_nm6r6")
diff --git a/Minigames/Toppings.tscn b/Minigames/Toppings.tscn
index 410a9c9..ba6c300 100644
--- a/Minigames/Toppings.tscn
+++ b/Minigames/Toppings.tscn
@@ -7,7 +7,6 @@
 [ext_resource type="Resource" uid="uid://d1vjna2sjopyo" path="res://Recipes/Ingredients/Cocoa.tres" id="5_uufn7"]
 [ext_resource type="Resource" uid="uid://d3gd6ly5ko34y" path="res://Recipes/Ingredients/WippCream.tres" id="6_e4xxd"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/toppings/animation.tres" id="7_6wg58"]
-[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="8_uufn7"]
 
 [node name="ToppingMG" unique_id=1832348019 instance=ExtResource("1_n5v5o")]
 script = ExtResource("2_n5v5o")
@@ -18,6 +17,3 @@ text = "Toppings"
 
 [node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnimationSlot" parent_id_path=PackedInt32Array(1456100981) index="0" unique_id=444467282]
 sprite_frames = ExtResource("7_6wg58")
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("8_uufn7")
diff --git a/Minigames/scripts/AddIngredientMG.gd b/Minigames/scripts/AddIngredientMG.gd
index 30aba0b..3faf83d 100644
--- a/Minigames/scripts/AddIngredientMG.gd
+++ b/Minigames/scripts/AddIngredientMG.gd
@@ -24,12 +24,11 @@ func _ready() -> void:
 		
 #
 func on_click(ingredient: Resource) -> void:
+	play_one_shot()
 	choose_resource(ingredient)
-	play_sound()
 	
 	
 func on_click_cancel():
 	cancel()
-	stop_sound()
 	
 	
diff --git a/Minigames/scripts/BoilWaterMG.gd b/Minigames/scripts/BoilWaterMG.gd
index 524a4f1..7941408 100644
--- a/Minigames/scripts/BoilWaterMG.gd
+++ b/Minigames/scripts/BoilWaterMG.gd
@@ -18,7 +18,7 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 	
 
 func _on_cancel_pressed() -> void:
@@ -28,5 +28,4 @@ func _on_cancel_pressed() -> void:
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
 	
diff --git a/Minigames/scripts/CleningMG.gd b/Minigames/scripts/CleningMG.gd
index 089b21e..b36b758 100644
--- a/Minigames/scripts/CleningMG.gd
+++ b/Minigames/scripts/CleningMG.gd
@@ -16,6 +16,7 @@ func _on_button_pressed() -> void:
 	progress.value = 0
 	timer.one_shot = true
 	timer.start(get_duration())
+	play_sound(0.0, true)
 
 
 func _on_button_2_pressed() -> void:
diff --git a/Minigames/scripts/DoseBeanMG.gd b/Minigames/scripts/DoseBeanMG.gd
index 0c22c33..bc0c91f 100644
--- a/Minigames/scripts/DoseBeanMG.gd
+++ b/Minigames/scripts/DoseBeanMG.gd
@@ -20,7 +20,7 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
@@ -30,4 +30,3 @@ func _on_cancel_pressed() -> void:
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
diff --git a/Minigames/scripts/ExtractCoffeMG.gd b/Minigames/scripts/ExtractCoffeMG.gd
index 27a1811..a2a662e 100644
--- a/Minigames/scripts/ExtractCoffeMG.gd
+++ b/Minigames/scripts/ExtractCoffeMG.gd
@@ -24,15 +24,13 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
 	cancel()
-	stop_sound()
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
diff --git a/Minigames/scripts/FetchMG.gd b/Minigames/scripts/FetchMG.gd
index 138b3a2..d392a9e 100644
--- a/Minigames/scripts/FetchMG.gd
+++ b/Minigames/scripts/FetchMG.gd
@@ -36,11 +36,9 @@ func _ready() -> void:
 
 
 func _button_pressed(food: Recipe) -> void:
-	audio.play()
-	play_sound()
+	play_one_shot()
 	choose_resource(food)
 
 
 func _button_cancel() -> void:
-	stop_sound()
 	cancel()
diff --git a/Minigames/scripts/PaymentMG.gd b/Minigames/scripts/PaymentMG.gd
index cc3f1e4..f1a5edf 100644
--- a/Minigames/scripts/PaymentMG.gd
+++ b/Minigames/scripts/PaymentMG.gd
@@ -30,13 +30,11 @@ func _on_on_pressed() -> void:
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
-	stop_sound()
 	cancel()
 	
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
-	stop_sound()
 	finish()
 	
diff --git a/Minigames/scripts/SelectBeansMG.gd b/Minigames/scripts/SelectBeansMG.gd
index 04064ef..c25e902 100644
--- a/Minigames/scripts/SelectBeansMG.gd
+++ b/Minigames/scripts/SelectBeansMG.gd
@@ -8,5 +8,5 @@ func _ready() -> void:
 
 
 func on_press()->void:
-	play_sound()
+	play_one_shot()
 	finish()
diff --git a/Minigames/scripts/SteamMG.gd b/Minigames/scripts/SteamMG.gd
index 85b21d0..512c2dc 100644
--- a/Minigames/scripts/SteamMG.gd
+++ b/Minigames/scripts/SteamMG.gd
@@ -25,15 +25,13 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
-	stop_sound()
 	cancel()
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
-	stop_sound()
 	finish()
diff --git a/Minigames/scripts/TampMg.gd b/Minigames/scripts/TampMg.gd
index 8bf2445..aaa0076 100644
--- a/Minigames/scripts/TampMg.gd
+++ b/Minigames/scripts/TampMg.gd
@@ -29,12 +29,10 @@ func _on_on_pressed() -> void:
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
-	stop_sound()
 	cancel()
 	
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
-	stop_sound()
 	finish()
diff --git a/Minigames/scripts/Topping.gd b/Minigames/scripts/Topping.gd
index b3272ac..17c9708 100644
--- a/Minigames/scripts/Topping.gd
+++ b/Minigames/scripts/Topping.gd
@@ -23,11 +23,10 @@ func _ready() -> void:
 	#show_ingredient_preview(ingredient.image)
 
 func on_click(ingredient: Resource) -> void:
-	play_sound()
+	play_one_shot()
 	choose_resource(ingredient)
 	
 func on_click_cancel():
-	stop_sound()
 	cancel()
 	
 	
diff --git a/Minigames/scripts/baseMiniGame.gd b/Minigames/scripts/baseMiniGame.gd
index 5ec7110..23af811 100644
--- a/Minigames/scripts/baseMiniGame.gd
+++ b/Minigames/scripts/baseMiniGame.gd
@@ -14,7 +14,7 @@ var images:Array[Texture2D]
 @onready var animation_slot: Control = %AnimationSlot
 @onready var label:Label = %Label
 @onready var content:VBoxContainer = %content
-@onready var audio: AudioStreamPlayer = $AudioStreamPlayer
+var audio: AudioStreamPlayer
 
 
 	
@@ -24,14 +24,18 @@ var expected_ingredient: Resource
 # Keep the animated illustration; hover displays the ingredient in the corner.
 var ingredient_preview: TextureRect
 var station_level: int = 1
-var permanent_audio_player:AudioStreamPlayer
+var stop_audio_on_finish: bool = true
+var _repeat_work_audio: bool = false
+var _work_audio_start: float = 0.0
 
 func configure_step(recipe: Recipe, step_index: int) -> void:
 	recipe_context = recipe
 	expected_ingredient = recipe.get_step_ingredient(step_index) if recipe != null else null
 
-func configurePermanentAudio(src:AudioStreamPlayer)-> void:
-	audio = src
+func configure_audio(source: AudioStreamPlayer) -> void:
+	audio = source
+	if is_instance_valid(audio) and not audio.finished.is_connected(_on_audio_finished):
+		audio.finished.connect(_on_audio_finished)
 
 func choose_resource(item: Resource) -> void:
 	if finished:
@@ -49,7 +53,8 @@ func finish() -> void:
 		return
 
 	finished = true
-	stop_sound()
+	if stop_audio_on_finish:
+		stop_sound()
 	completed.emit()
 
 func cancel() -> void:
@@ -117,9 +122,36 @@ func set_station_level(level: int) -> void:
 func get_duration() -> float:
 	return maxf(0.01, base_duration / station_level)
 
-func play_sound(start: float = 0.0) -> void:
-	if audio.stream != null:
-		audio.play(start)
+# Timed activity: stop on finish/cancel. Repeat short samples when requested.
+func play_sound(start: float = 0.0, repeat: bool = false) -> void:
+	if finished or not is_instance_valid(audio) or audio.stream == null:
+		return
+	stop_audio_on_finish = true
+	_repeat_work_audio = repeat
+	_work_audio_start = _safe_audio_start(start)
+	audio.play(_work_audio_start)
+
+
+# A short effect remains audible after this minigame is freed.
+func play_one_shot(start: float = 0.0) -> void:
+	if finished or not is_instance_valid(audio) or audio.stream == null:
+		return
+	stop_audio_on_finish = false
+	_repeat_work_audio = false
+	audio.play(_safe_audio_start(start))
+
+
+func _safe_audio_start(start: float) -> float:
+	var duration := audio.stream.get_length()
+	return maxf(0.0, start) if start < duration else 0.0
+
+
+func _on_audio_finished() -> void:
+	if not finished and _repeat_work_audio and is_instance_valid(audio):
+		audio.play(_work_audio_start)
+
 
 func stop_sound() -> void:
-	audio.stop()
+	_repeat_work_audio = false
+	if is_instance_valid(audio):
+		audio.stop()
diff --git a/Minigames/scripts/grindingMG.gd b/Minigames/scripts/grindingMG.gd
index 967ae30..625715f 100644
--- a/Minigames/scripts/grindingMG.gd
+++ b/Minigames/scripts/grindingMG.gd
@@ -24,15 +24,13 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
 	cancel()
-	stop_sound()
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
diff --git a/Stations/BaseStation.tscn b/Stations/BaseStation.tscn
index 47374fd..58e2b02 100644
--- a/Stations/BaseStation.tscn
+++ b/Stations/BaseStation.tscn
@@ -55,6 +55,7 @@ text = "asdasdasdasd
 horizontal_alignment = 1
 
 [node name="AudioStreamPlayer" type="AudioStreamPlayer" parent="." unique_id=582432124]
+bus = &"SFX"
 
 [connection signal="body_entered" from="Hitbox" to="." method="_on_hitbox_body_entered"]
 [connection signal="body_exited" from="Hitbox" to="." method="_on_hitbox_body_exited"]
diff --git a/Stations/BoilWaterStation.tscn b/Stations/BoilWaterStation.tscn
index 8578a87..375001e 100644
--- a/Stations/BoilWaterStation.tscn
+++ b/Stations/BoilWaterStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://62sdkkm8sk8o" path="res://images/cozy_cafe_assets/interactables/stations/boil_water/boil2.png" id="3_gt50x"]
 [ext_resource type="Texture2D" uid="uid://bart8bytsjhpm" path="res://images/cozy_cafe_assets/interactables/stations/boil_water/boil3.png" id="4_tw0bx"]
 [ext_resource type="PackedScene" uid="uid://boqponhevmofy" path="res://Minigames/BoilWaterMG.tscn" id="5_gt50x"]
+[ext_resource type="AudioStream" uid="uid://cde6j1wxqmy74" path="res://Audio/Stations/BoilWater/kettle_boiling.mp3" id="audio_station"]
 
 [node name="BoilWater" unique_id=463675002 instance=ExtResource("1_yim2w")]
 script = ExtResource("2_tw0bx")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to BoilWater", "Press U to upgrade"])
 step = 11
 sprites = Array[Texture2D]([ExtResource("2_rcvdw"), ExtResource("3_gt50x"), ExtResource("4_tw0bx")])
 minigame_scene = ExtResource("5_gt50x")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/CleaningStation.tscn b/Stations/CleaningStation.tscn
index e355f74..218c6f4 100644
--- a/Stations/CleaningStation.tscn
+++ b/Stations/CleaningStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://c4ad7msqt5hru" path="res://images/cozy_cafe_assets/interactables/stations/clean/wash2.png" id="4_6rd20"]
 [ext_resource type="Texture2D" uid="uid://cwg7pt72hg5vc" path="res://images/cozy_cafe_assets/interactables/stations/clean/wash3.png" id="5_qa66q"]
 [ext_resource type="PackedScene" uid="uid://ckj241oeonf7b" path="res://Minigames/CleaningMinigame.tscn" id="6_2cjp8"]
+[ext_resource type="AudioStream" uid="uid://p4gd0a05q8kq" path="res://Audio/Stations/Cleaning/234470__beansqueso31__dishes.wav" id="audio_station"]
 
 [node name="CleanStation" unique_id=146720296 instance=ExtResource("1_nhq4i")]
 script = ExtResource("2_svie3")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to Clean", "Press U to upgrade"])
 step = 9
 sprites = Array[Texture2D]([ExtResource("3_gfg68"), ExtResource("4_6rd20"), ExtResource("5_qa66q")])
 minigame_scene = ExtResource("6_2cjp8")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/DoseStation.tscn b/Stations/DoseStation.tscn
index d975c0a..c12e2f7 100644
--- a/Stations/DoseStation.tscn
+++ b/Stations/DoseStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://bfjeec83aesv2" path="res://images/cozy_cafe_assets/interactables/stations/dose/dose2.png" id="3_1se3l"]
 [ext_resource type="Texture2D" uid="uid://16a5nn64nfhr" path="res://images/cozy_cafe_assets/interactables/stations/dose/dose3.png" id="4_yfqhg"]
 [ext_resource type="PackedScene" uid="uid://by34bv0lkt3k3" path="res://Minigames/DoseBeans.tscn" id="6_1se3l"]
+[ext_resource type="AudioStream" uid="uid://dw3i3b84sjvxl" path="res://Audio/Stations/SelectBeans/scoop.mp3" id="audio_station"]
 
 [node name="DoseStation" unique_id=146720296 instance=ExtResource("1_l8qbt")]
 script = ExtResource("2_appcy")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to Dose", "Press U to upgrade"])
 step = 2
 sprites = Array[Texture2D]([ExtResource("2_4dkno"), ExtResource("3_1se3l"), ExtResource("4_yfqhg")])
 minigame_scene = ExtResource("6_1se3l")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/ExtractCoffeStation.tscn b/Stations/ExtractCoffeStation.tscn
index fea167e..ddae92f 100644
--- a/Stations/ExtractCoffeStation.tscn
+++ b/Stations/ExtractCoffeStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://cok2sgcy0wlaq" path="res://images/cozy_cafe_assets/interactables/stations/extract/brew2.png" id="4_jvqoa"]
 [ext_resource type="Texture2D" uid="uid://dh0d1p3x1fa7a" path="res://images/cozy_cafe_assets/interactables/stations/extract/brew3.png" id="5_64att"]
 [ext_resource type="PackedScene" uid="uid://chhsvy1i4n4h4" path="res://Minigames/ExtractCofee.tscn" id="6_jvqoa"]
+[ext_resource type="AudioStream" uid="uid://cjp8tb1wa5ux0" path="res://Audio/Stations/ExtractCoffee/espresso_machine.mp3" id="audio_station"]
 
 [node name="ExtracStation" unique_id=146720296 instance=ExtResource("1_ebayc")]
 script = ExtResource("2_i7kam")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to extract", "Press U to upgrade"])
 step = 4
 sprites = Array[Texture2D]([ExtResource("3_wfudj"), ExtResource("4_jvqoa"), ExtResource("5_64att")])
 minigame_scene = ExtResource("6_jvqoa")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/FetchStation.tscn b/Stations/FetchStation.tscn
index 5b17e95..0f736b2 100644
--- a/Stations/FetchStation.tscn
+++ b/Stations/FetchStation.tscn
@@ -5,6 +5,7 @@
 [ext_resource type="Script" uid="uid://qdpjabe7eod4" path="res://Stations/scripts/FetchStation.gd" id="2_lqdb8"]
 
 [ext_resource type="PackedScene" path="res://Minigames/FetchMinigame.tscn" id="3_fetch_mg"]
+[ext_resource type="AudioStream" uid="uid://cyn4xb660i3nj" path="res://Audio/Stations/Fetch/cup_saucer_02.mp3" id="audio_station"]
 
 [sub_resource type="RectangleShape2D" id="RectangleShape2D_b4dd7"]
 size = Vector2(465.00012, 130.00003)
@@ -16,6 +17,7 @@ step = 10
 sprites = Array[Texture2D]([ExtResource("2_kqkeu")])
 _station_scale = Vector2(1, 1)
 minigame_scene = ExtResource("3_fetch_mg")
+station_sound = ExtResource("audio_station")
 
 [node name="CollisionShape2D" parent="Hitbox" parent_id_path=PackedInt32Array(93348772) index="0" unique_id=1595759462]
 position = Vector2(0.24999994, 17)
diff --git a/Stations/GrindStation.tscn b/Stations/GrindStation.tscn
index bb4de6f..47c9d5e 100644
--- a/Stations/GrindStation.tscn
+++ b/Stations/GrindStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://ducgwwdiaei8n" path="res://images/cozy_cafe_assets/interactables/stations/grind/grind2.png" id="4_y23lv"]
 [ext_resource type="Texture2D" uid="uid://ptwn4ogrsmh7" path="res://images/cozy_cafe_assets/interactables/stations/grind/grind3.png" id="5_ajn3u"]
 [ext_resource type="PackedScene" uid="uid://bnljea71rotpi" path="res://Minigames/GrindeBeans.tscn" id="6_nj2ky"]
+[ext_resource type="AudioStream" uid="uid://bju7rgwab1lot" path="res://Audio/Stations/Grind/coffee_grinder.mp3" id="audio_station"]
 
 [node name="GrindStation" unique_id=146720296 instance=ExtResource("1_qn4xk")]
 script = ExtResource("2_qmuda")
@@ -13,6 +14,7 @@ label_text = Array[String](["Press E to grind", "Press U to upgrade"])
 step = 1
 sprites = Array[Texture2D]([ExtResource("3_msxsg"), ExtResource("4_y23lv"), ExtResource("5_ajn3u")])
 minigame_scene = ExtResource("6_nj2ky")
+station_sound = ExtResource("audio_station")
 metadata/_edit_lock_ = true
 
 [node name="Control" parent="." index="2" unique_id=1111296904]
diff --git a/Stations/IngredientStation.tscn b/Stations/IngredientStation.tscn
index 96e00c4..4887ce4 100644
--- a/Stations/IngredientStation.tscn
+++ b/Stations/IngredientStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://dqky3owgbvuwq" path="res://images/cozy_cafe_assets/interactables/stations/ingredient/ingredient2.png" id="4_o7ccj"]
 [ext_resource type="Texture2D" uid="uid://bv3vn766co36v" path="res://images/cozy_cafe_assets/interactables/stations/ingredient/ingredient3.png" id="5_046ba"]
 [ext_resource type="PackedScene" uid="uid://ttojpcsy33r0" path="res://Minigames/AddIngredients.tscn" id="6_1huhi"]
+[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="audio_station"]
 
 [node name="IngredientStation" unique_id=146720296 instance=ExtResource("1_16771")]
 script = ExtResource("2_d120x")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to add ingredient", "Press U to upgrade"])
 step = 6
 sprites = Array[Texture2D]([ExtResource("3_3xjta"), ExtResource("4_o7ccj"), ExtResource("5_046ba")])
 minigame_scene = ExtResource("6_1huhi")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/PaymentStation.tscn b/Stations/PaymentStation.tscn
index 4db4f24..bd2c38a 100644
--- a/Stations/PaymentStation.tscn
+++ b/Stations/PaymentStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://3lsj2cu34u0f" path="res://images/cozy_cafe_assets/interactables/stations/payment/register2_back.png" id="4_jkq3m"]
 [ext_resource type="Texture2D" uid="uid://dolk48qseqtg1" path="res://images/cozy_cafe_assets/interactables/stations/payment/register3_back.png" id="5_fgno2"]
 [ext_resource type="PackedScene" uid="uid://bl2ghnc47vay5" path="res://Minigames/PaymentMinigame.tscn" id="6_jkq3m"]
+[ext_resource type="AudioStream" uid="uid://45vhqbax5qs8" path="res://Audio/Stations/Payment/cash_register_variations.mp3" id="audio_station"]
 
 [node name="PaymentStation" unique_id=146720296 instance=ExtResource("1_0whr4")]
 z_index = 2
@@ -14,3 +15,4 @@ label_text = Array[String](["Press E to collect payment", "Press U to upgrade"])
 step = 8
 sprites = Array[Texture2D]([ExtResource("3_1nwth"), ExtResource("4_jkq3m"), ExtResource("5_fgno2")])
 minigame_scene = ExtResource("6_jkq3m")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/SelectBeansStation.tscn b/Stations/SelectBeansStation.tscn
index 4f9b668..122c822 100644
--- a/Stations/SelectBeansStation.tscn
+++ b/Stations/SelectBeansStation.tscn
@@ -6,9 +6,11 @@
 [ext_resource type="Texture2D" uid="uid://fxya5ebdhfgp" path="res://images/cozy_cafe_assets/interactables/stations/select/pantry2.png" id="3_sle7f"]
 [ext_resource type="Texture2D" uid="uid://cjc72jdpwlaaj" path="res://images/cozy_cafe_assets/interactables/stations/select/pantry3.png" id="4_7fr8b"]
 [ext_resource type="PackedScene" uid="uid://bi5ej3bu54gv" path="res://Minigames/SelectBeans.tscn" id="5_sle7f"]
+[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="audio_station"]
 
 [node name="SelectBeansStation" unique_id=146720296 instance=ExtResource("1_ydkjr")]
 script = ExtResource("2_x7uu2")
 label_text = Array[String](["Press E to Select", "Press U to upgrade"])
 sprites = Array[Texture2D]([ExtResource("2_qogi1"), ExtResource("3_sle7f"), ExtResource("4_7fr8b")])
 minigame_scene = ExtResource("5_sle7f")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/SteamStation.tscn b/Stations/SteamStation.tscn
index 9d4f0bb..31c2854 100644
--- a/Stations/SteamStation.tscn
+++ b/Stations/SteamStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://b7h0rvemrts11" path="res://images/cozy_cafe_assets/interactables/stations/steam/steam2.png" id="3_51845"]
 [ext_resource type="Texture2D" uid="uid://dbvy7bynnkk0d" path="res://images/cozy_cafe_assets/interactables/stations/steam/steam3.png" id="4_137ih"]
 [ext_resource type="PackedScene" uid="uid://cifb3lsvt7bmp" path="res://Minigames/SteamCofee.tscn" id="5_f831l"]
+[ext_resource type="AudioStream" uid="uid://dd1hlt5y8g5b4" path="res://Audio/Stations/Steam/milk_steaming.mp3" id="audio_station"]
 
 [node name="SteamStation" unique_id=146720296 instance=ExtResource("1_whrc2")]
 script = ExtResource("2_81qk6")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to steam", "Press U to upgrade"])
 step = 5
 sprites = Array[Texture2D]([ExtResource("2_mftqo"), ExtResource("3_51845"), ExtResource("4_137ih")])
 minigame_scene = ExtResource("5_f831l")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/TampBeansStation.tscn b/Stations/TampBeansStation.tscn
index 85f8103..48d6a25 100644
--- a/Stations/TampBeansStation.tscn
+++ b/Stations/TampBeansStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://c6mxub1c4dryb" path="res://images/cozy_cafe_assets/interactables/stations/tamp/prep2.png" id="4_lyj62"]
 [ext_resource type="Texture2D" uid="uid://daoyj1qy0h8g3" path="res://images/cozy_cafe_assets/interactables/stations/tamp/prep3.png" id="5_k0yya"]
 [ext_resource type="PackedScene" uid="uid://d20b48v2b702v" path="res://Minigames/TampBeans.tscn" id="5_ly5pn"]
+[ext_resource type="AudioStream" uid="uid://c3bj1edsb51m" path="res://Audio/Stations/press/186389__jeicob22__photoprinting-button-pressing.wav" id="audio_station"]
 
 [node name="TampsStation" unique_id=146720296 instance=ExtResource("1_6i1lb")]
 script = ExtResource("2_go8gx")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to tamp", "Press U to upgrade"])
 step = 3
 sprites = Array[Texture2D]([ExtResource("3_1mytt"), ExtResource("4_lyj62"), ExtResource("5_k0yya")])
 minigame_scene = ExtResource("5_ly5pn")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/ToppingsStation.tscn b/Stations/ToppingsStation.tscn
index 84f959f..2afe641 100644
--- a/Stations/ToppingsStation.tscn
+++ b/Stations/ToppingsStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://c7irvsirdtore" path="res://images/cozy_cafe_assets/interactables/stations/Toppings/toppings2.png" id="4_houif"]
 [ext_resource type="PackedScene" uid="uid://b1yh1l8t10rjp" path="res://Minigames/Toppings.tscn" id="5_2330s"]
 [ext_resource type="Texture2D" uid="uid://tdlqfd7g44y2" path="res://images/cozy_cafe_assets/interactables/stations/Toppings/toppings3.png" id="5_oj0ow"]
+[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="audio_station"]
 
 [node name="ToppingStation" unique_id=146720296 instance=ExtResource("1_k57sn")]
 script = ExtResource("2_k8jfp")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to Add Topping", "Press U to upgrade"])
 step = 7
 sprites = Array[Texture2D]([ExtResource("3_g2yfq"), ExtResource("4_houif"), ExtResource("5_oj0ow")])
 minigame_scene = ExtResource("5_2330s")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/scripts/baseStation.gd b/Stations/scripts/baseStation.gd
index f65d5fa..b5f4a7d 100644
--- a/Stations/scripts/baseStation.gd
+++ b/Stations/scripts/baseStation.gd
@@ -19,6 +19,8 @@ signal ask_upgrade
 
 @export_group("Minigame")
 @export var minigame_scene: PackedScene
+@export_group("Audio")
+@export var station_sound: AudioStream
 var ui_layer: CanvasLayer
 
 # Variables
@@ -91,7 +93,9 @@ func _open_minigame(recipe: Recipe = null, step_index: int = -1) -> void:
 		instance.free()
 		return
 	_minigame.configure_step(recipe, step_index)
-	_minigame.configurePermanentAudio(audioStreamPlayer)
+	if station_sound != null and audioStreamPlayer.stream != station_sound:
+		audioStreamPlayer.stream = station_sound
+	_minigame.configure_audio(audioStreamPlayer)
 	_minigame.completed.connect(_on_minigame_completed,	CONNECT_ONE_SHOT)
 	_minigame.cancelled.connect(_cancel_minigame,CONNECT_ONE_SHOT)
 	_minigame.set_station_level(level + 1)
diff --git a/UI/Radio.tscn b/UI/Radio.tscn
index ea1cead..7b22095 100644
--- a/UI/Radio.tscn
+++ b/UI/Radio.tscn
@@ -102,6 +102,7 @@ script = ExtResource("2_gkr3a")
 tracks = Array[AudioStream]([ExtResource("3_srlmd"), ExtResource("4_alygn"), ExtResource("5_ajrro"), ExtResource("6_ds2hd"), ExtResource("7_nosex"), ExtResource("8_nkk6k"), ExtResource("9_cmaik"), ExtResource("10_1e7g7"), ExtResource("11_2gui5"), ExtResource("12_p7jlh"), ExtResource("13_85uxv"), ExtResource("14_p5mit"), ExtResource("15_p4cno"), ExtResource("16_e2wna"), ExtResource("17_3vlyy"), ExtResource("17_m6gs2"), ExtResource("18_agykp"), ExtResource("19_2l32y"), ExtResource("20_pprbx"), ExtResource("21_fpr8b"), ExtResource("22_l767b"), ExtResource("23_kbeoi"), ExtResource("24_rc7x1"), ExtResource("25_25udg"), ExtResource("26_bi1yp"), ExtResource("27_8xkrn"), ExtResource("28_78yt5"), ExtResource("29_7w4ub"), ExtResource("30_o4cou"), ExtResource("31_orhig"), ExtResource("32_mm6tr"), ExtResource("33_2gqqm"), ExtResource("34_462of"), ExtResource("35_4bvnd"), ExtResource("36_tn4gt"), ExtResource("37_l37kb"), ExtResource("38_ntae2"), ExtResource("39_sfto6"), ExtResource("40_hynjv"), ExtResource("41_2yif2"), ExtResource("42_crk28"), ExtResource("43_mikum"), ExtResource("44_i85ju"), ExtResource("45_id3ne"), ExtResource("46_7a61c"), ExtResource("47_160bu"), ExtResource("48_kbvah"), ExtResource("49_e8dcu"), ExtResource("50_2voki"), ExtResource("51_ksv37"), ExtResource("52_u48qs"), ExtResource("53_sq4g2"), ExtResource("54_paaql"), ExtResource("55_vt2yb"), ExtResource("56_wworr"), ExtResource("57_nu83q"), ExtResource("58_ogwt7"), ExtResource("59_x1ojt"), ExtResource("60_jtodn"), ExtResource("61_w7bf5"), ExtResource("62_fayny"), ExtResource("63_uav3n"), ExtResource("64_0d470"), ExtResource("65_5t0eg"), ExtResource("66_qbncl"), ExtResource("67_dbpt4"), ExtResource("68_alig8"), ExtResource("69_7s0tp"), ExtResource("70_h5f85"), ExtResource("71_05wmp"), ExtResource("72_6rblu"), ExtResource("73_6m2xt"), ExtResource("74_5l25r"), ExtResource("75_etcve"), ExtResource("76_sm23f"), ExtResource("77_bynob"), ExtResource("78_qa6er"), ExtResource("79_qydrl"), ExtResource("80_gqfyq"), ExtResource("81_uev8g"), ExtResource("82_eu2a4"), ExtResource("83_432oq"), ExtResource("84_nyi8b"), ExtResource("85_fl56a"), ExtResource("86_5dgjx"), ExtResource("87_md2v8")])
 
 [node name="AudioStreamPlayer" type="AudioStreamPlayer" parent="." unique_id=418928662]
+bus = &"Music"
 
 [node name="Panel" type="Panel" parent="." unique_id=650206192]
 custom_minimum_size = Vector2(500, 200)
diff --git a/default_bus_layout.tres b/default_bus_layout.tres
new file mode 100644
index 0000000..e820d8e
--- /dev/null
+++ b/default_bus_layout.tres
@@ -0,0 +1,27 @@
+[gd_resource type="AudioBusLayout" format=3]
+
+[resource]
+bus/0/name = &"Master"
+bus/0/solo = false
+bus/0/mute = false
+bus/0/bypass_fx = false
+bus/0/volume_db = 0.0
+bus/0/send = &""
+bus/1/name = &"Music"
+bus/1/solo = false
+bus/1/mute = false
+bus/1/bypass_fx = false
+bus/1/volume_db = 0.0
+bus/1/send = &"Master"
+bus/2/name = &"SFX"
+bus/2/solo = false
+bus/2/mute = false
+bus/2/bypass_fx = false
+bus/2/volume_db = 0.0
+bus/2/send = &"Master"
+bus/3/name = &"Ambience"
+bus/3/solo = false
+bus/3/mute = false
+bus/3/bypass_fx = false
+bus/3/volume_db = 0.0
+bus/3/send = &"Master"
PATCH_AUDIO_B7707E2
  ;;
  states) cat >"$temp" <<'PATCH_STATES_B7707E2'
diff --git a/Entities/scripts/Player.gd b/Entities/scripts/Player.gd
index 2629511..82c13bc 100644
--- a/Entities/scripts/Player.gd
+++ b/Entities/scripts/Player.gd
@@ -10,6 +10,7 @@ enum Direction { UP, DOWN,  LEFT, RIGHT }
 @onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
 
 var interaction_active: bool = false
+var movement_locked: bool = false
 var current_state: State = State.IDLE
 var last_direction: Direction = Direction.DOWN
 
@@ -44,7 +45,7 @@ func update_animation() -> void:
 
 func _physics_process(_delta: float) -> void:
 	
-	if interaction_active:
+	if interaction_active or movement_locked:
 		velocity = Vector2.ZERO
 		return
 		
@@ -60,6 +61,15 @@ func _physics_process(_delta: float) -> void:
 	velocity = direction * speed
 	move_and_slide()
 	
+func set_movement_locked(locked: bool) -> void:
+	movement_locked = locked
+	if locked:
+		velocity = Vector2.ZERO
+		if not interaction_active:
+			current_state = State.IDLE
+			update_animation()
+
+
 func play_interaction() -> void:
 
 	if interaction_active:
diff --git a/Managers/scripts/GameManager.gd b/Managers/scripts/GameManager.gd
index 2f1c670..d276421 100644
--- a/Managers/scripts/GameManager.gd
+++ b/Managers/scripts/GameManager.gd
@@ -3,6 +3,7 @@ class_name GameManager
 extends Node
 
 signal decorating_changed(enabled: bool)
+signal state_changed(state: GameState)
 signal progression_changed(level: int, xp: int, required_xp: int)
 signal level_changed(level: int)
 signal money_changed(amount: int)
@@ -17,7 +18,8 @@ enum GameState {
 	PLAYING,
 	MINIGAME,
 	DECORATING,
-	MENU
+	MENU,
+	DIALOGUE
 }
 
 var recipe_book: RecipeBook
@@ -26,6 +28,7 @@ var order_ui:HudOrders
 var audioManager:RadioUI
 var gameHud:BaseHud
 var current_state: GameState = GameState.PLAYING
+var active_menu: Control
 var money: int = 0
 var level: int = 1
 var xp: int = 0
@@ -58,27 +61,77 @@ func setup(ui_layer: CanvasLayer) -> void:
 	
 	
 
-func _unhandled_input(event: InputEvent) -> void:
-	if event.is_action_pressed("order"):	
-		order_ui.visible = not order_ui.visible
-	if event.is_action_pressed("music"):	
-		audioManager.visible = not audioManager.visible	
+# GameManager owns the global interaction mode; Main distributes it.
+func set_game_state(new_state: GameState) -> void:
+	if current_state == new_state:
+		return
+	var was_decorating := current_state == GameState.DECORATING
+	current_state = new_state
+	var decorating := current_state == GameState.DECORATING
+
+	if current_state != GameState.MENU and is_instance_valid(active_menu):
+		active_menu.hide()
+		active_menu = null
+	if is_instance_valid(furniture_book):
+		furniture_book.visible = decorating
+	if is_instance_valid(order_ui) and current_state not in [GameState.PLAYING, GameState.MINIGAME]:
+		order_ui.hide()
+
+	if was_decorating != decorating:
+		decorating_changed.emit(decorating)
+	state_changed.emit(current_state)
+
+
+func _toggle_menu(menu: Control) -> void:
+	if current_state not in [GameState.PLAYING, GameState.MENU]:
+		return
+	if active_menu == menu and current_state == GameState.MENU:
+		set_game_state(GameState.PLAYING)
+		return
+	if is_instance_valid(active_menu):
+		active_menu.hide()
+	active_menu = menu
+	menu.show()
+	set_game_state(GameState.MENU)
+
+
+# Global keyboard shortcuts must also work while a catalog ItemList has focus.
+# Text entry keeps priority. Mouse clicks remain under GUI input handling.
+func _input(event: InputEvent) -> void:
+	if not is_instance_valid(furniture_book) or not event is InputEventKey or event.is_echo():
+		return
+	var focused := get_viewport().gui_get_focus_owner()
+	if focused is LineEdit and (focused as LineEdit).editable:
+		return
+	if focused is TextEdit and (focused as TextEdit).editable:
+		return
+
+	# Orders are a non-modal overlay and may be inspected during preparation.
+	if event.is_action_pressed("order"):
+		if current_state in [GameState.PLAYING, GameState.MINIGAME]:
+			order_ui.visible = not order_ui.visible
+		get_viewport().set_input_as_handled()
+		return
+
+	if current_state in [GameState.MINIGAME, GameState.DIALOGUE]:
+		return
 
 	if event.is_action_pressed("furniture"):
-		if is_instance_valid(furniture_book):
-			furniture_book.visible = not furniture_book.visible
-			
-			if furniture_book.visible:
-				current_state = GameState.DECORATING
-			else:
-				current_state = GameState.PLAYING
-				
-			decorating_changed.emit(current_state == GameState.DECORATING)
-			
-
-	if event.is_action_pressed("recipe"):
-		if is_instance_valid(recipe_book):
-			recipe_book.visible = not recipe_book.visible
+		if current_state == GameState.PLAYING:
+			set_game_state(GameState.DECORATING)
+		elif current_state == GameState.DECORATING:
+			set_game_state(GameState.PLAYING)
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("recipe"):
+		_toggle_menu(recipe_book)
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("music"):
+		_toggle_menu(audioManager)
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("ui_cancel") and current_state == GameState.MENU:
+		set_game_state(GameState.PLAYING)
+		get_viewport().set_input_as_handled()
+
 
 func try_spend_money(amount: int) -> bool:
 	if amount < 0 or money < amount:
diff --git a/Managers/scripts/StationManager.gd b/Managers/scripts/StationManager.gd
index 09300b4..0bd42bc 100644
--- a/Managers/scripts/StationManager.gd
+++ b/Managers/scripts/StationManager.gd
@@ -22,6 +22,7 @@ var cleanStation:CleanStation
 var active_station: BaseStation
 var station_container: Node2D
 var minigame_active: bool = false
+var interactions_enabled: bool = true
 
 func setup(canvas: CanvasLayer) -> void:
 	ui_layer = canvas
@@ -33,7 +34,7 @@ func setup(canvas: CanvasLayer) -> void:
 
 
 func _verify_upgradable(station: BaseStation) -> void:
-	if not station.can_upgrade():
+	if not interactions_enabled or minigame_active or not station.can_upgrade():
 		return
 
 	upgrade_attempt.emit(
@@ -124,7 +125,7 @@ func can_use_station(station: BaseStation) -> bool:
 	return steps[step_index] == station.step
 
 func _minigame_handdler(station: BaseStation) -> void:
-	if minigame_active:
+	if not interactions_enabled or minigame_active:
 		return
 
 	if not can_use_station(station):
diff --git a/Managers/scripts/sceneManager.gd b/Managers/scripts/sceneManager.gd
index d2c0319..d88c222 100644
--- a/Managers/scripts/sceneManager.gd
+++ b/Managers/scripts/sceneManager.gd
@@ -5,6 +5,7 @@ signal room_changed(room: Room)
 signal room_changing
 
 var transitioning: bool = false
+var transitions_enabled: bool = true
 var world: Node2D
 var player: Node2D
 var scene: Room
@@ -18,13 +19,17 @@ func setup(container: Node2D, player_node: Node2D) -> void:
 	change_world(initial_room)
 
 func change_world(destination: PackedScene) -> void:
-	if transitioning or destination == null:
+	if transitioning or not transitions_enabled or destination == null:
 		return
 
 	transitioning = true
 	_load_room.call_deferred(destination)
 
 func _load_room(destination: PackedScene) -> void:
+	# A menu may have opened between the request and its deferred execution.
+	if is_instance_valid(scene) and not transitions_enabled:
+		transitioning = false
+		return
 	var key = destination.resource_path
 	if key.is_empty():
 		key = str(destination.get_instance_id())
diff --git a/UI/Order.tscn b/UI/Order.tscn
index dbb183d..4c688ad 100644
--- a/UI/Order.tscn
+++ b/UI/Order.tscn
@@ -9,6 +9,7 @@ anchor_right = 1.0
 anchor_bottom = 1.0
 grow_horizontal = 2
 grow_vertical = 2
+mouse_filter = 2
 script = ExtResource("1_2xh6i")
 
 [node name="Panel" type="Panel" parent="." unique_id=475189899]
diff --git a/UI/Radio.tscn b/UI/Radio.tscn
index 7b22095..fef0e01 100644
--- a/UI/Radio.tscn
+++ b/UI/Radio.tscn
@@ -98,6 +98,7 @@ anchor_right = 1.0
 anchor_bottom = 1.0
 grow_horizontal = 2
 grow_vertical = 2
+mouse_filter = 2
 script = ExtResource("2_gkr3a")
 tracks = Array[AudioStream]([ExtResource("3_srlmd"), ExtResource("4_alygn"), ExtResource("5_ajrro"), ExtResource("6_ds2hd"), ExtResource("7_nosex"), ExtResource("8_nkk6k"), ExtResource("9_cmaik"), ExtResource("10_1e7g7"), ExtResource("11_2gui5"), ExtResource("12_p7jlh"), ExtResource("13_85uxv"), ExtResource("14_p5mit"), ExtResource("15_p4cno"), ExtResource("16_e2wna"), ExtResource("17_3vlyy"), ExtResource("17_m6gs2"), ExtResource("18_agykp"), ExtResource("19_2l32y"), ExtResource("20_pprbx"), ExtResource("21_fpr8b"), ExtResource("22_l767b"), ExtResource("23_kbeoi"), ExtResource("24_rc7x1"), ExtResource("25_25udg"), ExtResource("26_bi1yp"), ExtResource("27_8xkrn"), ExtResource("28_78yt5"), ExtResource("29_7w4ub"), ExtResource("30_o4cou"), ExtResource("31_orhig"), ExtResource("32_mm6tr"), ExtResource("33_2gqqm"), ExtResource("34_462of"), ExtResource("35_4bvnd"), ExtResource("36_tn4gt"), ExtResource("37_l37kb"), ExtResource("38_ntae2"), ExtResource("39_sfto6"), ExtResource("40_hynjv"), ExtResource("41_2yif2"), ExtResource("42_crk28"), ExtResource("43_mikum"), ExtResource("44_i85ju"), ExtResource("45_id3ne"), ExtResource("46_7a61c"), ExtResource("47_160bu"), ExtResource("48_kbvah"), ExtResource("49_e8dcu"), ExtResource("50_2voki"), ExtResource("51_ksv37"), ExtResource("52_u48qs"), ExtResource("53_sq4g2"), ExtResource("54_paaql"), ExtResource("55_vt2yb"), ExtResource("56_wworr"), ExtResource("57_nu83q"), ExtResource("58_ogwt7"), ExtResource("59_x1ojt"), ExtResource("60_jtodn"), ExtResource("61_w7bf5"), ExtResource("62_fayny"), ExtResource("63_uav3n"), ExtResource("64_0d470"), ExtResource("65_5t0eg"), ExtResource("66_qbncl"), ExtResource("67_dbpt4"), ExtResource("68_alig8"), ExtResource("69_7s0tp"), ExtResource("70_h5f85"), ExtResource("71_05wmp"), ExtResource("72_6rblu"), ExtResource("73_6m2xt"), ExtResource("74_5l25r"), ExtResource("75_etcve"), ExtResource("76_sm23f"), ExtResource("77_bynob"), ExtResource("78_qa6er"), ExtResource("79_qydrl"), ExtResource("80_gqfyq"), ExtResource("81_uev8g"), ExtResource("82_eu2a4"), ExtResource("83_432oq"), ExtResource("84_nyi8b"), ExtResource("85_fl56a"), ExtResource("86_5dgjx"), ExtResource("87_md2v8")])
 
diff --git a/UI/Recipe.tscn b/UI/Recipe.tscn
index d5c5f05..9777da3 100644
--- a/UI/Recipe.tscn
+++ b/UI/Recipe.tscn
@@ -43,6 +43,7 @@ anchor_right = 1.0
 anchor_bottom = 1.0
 grow_horizontal = 2
 grow_vertical = 2
+mouse_filter = 2
 script = ExtResource("1_qungj")
 recipes = Array[ExtResource("2_vblun")]([ExtResource("3_gjhyu"), ExtResource("4_nwpyl"), ExtResource("5_onnvu"), ExtResource("6_o063k"), ExtResource("7_bq6fb"), ExtResource("8_q53a5"), ExtResource("9_r6am3"), ExtResource("10_sni4p"), ExtResource("11_hd0ag"), ExtResource("12_pgepg"), ExtResource("13_vojmb"), ExtResource("14_mscru"), ExtResource("15_unlih"), ExtResource("16_7qrvl"), ExtResource("17_3ijwa"), ExtResource("18_lu7ir"), ExtResource("19_xqdaj"), ExtResource("20_uiy46"), ExtResource("21_4a2lx"), ExtResource("22_rrmia"), ExtResource("23_4bko2"), ExtResource("24_yk8p3")])
 
@@ -112,6 +113,7 @@ stretch_mode = 5
 
 [node name="TextEdit" type="TextEdit" parent="Panel/MarginContainer/HBoxContainer/VBoxContainer2/main" unique_id=866234917]
 unique_name_in_owner = true
+editable = false
 layout_mode = 2
 size_flags_horizontal = 3
 theme_override_styles/normal = SubResource("StyleBoxFlat_gjhyu")
diff --git a/main.gd b/main.gd
index 9aeb7ad..74860b5 100644
--- a/main.gd
+++ b/main.gd
@@ -51,8 +51,8 @@ func _ready() -> void:
 	#spawn entities
 	if is_instance_valid(entity_manager):
 		entity_manager.spawn_entity(entities, Vector2(300, 300),EntityManager.EntityType.PLAYER)
-		station_manager.interaction_started.connect(entity_manager.player.play_interaction)
-		station_manager.interaction_finished.connect(entity_manager.player.finish_interaction)
+		station_manager.interaction_started.connect(_on_minigame_started)
+		station_manager.interaction_finished.connect(_on_minigame_finished)
 		entity_manager.setup(entities, Vector2(300, 300))
 
 	
@@ -62,6 +62,7 @@ func _ready() -> void:
 	
 	#signals
 	game_manager.decorating_changed.connect(furniture_manager.set_editing_enabled)
+	game_manager.state_changed.connect(_on_game_state_changed)
 	station_manager.step_completed.connect(order_manager.complete_step)
 	station_manager.preparation_finished.connect(order_manager.finish_order)
 	entity_manager.customer_created.connect(_on_customer_created)
@@ -133,10 +134,31 @@ func _on_room_changing() -> void:
 	entity_manager.suspend_room()
 	
 func _on_upgrade_attempt(station: BaseStation, price: int) -> void:
-	if not station.can_upgrade():
+	if game_manager.current_state != GameManager.GameState.PLAYING or not station.can_upgrade():
 		return
 
+	# Consume this world action once, even if station hitboxes overlap.
+	get_viewport().set_input_as_handled()
 	if game_manager.try_spend_money(price):
 		station.upgrade()
 	else:
 		print("Not enough money")
+
+
+func _on_game_state_changed(state: GameManager.GameState) -> void:
+	var playing := state == GameManager.GameState.PLAYING
+	var can_move := state in [GameManager.GameState.PLAYING, GameManager.GameState.DECORATING]
+	entity_manager.player.set_movement_locked(not can_move)
+	station_manager.interactions_enabled = playing
+	scene_manager.transitions_enabled = playing
+
+
+func _on_minigame_started() -> void:
+	entity_manager.player.play_interaction()
+	game_manager.set_game_state(GameManager.GameState.MINIGAME)
+
+
+func _on_minigame_finished() -> void:
+	entity_manager.player.finish_interaction()
+	if game_manager.current_state == GameManager.GameState.MINIGAME:
+		game_manager.set_game_state(GameManager.GameState.PLAYING)
PATCH_STATES_B7707E2
  ;;
  furniture) cat >"$temp" <<'PATCH_FURNITURE_B7707E2'
diff --git a/Entities/Furniture.tscn b/Entities/Furniture.tscn
index d76fe7e..34c9020 100644
--- a/Entities/Furniture.tscn
+++ b/Entities/Furniture.tscn
@@ -65,8 +65,8 @@ text = "size"
 unique_name_in_owner = true
 layout_mode = 2
 size_flags_horizontal = 3
-min_value = 0.7
-max_value = 1.5
+min_value = 0.2
+max_value = 3.0
 step = 0.1
 value = 1.0
 
diff --git a/Entities/scripts/Furniture.gd b/Entities/scripts/Furniture.gd
index 6d3b1f4..300c1af 100644
--- a/Entities/scripts/Furniture.gd
+++ b/Entities/scripts/Furniture.gd
@@ -22,6 +22,8 @@ var _nearby_bodies: Array[Node2D] = []
 @onready var flipH: Button = %FlipH
 @onready var flipV: Button = %FlipV
 @onready var control:Control = $Control
+@onready var scale_slider: HSlider = %Scale
+@onready var _base_control_scale: Vector2 = control.scale
 @onready var confirmar:Button = %ConfirmarPlacement
 @onready var remover:Button = %RemoverPlacement
 @onready var hitbox = %InteractionZone
@@ -32,7 +34,9 @@ var _nearby_bodies: Array[Node2D] = []
 func _ready() -> void:
 	if not controlVisible:
 		_hideControl()
-	sprite.texture = sprite_ui
+	if sprite_ui != null:
+		sprite.texture = sprite_ui
+	sync_editor_controls()
 
 
 # Public methods
@@ -42,6 +46,16 @@ func move_to(pos: Vector2) -> void:
 func scale_item(x:float) -> void:
 	var new_scale = clampf(x, MIN_SCALE, MAX_SCALE)
 	self.scale = Vector2.ONE * new_scale
+	sync_editor_controls()
+
+
+func sync_editor_controls() -> void:
+	# Keep controls readable without affecting the world sprite or hitboxes.
+	control.scale = Vector2(
+		_base_control_scale.x / maxf(absf(scale.x), 0.001),
+		_base_control_scale.y / maxf(absf(scale.y), 0.001)
+	)
+	scale_slider.set_value_no_signal(absf(scale.x))
 
 func flip_horizontally() -> void:
 	sprite.flip_h = not sprite.flip_h
@@ -50,11 +64,15 @@ func flip_vertically() -> void:
 	sprite.flip_v = not sprite.flip_v
 
 func set_sprite(texture: Texture2D) -> void:
+	sprite_ui = texture
 	sprite.texture = texture
 	setHitboxesSize()
 
 func setHitboxesSize():
-	var size = sprite.get_rect().size * sprite.scale.abs()
+	if sprite.texture == null:
+		return
+	var rect := sprite.get_rect()
+	var size := rect.size * sprite.scale.abs()
 
 	for node in [collisionShapeinteracion, collisionShapeHurbox]:
 		var shape = RectangleShape2D.new()
@@ -62,6 +80,7 @@ func setHitboxesSize():
 
 		node.shape = shape
 		node.scale = Vector2.ONE
+		node.position = node.get_parent().to_local(sprite.to_global(rect.get_center()))
 	
 # Signal callbacks
 func _on_hit_box_body_entered(body: Node2D) -> void:
@@ -91,7 +110,6 @@ func _on_placement_pressed() -> void:
 	_hideControl()
 
 func _on_confirmar_placement_pressed() -> void:
-	_hideControl()
 	PlacementConfirmed.emit()
 
 
diff --git a/Managers/scripts/FurnitureManager.gd b/Managers/scripts/FurnitureManager.gd
index e922e19..c4d9453 100644
--- a/Managers/scripts/FurnitureManager.gd
+++ b/Managers/scripts/FurnitureManager.gd
@@ -1,164 +1,296 @@
-#seleção, colocação, remoção e validação	Construção dos menus
+# Selection, placement and removal. The room remains the owner of its furniture.
 class_name FurnitureManager
 extends Node
 
-# Exports
+enum PlacementState { NONE, PLACING_NEW, SELECTED, MOVING_EXISTING }
+
 @export var furniture_scene: PackedScene
+@export var prevent_overlaps: bool = true
+@export_flags_2d_physics var placement_collision_mask: int = 1
 const FURNITURE_SCENE = preload("res://Entities/Furniture.tscn")
 
-# References
 var furniture_book: FurnitureBook
-var furniture_container: Node2D # local na cena principal onde ancoramos as furnitures
+var furniture_container: Node2D
 var selected_furniture: Furniture
 var editing_enabled: bool = false
-var new_preview: bool = false
+var placement_state: PlacementState = PlacementState.NONE
+
+var _original_transform: Transform2D
+var _original_flip_h: bool
+var _original_flip_v: bool
+var _original_color: Color
+var _original_z: int
+var _original_collision_disabled: bool
+var _original_pickable: bool
+var _confirm_requested: bool = false
+var _confirm_position: Vector2
+var _last_pick_frame: int = -1
+
 
+func _is_placing() -> bool:
+	return placement_state in [PlacementState.PLACING_NEW, PlacementState.MOVING_EXISTING]
 
-# Lifecycle methods
-#move o item pelo mapa para o placement
-func _process(_delta: float) -> void:
-	if not editing_enabled or not new_preview or not is_instance_valid(selected_furniture):
+
+# The physics space is queried here, not from GUI callbacks.
+func _physics_process(_delta: float) -> void:
+	if not editing_enabled or not _is_placing() or not is_instance_valid(selected_furniture):
 		return
-	if get_viewport().gui_get_hovered_control() != null:
+
+	if _confirm_requested:
+		selected_furniture.move_to(_confirm_position)
+	elif get_viewport().gui_get_hovered_control() == null:
+		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+
+	var valid := _can_place(selected_furniture)
+	_update_preview_color(valid)
+
+	if _confirm_requested:
+		_confirm_requested = false
+		if valid:
+			_finish_selection()
+
+
+# Editing shortcuts also work when the catalog has keyboard focus.
+func _input(event: InputEvent) -> void:
+	if not editing_enabled or not is_instance_valid(selected_furniture) or not event is InputEventKey or event.is_echo():
 		return
-	selected_furniture.move_to(selected_furniture.get_global_mouse_position())
 
+	if event.is_action_pressed("move_furniture") and placement_state == PlacementState.SELECTED:
+		move_selected()
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("ui_cancel"):
+		_end_selection()
+		get_viewport().set_input_as_handled()
+
+
+# GUI controls get the first chance to consume pointer clicks.
 func _unhandled_input(event: InputEvent) -> void:
 	if not editing_enabled or not is_instance_valid(selected_furniture):
 		return
-
+	if get_viewport().gui_get_hovered_control() != null:
+		return
 	if event is InputEventMouseButton and event.pressed:
-		match event.button_index:
-			MOUSE_BUTTON_LEFT:
-				selected_furniture.move_to(selected_furniture.get_global_mouse_position())
-				place_selected()
-				get_viewport().set_input_as_handled()
+		if event.button_index == MOUSE_BUTTON_LEFT and _is_placing():
+			_confirm_position = selected_furniture.get_global_mouse_position()
+			_confirm_requested = true
+			get_viewport().set_input_as_handled()
+		elif event.button_index == MOUSE_BUTTON_RIGHT:
+			_end_selection()
+			get_viewport().set_input_as_handled()
 
-			MOUSE_BUTTON_RIGHT:
-				remove_selected()
-				get_viewport().set_input_as_handled()
 
-# Public methods
 func setup(book: FurnitureBook) -> void:
 	furniture_book = book
-	furniture_book.item_selected.connect(on_furniture_selected)
+	if not furniture_book.item_selected.is_connected(on_furniture_selected):
+		furniture_book.item_selected.connect(on_furniture_selected)
 
 
 func suspend_room() -> void:
 	_end_selection()
 	furniture_container = null
 
-func register_room(room: Room) -> void:
-	selected_furniture = null
-
-	furniture_container = room.get_node_or_null("MovableFurniture")
 
+func register_room(room: Room) -> void:
+	_end_selection()
+	furniture_container = room.get_node_or_null("MovableFurniture") as Node2D
 	if furniture_container == null:
 		return
-
 	for child in furniture_container.get_children():
 		if child is Furniture:
 			register_furniture(child)
 
+
 func on_furniture_selected(img: Texture2D) -> void:
-	if not editing_enabled or not is_instance_valid(furniture_container):
+	if not editing_enabled or img == null or not is_instance_valid(furniture_container):
 		return
 
-	# Catalog clicks replace only an unplaced preview, not existing decor.
-	if is_instance_valid(selected_furniture) and not new_preview:
-		place_selected()
-	if not is_instance_valid(selected_furniture):
-		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture
-		furniture_container.add_child(selected_furniture)
-		register_furniture(selected_furniture)
-		new_preview = true
-		selected_furniture.modulate.a = 0.5
-		selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
-		selected_furniture.hitbox.input_pickable = false
-		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+	# Reuse a new, unplaced preview; never change the sprite of existing decor.
+	if placement_state == PlacementState.PLACING_NEW and is_instance_valid(selected_furniture):
+		selected_furniture.set_sprite(img)
+		_confirm_requested = false
+		return
+
+	_end_selection()
+	var packed := furniture_scene if furniture_scene != null else FURNITURE_SCENE
+	var instance := packed.instantiate()
+	var furniture := instance as Furniture
+	if furniture == null:
+		instance.free()
+		return
+	furniture_container.add_child(furniture)
+	register_furniture(furniture)
+	furniture.set_sprite(img)
+	furniture.move_to(furniture.get_global_mouse_position())
+	_remember_selection(furniture)
+	placement_state = PlacementState.PLACING_NEW
+	_begin_preview()
 
-	selected_furniture.set_sprite(img)
 
 func rotate_selected() -> void:
-	if is_instance_valid(selected_furniture):
+	if editing_enabled and is_instance_valid(selected_furniture):
 		selected_furniture.flip_horizontally()
 
+
 func enlarge_selected(val: float) -> void:
-	if is_instance_valid(selected_furniture):
+	if editing_enabled and is_instance_valid(selected_furniture):
 		selected_furniture.scale_item(val)
-	
+
+
 func register_furniture(furniture: Furniture) -> void:
 	furniture.hitbox.input_pickable = true
-
 	var callback = _on_furniture_clicked.bind(furniture)
-
 	if not furniture.hitbox.input_event.is_connected(callback):
 		furniture.hitbox.input_event.connect(callback)
-	
 	var removal_callback = removeFurniture.bind(furniture)
 	if not furniture.RequestRemoval.is_connected(removal_callback):
 		furniture.RequestRemoval.connect(removal_callback)
-
 	var placement_callback = _on_placement_confirmed.bind(furniture)
 	if not furniture.PlacementConfirmed.is_connected(placement_callback):
 		furniture.PlacementConfirmed.connect(placement_callback)
 
+
+func _remember_selection(furniture: Furniture) -> void:
+	selected_furniture = furniture
+	_original_transform = furniture.global_transform
+	_original_flip_h = furniture.sprite.flip_h
+	_original_flip_v = furniture.sprite.flip_v
+	_original_color = furniture.sprite.self_modulate
+	_original_z = furniture.z_index
+	_original_collision_disabled = furniture.collisionShapeHurbox.disabled
+	_original_pickable = furniture.hitbox.input_pickable
+	_confirm_requested = false
+
+
 func select_furniture(furniture: Furniture) -> void:
-	if not editing_enabled:
+	if not editing_enabled or _is_placing() or not is_instance_valid(furniture):
 		return
-	selected_furniture = furniture
-	new_preview = false
-	selected_furniture.modulate.a = 0.5
-	selected_furniture.control.show()
+	if selected_furniture == furniture:
+		return
+	_end_selection()
+	_remember_selection(furniture)
+	placement_state = PlacementState.SELECTED
+	furniture.sprite.self_modulate = _original_color * Color(1.0, 1.0, 1.0, 0.80)
+	furniture.sync_editor_controls()
+	furniture.control.show()
+
+
+func move_selected() -> void:
+	if placement_state != PlacementState.SELECTED or not is_instance_valid(selected_furniture):
+		return
+	placement_state = PlacementState.MOVING_EXISTING
+	_begin_preview()
+
+
+func _begin_preview() -> void:
+	selected_furniture.control.hide()
+	selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
+	selected_furniture.hitbox.input_pickable = false
+	selected_furniture.z_index = clampi(_original_z + 50, -4096, 4096)
+	_update_preview_color(true)
+
+
+func _update_preview_color(valid: bool) -> void:
+	var tint := Color(0.82, 1.0, 0.84, 0.65) if valid else Color(1.0, 0.4, 0.4, 0.65)
+	selected_furniture.sprite.self_modulate = _original_color * tint
+
+
+func _can_place(furniture: Furniture) -> bool:
+	if not prevent_overlaps or placement_collision_mask == 0 or _original_collision_disabled:
+		return true
+
+	var collision: CollisionShape2D = furniture.collisionShapeHurbox
+	if collision.shape == null:
+		return true
+
+	var query := PhysicsShapeQueryParameters2D.new()
+	query.shape = collision.shape
+	query.transform = collision.global_transform
+	query.collision_mask = placement_collision_mask
+	query.collide_with_bodies = true
+	query.collide_with_areas = false
+	query.exclude = [furniture.get_rid()]
+
+	return furniture.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
+
 
 func remove_selected() -> void:
 	if is_instance_valid(selected_furniture):
 		removeFurniture(selected_furniture)
 
+
 func place_selected() -> void:
 	if not is_instance_valid(selected_furniture):
 		return
-	selected_furniture.modulate.a = 1.0
+	if _is_placing():
+		# Confirm at the last preview position; physics validates before commit.
+		_confirm_position = selected_furniture.global_position
+		_confirm_requested = true
+	else:
+		_finish_selection()
+
+
+func _restore_appearance() -> void:
+	selected_furniture.sprite.self_modulate = _original_color
+	selected_furniture.z_index = _original_z
 	selected_furniture.control.hide()
-	if new_preview:
-		selected_furniture.collisionShapeHurbox.set_deferred("disabled", false)
-		selected_furniture.hitbox.input_pickable = true
+	selected_furniture.collisionShapeHurbox.set_deferred("disabled", _original_collision_disabled)
+	selected_furniture.hitbox.input_pickable = _original_pickable
+
+
+func _finish_selection() -> void:
+	if is_instance_valid(selected_furniture):
+		_restore_appearance()
 	selected_furniture = null
-	new_preview = false
+	placement_state = PlacementState.NONE
+	_confirm_requested = false
+
 
+# Cancel never deletes a previously placed piece. Restore all edits since selection.
 func _end_selection() -> void:
-	if new_preview and is_instance_valid(selected_furniture):
-		selected_furniture.queue_free()
-		selected_furniture = null
-		new_preview = false
-	else:
-		place_selected()
+	if is_instance_valid(selected_furniture):
+		if placement_state == PlacementState.PLACING_NEW:
+			selected_furniture.queue_free()
+		elif placement_state in [PlacementState.SELECTED, PlacementState.MOVING_EXISTING]:
+			selected_furniture.global_transform = _original_transform
+			selected_furniture.sprite.flip_h = _original_flip_h
+			selected_furniture.sprite.flip_v = _original_flip_v
+			selected_furniture.sync_editor_controls()
+			_restore_appearance()
+	selected_furniture = null
+	placement_state = PlacementState.NONE
+	_confirm_requested = false
+
 
 func set_editing_enabled(enabled: bool) -> void:
 	if not enabled:
 		_end_selection()
 	editing_enabled = enabled
 
+
+# Existing furniture can only be deleted deliberately via its Remove button.
 func removeFurniture(furniture: Furniture) -> void:
 	if not editing_enabled or not is_instance_valid(furniture):
 		return
 	if selected_furniture == furniture:
 		selected_furniture = null
-		new_preview = false
+		placement_state = PlacementState.NONE
+		_confirm_requested = false
 	furniture.queue_free()
 
+
 func _on_placement_confirmed(furniture: Furniture) -> void:
 	if editing_enabled and selected_furniture == furniture:
 		place_selected()
 
-func _on_furniture_clicked(	_viewport: Node,event: InputEvent,	_shape_idx: int,	furniture: Furniture) -> void:
-	if not editing_enabled or is_instance_valid(selected_furniture):
-		return
 
-	if event is InputEventMouseButton and event.pressed:
-		match event.button_index:
-			MOUSE_BUTTON_LEFT:
-				select_furniture(furniture)
-
-			MOUSE_BUTTON_RIGHT:
-				removeFurniture(furniture)
+func _on_furniture_clicked(_viewport: Node, event: InputEvent, _shape_idx: int, furniture: Furniture) -> void:
+	if not editing_enabled or _is_placing():
+		return
+	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
+		# Multiple overlapping areas can receive the same picking event.
+		var frame := Engine.get_physics_frames()
+		if frame == _last_pick_frame:
+			return
+		_last_pick_frame = frame
+		select_furniture(furniture)
+		get_viewport().set_input_as_handled()
diff --git a/UI/Furniture.tscn b/UI/Furniture.tscn
index d8bad59..083d504 100644
--- a/UI/Furniture.tscn
+++ b/UI/Furniture.tscn
@@ -32,7 +32,9 @@ theme_override_styles/panel = SubResource("StyleBoxFlat_tegjx")
 
 [node name="TabContainer" type="TabContainer" parent="Panel" unique_id=297908210]
 unique_name_in_owner = true
-custom_minimum_size = Vector2(500, 500)
-layout_mode = 0
-offset_right = 8.0
-offset_bottom = 40.0
+layout_mode = 1
+anchors_preset = 15
+anchor_right = 1.0
+anchor_bottom = 1.0
+grow_horizontal = 2
+grow_vertical = 2
diff --git a/UI/scripts/FurnitureBook.gd b/UI/scripts/FurnitureBook.gd
index 4e6fa34..11dc4ae 100644
--- a/UI/scripts/FurnitureBook.gd
+++ b/UI/scripts/FurnitureBook.gd
@@ -35,8 +35,11 @@ func create_category(category_name: String,	textures: Array[Texture2D]) -> void:
 		return
 
 	var lista = ItemList.new()
-	lista.auto_height = true
-	lista.auto_width = true
+	# Keep the tab within the existing panel; long categories scroll.
+	lista.auto_height = false
+	lista.auto_width = false
+	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
+	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
 	lista.max_columns = 4
 	lista.fixed_icon_size = Vector2i(96, 96)
 
diff --git a/project.godot b/project.godot
index 4815801..ab71523 100644
--- a/project.godot
+++ b/project.godot
@@ -93,6 +93,12 @@ music={
 ]
 }
 
+move_furniture={
+"deadzone": 0.2,
+"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":71,"key_label":0,"unicode":103,"location":0,"echo":false,"script":null)
+]
+}
+
 [physics]
 
 3d/physics_engine="Jolt Physics"
PATCH_FURNITURE_B7707E2
  ;;
  all) cat >"$temp" <<'PATCH_ALL_B7707E2'
diff --git a/Entities/Furniture.tscn b/Entities/Furniture.tscn
index d76fe7e..34c9020 100644
--- a/Entities/Furniture.tscn
+++ b/Entities/Furniture.tscn
@@ -65,8 +65,8 @@ text = "size"
 unique_name_in_owner = true
 layout_mode = 2
 size_flags_horizontal = 3
-min_value = 0.7
-max_value = 1.5
+min_value = 0.2
+max_value = 3.0
 step = 0.1
 value = 1.0
 
diff --git a/Entities/scripts/Furniture.gd b/Entities/scripts/Furniture.gd
index 6d3b1f4..300c1af 100644
--- a/Entities/scripts/Furniture.gd
+++ b/Entities/scripts/Furniture.gd
@@ -22,6 +22,8 @@ var _nearby_bodies: Array[Node2D] = []
 @onready var flipH: Button = %FlipH
 @onready var flipV: Button = %FlipV
 @onready var control:Control = $Control
+@onready var scale_slider: HSlider = %Scale
+@onready var _base_control_scale: Vector2 = control.scale
 @onready var confirmar:Button = %ConfirmarPlacement
 @onready var remover:Button = %RemoverPlacement
 @onready var hitbox = %InteractionZone
@@ -32,7 +34,9 @@ var _nearby_bodies: Array[Node2D] = []
 func _ready() -> void:
 	if not controlVisible:
 		_hideControl()
-	sprite.texture = sprite_ui
+	if sprite_ui != null:
+		sprite.texture = sprite_ui
+	sync_editor_controls()
 
 
 # Public methods
@@ -42,6 +46,16 @@ func move_to(pos: Vector2) -> void:
 func scale_item(x:float) -> void:
 	var new_scale = clampf(x, MIN_SCALE, MAX_SCALE)
 	self.scale = Vector2.ONE * new_scale
+	sync_editor_controls()
+
+
+func sync_editor_controls() -> void:
+	# Keep controls readable without affecting the world sprite or hitboxes.
+	control.scale = Vector2(
+		_base_control_scale.x / maxf(absf(scale.x), 0.001),
+		_base_control_scale.y / maxf(absf(scale.y), 0.001)
+	)
+	scale_slider.set_value_no_signal(absf(scale.x))
 
 func flip_horizontally() -> void:
 	sprite.flip_h = not sprite.flip_h
@@ -50,11 +64,15 @@ func flip_vertically() -> void:
 	sprite.flip_v = not sprite.flip_v
 
 func set_sprite(texture: Texture2D) -> void:
+	sprite_ui = texture
 	sprite.texture = texture
 	setHitboxesSize()
 
 func setHitboxesSize():
-	var size = sprite.get_rect().size * sprite.scale.abs()
+	if sprite.texture == null:
+		return
+	var rect := sprite.get_rect()
+	var size := rect.size * sprite.scale.abs()
 
 	for node in [collisionShapeinteracion, collisionShapeHurbox]:
 		var shape = RectangleShape2D.new()
@@ -62,6 +80,7 @@ func setHitboxesSize():
 
 		node.shape = shape
 		node.scale = Vector2.ONE
+		node.position = node.get_parent().to_local(sprite.to_global(rect.get_center()))
 	
 # Signal callbacks
 func _on_hit_box_body_entered(body: Node2D) -> void:
@@ -91,7 +110,6 @@ func _on_placement_pressed() -> void:
 	_hideControl()
 
 func _on_confirmar_placement_pressed() -> void:
-	_hideControl()
 	PlacementConfirmed.emit()
 
 
diff --git a/Entities/scripts/Player.gd b/Entities/scripts/Player.gd
index 2629511..82c13bc 100644
--- a/Entities/scripts/Player.gd
+++ b/Entities/scripts/Player.gd
@@ -10,6 +10,7 @@ enum Direction { UP, DOWN,  LEFT, RIGHT }
 @onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
 
 var interaction_active: bool = false
+var movement_locked: bool = false
 var current_state: State = State.IDLE
 var last_direction: Direction = Direction.DOWN
 
@@ -44,7 +45,7 @@ func update_animation() -> void:
 
 func _physics_process(_delta: float) -> void:
 	
-	if interaction_active:
+	if interaction_active or movement_locked:
 		velocity = Vector2.ZERO
 		return
 		
@@ -60,6 +61,15 @@ func _physics_process(_delta: float) -> void:
 	velocity = direction * speed
 	move_and_slide()
 	
+func set_movement_locked(locked: bool) -> void:
+	movement_locked = locked
+	if locked:
+		velocity = Vector2.ZERO
+		if not interaction_active:
+			current_state = State.IDLE
+			update_animation()
+
+
 func play_interaction() -> void:
 
 	if interaction_active:
diff --git a/Managers/scripts/FurnitureManager.gd b/Managers/scripts/FurnitureManager.gd
index e922e19..c4d9453 100644
--- a/Managers/scripts/FurnitureManager.gd
+++ b/Managers/scripts/FurnitureManager.gd
@@ -1,164 +1,296 @@
-#seleção, colocação, remoção e validação	Construção dos menus
+# Selection, placement and removal. The room remains the owner of its furniture.
 class_name FurnitureManager
 extends Node
 
-# Exports
+enum PlacementState { NONE, PLACING_NEW, SELECTED, MOVING_EXISTING }
+
 @export var furniture_scene: PackedScene
+@export var prevent_overlaps: bool = true
+@export_flags_2d_physics var placement_collision_mask: int = 1
 const FURNITURE_SCENE = preload("res://Entities/Furniture.tscn")
 
-# References
 var furniture_book: FurnitureBook
-var furniture_container: Node2D # local na cena principal onde ancoramos as furnitures
+var furniture_container: Node2D
 var selected_furniture: Furniture
 var editing_enabled: bool = false
-var new_preview: bool = false
+var placement_state: PlacementState = PlacementState.NONE
+
+var _original_transform: Transform2D
+var _original_flip_h: bool
+var _original_flip_v: bool
+var _original_color: Color
+var _original_z: int
+var _original_collision_disabled: bool
+var _original_pickable: bool
+var _confirm_requested: bool = false
+var _confirm_position: Vector2
+var _last_pick_frame: int = -1
+
 
+func _is_placing() -> bool:
+	return placement_state in [PlacementState.PLACING_NEW, PlacementState.MOVING_EXISTING]
 
-# Lifecycle methods
-#move o item pelo mapa para o placement
-func _process(_delta: float) -> void:
-	if not editing_enabled or not new_preview or not is_instance_valid(selected_furniture):
+
+# The physics space is queried here, not from GUI callbacks.
+func _physics_process(_delta: float) -> void:
+	if not editing_enabled or not _is_placing() or not is_instance_valid(selected_furniture):
 		return
-	if get_viewport().gui_get_hovered_control() != null:
+
+	if _confirm_requested:
+		selected_furniture.move_to(_confirm_position)
+	elif get_viewport().gui_get_hovered_control() == null:
+		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+
+	var valid := _can_place(selected_furniture)
+	_update_preview_color(valid)
+
+	if _confirm_requested:
+		_confirm_requested = false
+		if valid:
+			_finish_selection()
+
+
+# Editing shortcuts also work when the catalog has keyboard focus.
+func _input(event: InputEvent) -> void:
+	if not editing_enabled or not is_instance_valid(selected_furniture) or not event is InputEventKey or event.is_echo():
 		return
-	selected_furniture.move_to(selected_furniture.get_global_mouse_position())
 
+	if event.is_action_pressed("move_furniture") and placement_state == PlacementState.SELECTED:
+		move_selected()
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("ui_cancel"):
+		_end_selection()
+		get_viewport().set_input_as_handled()
+
+
+# GUI controls get the first chance to consume pointer clicks.
 func _unhandled_input(event: InputEvent) -> void:
 	if not editing_enabled or not is_instance_valid(selected_furniture):
 		return
-
+	if get_viewport().gui_get_hovered_control() != null:
+		return
 	if event is InputEventMouseButton and event.pressed:
-		match event.button_index:
-			MOUSE_BUTTON_LEFT:
-				selected_furniture.move_to(selected_furniture.get_global_mouse_position())
-				place_selected()
-				get_viewport().set_input_as_handled()
+		if event.button_index == MOUSE_BUTTON_LEFT and _is_placing():
+			_confirm_position = selected_furniture.get_global_mouse_position()
+			_confirm_requested = true
+			get_viewport().set_input_as_handled()
+		elif event.button_index == MOUSE_BUTTON_RIGHT:
+			_end_selection()
+			get_viewport().set_input_as_handled()
 
-			MOUSE_BUTTON_RIGHT:
-				remove_selected()
-				get_viewport().set_input_as_handled()
 
-# Public methods
 func setup(book: FurnitureBook) -> void:
 	furniture_book = book
-	furniture_book.item_selected.connect(on_furniture_selected)
+	if not furniture_book.item_selected.is_connected(on_furniture_selected):
+		furniture_book.item_selected.connect(on_furniture_selected)
 
 
 func suspend_room() -> void:
 	_end_selection()
 	furniture_container = null
 
-func register_room(room: Room) -> void:
-	selected_furniture = null
-
-	furniture_container = room.get_node_or_null("MovableFurniture")
 
+func register_room(room: Room) -> void:
+	_end_selection()
+	furniture_container = room.get_node_or_null("MovableFurniture") as Node2D
 	if furniture_container == null:
 		return
-
 	for child in furniture_container.get_children():
 		if child is Furniture:
 			register_furniture(child)
 
+
 func on_furniture_selected(img: Texture2D) -> void:
-	if not editing_enabled or not is_instance_valid(furniture_container):
+	if not editing_enabled or img == null or not is_instance_valid(furniture_container):
 		return
 
-	# Catalog clicks replace only an unplaced preview, not existing decor.
-	if is_instance_valid(selected_furniture) and not new_preview:
-		place_selected()
-	if not is_instance_valid(selected_furniture):
-		selected_furniture = FURNITURE_SCENE.instantiate() as Furniture
-		furniture_container.add_child(selected_furniture)
-		register_furniture(selected_furniture)
-		new_preview = true
-		selected_furniture.modulate.a = 0.5
-		selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
-		selected_furniture.hitbox.input_pickable = false
-		selected_furniture.move_to(selected_furniture.get_global_mouse_position())
+	# Reuse a new, unplaced preview; never change the sprite of existing decor.
+	if placement_state == PlacementState.PLACING_NEW and is_instance_valid(selected_furniture):
+		selected_furniture.set_sprite(img)
+		_confirm_requested = false
+		return
+
+	_end_selection()
+	var packed := furniture_scene if furniture_scene != null else FURNITURE_SCENE
+	var instance := packed.instantiate()
+	var furniture := instance as Furniture
+	if furniture == null:
+		instance.free()
+		return
+	furniture_container.add_child(furniture)
+	register_furniture(furniture)
+	furniture.set_sprite(img)
+	furniture.move_to(furniture.get_global_mouse_position())
+	_remember_selection(furniture)
+	placement_state = PlacementState.PLACING_NEW
+	_begin_preview()
 
-	selected_furniture.set_sprite(img)
 
 func rotate_selected() -> void:
-	if is_instance_valid(selected_furniture):
+	if editing_enabled and is_instance_valid(selected_furniture):
 		selected_furniture.flip_horizontally()
 
+
 func enlarge_selected(val: float) -> void:
-	if is_instance_valid(selected_furniture):
+	if editing_enabled and is_instance_valid(selected_furniture):
 		selected_furniture.scale_item(val)
-	
+
+
 func register_furniture(furniture: Furniture) -> void:
 	furniture.hitbox.input_pickable = true
-
 	var callback = _on_furniture_clicked.bind(furniture)
-
 	if not furniture.hitbox.input_event.is_connected(callback):
 		furniture.hitbox.input_event.connect(callback)
-	
 	var removal_callback = removeFurniture.bind(furniture)
 	if not furniture.RequestRemoval.is_connected(removal_callback):
 		furniture.RequestRemoval.connect(removal_callback)
-
 	var placement_callback = _on_placement_confirmed.bind(furniture)
 	if not furniture.PlacementConfirmed.is_connected(placement_callback):
 		furniture.PlacementConfirmed.connect(placement_callback)
 
+
+func _remember_selection(furniture: Furniture) -> void:
+	selected_furniture = furniture
+	_original_transform = furniture.global_transform
+	_original_flip_h = furniture.sprite.flip_h
+	_original_flip_v = furniture.sprite.flip_v
+	_original_color = furniture.sprite.self_modulate
+	_original_z = furniture.z_index
+	_original_collision_disabled = furniture.collisionShapeHurbox.disabled
+	_original_pickable = furniture.hitbox.input_pickable
+	_confirm_requested = false
+
+
 func select_furniture(furniture: Furniture) -> void:
-	if not editing_enabled:
+	if not editing_enabled or _is_placing() or not is_instance_valid(furniture):
 		return
-	selected_furniture = furniture
-	new_preview = false
-	selected_furniture.modulate.a = 0.5
-	selected_furniture.control.show()
+	if selected_furniture == furniture:
+		return
+	_end_selection()
+	_remember_selection(furniture)
+	placement_state = PlacementState.SELECTED
+	furniture.sprite.self_modulate = _original_color * Color(1.0, 1.0, 1.0, 0.80)
+	furniture.sync_editor_controls()
+	furniture.control.show()
+
+
+func move_selected() -> void:
+	if placement_state != PlacementState.SELECTED or not is_instance_valid(selected_furniture):
+		return
+	placement_state = PlacementState.MOVING_EXISTING
+	_begin_preview()
+
+
+func _begin_preview() -> void:
+	selected_furniture.control.hide()
+	selected_furniture.collisionShapeHurbox.set_deferred("disabled", true)
+	selected_furniture.hitbox.input_pickable = false
+	selected_furniture.z_index = clampi(_original_z + 50, -4096, 4096)
+	_update_preview_color(true)
+
+
+func _update_preview_color(valid: bool) -> void:
+	var tint := Color(0.82, 1.0, 0.84, 0.65) if valid else Color(1.0, 0.4, 0.4, 0.65)
+	selected_furniture.sprite.self_modulate = _original_color * tint
+
+
+func _can_place(furniture: Furniture) -> bool:
+	if not prevent_overlaps or placement_collision_mask == 0 or _original_collision_disabled:
+		return true
+
+	var collision: CollisionShape2D = furniture.collisionShapeHurbox
+	if collision.shape == null:
+		return true
+
+	var query := PhysicsShapeQueryParameters2D.new()
+	query.shape = collision.shape
+	query.transform = collision.global_transform
+	query.collision_mask = placement_collision_mask
+	query.collide_with_bodies = true
+	query.collide_with_areas = false
+	query.exclude = [furniture.get_rid()]
+
+	return furniture.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
+
 
 func remove_selected() -> void:
 	if is_instance_valid(selected_furniture):
 		removeFurniture(selected_furniture)
 
+
 func place_selected() -> void:
 	if not is_instance_valid(selected_furniture):
 		return
-	selected_furniture.modulate.a = 1.0
+	if _is_placing():
+		# Confirm at the last preview position; physics validates before commit.
+		_confirm_position = selected_furniture.global_position
+		_confirm_requested = true
+	else:
+		_finish_selection()
+
+
+func _restore_appearance() -> void:
+	selected_furniture.sprite.self_modulate = _original_color
+	selected_furniture.z_index = _original_z
 	selected_furniture.control.hide()
-	if new_preview:
-		selected_furniture.collisionShapeHurbox.set_deferred("disabled", false)
-		selected_furniture.hitbox.input_pickable = true
+	selected_furniture.collisionShapeHurbox.set_deferred("disabled", _original_collision_disabled)
+	selected_furniture.hitbox.input_pickable = _original_pickable
+
+
+func _finish_selection() -> void:
+	if is_instance_valid(selected_furniture):
+		_restore_appearance()
 	selected_furniture = null
-	new_preview = false
+	placement_state = PlacementState.NONE
+	_confirm_requested = false
+
 
+# Cancel never deletes a previously placed piece. Restore all edits since selection.
 func _end_selection() -> void:
-	if new_preview and is_instance_valid(selected_furniture):
-		selected_furniture.queue_free()
-		selected_furniture = null
-		new_preview = false
-	else:
-		place_selected()
+	if is_instance_valid(selected_furniture):
+		if placement_state == PlacementState.PLACING_NEW:
+			selected_furniture.queue_free()
+		elif placement_state in [PlacementState.SELECTED, PlacementState.MOVING_EXISTING]:
+			selected_furniture.global_transform = _original_transform
+			selected_furniture.sprite.flip_h = _original_flip_h
+			selected_furniture.sprite.flip_v = _original_flip_v
+			selected_furniture.sync_editor_controls()
+			_restore_appearance()
+	selected_furniture = null
+	placement_state = PlacementState.NONE
+	_confirm_requested = false
+
 
 func set_editing_enabled(enabled: bool) -> void:
 	if not enabled:
 		_end_selection()
 	editing_enabled = enabled
 
+
+# Existing furniture can only be deleted deliberately via its Remove button.
 func removeFurniture(furniture: Furniture) -> void:
 	if not editing_enabled or not is_instance_valid(furniture):
 		return
 	if selected_furniture == furniture:
 		selected_furniture = null
-		new_preview = false
+		placement_state = PlacementState.NONE
+		_confirm_requested = false
 	furniture.queue_free()
 
+
 func _on_placement_confirmed(furniture: Furniture) -> void:
 	if editing_enabled and selected_furniture == furniture:
 		place_selected()
 
-func _on_furniture_clicked(	_viewport: Node,event: InputEvent,	_shape_idx: int,	furniture: Furniture) -> void:
-	if not editing_enabled or is_instance_valid(selected_furniture):
-		return
 
-	if event is InputEventMouseButton and event.pressed:
-		match event.button_index:
-			MOUSE_BUTTON_LEFT:
-				select_furniture(furniture)
-
-			MOUSE_BUTTON_RIGHT:
-				removeFurniture(furniture)
+func _on_furniture_clicked(_viewport: Node, event: InputEvent, _shape_idx: int, furniture: Furniture) -> void:
+	if not editing_enabled or _is_placing():
+		return
+	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
+		# Multiple overlapping areas can receive the same picking event.
+		var frame := Engine.get_physics_frames()
+		if frame == _last_pick_frame:
+			return
+		_last_pick_frame = frame
+		select_furniture(furniture)
+		get_viewport().set_input_as_handled()
diff --git a/Managers/scripts/GameManager.gd b/Managers/scripts/GameManager.gd
index 2f1c670..d276421 100644
--- a/Managers/scripts/GameManager.gd
+++ b/Managers/scripts/GameManager.gd
@@ -3,6 +3,7 @@ class_name GameManager
 extends Node
 
 signal decorating_changed(enabled: bool)
+signal state_changed(state: GameState)
 signal progression_changed(level: int, xp: int, required_xp: int)
 signal level_changed(level: int)
 signal money_changed(amount: int)
@@ -17,7 +18,8 @@ enum GameState {
 	PLAYING,
 	MINIGAME,
 	DECORATING,
-	MENU
+	MENU,
+	DIALOGUE
 }
 
 var recipe_book: RecipeBook
@@ -26,6 +28,7 @@ var order_ui:HudOrders
 var audioManager:RadioUI
 var gameHud:BaseHud
 var current_state: GameState = GameState.PLAYING
+var active_menu: Control
 var money: int = 0
 var level: int = 1
 var xp: int = 0
@@ -58,27 +61,77 @@ func setup(ui_layer: CanvasLayer) -> void:
 	
 	
 
-func _unhandled_input(event: InputEvent) -> void:
-	if event.is_action_pressed("order"):	
-		order_ui.visible = not order_ui.visible
-	if event.is_action_pressed("music"):	
-		audioManager.visible = not audioManager.visible	
+# GameManager owns the global interaction mode; Main distributes it.
+func set_game_state(new_state: GameState) -> void:
+	if current_state == new_state:
+		return
+	var was_decorating := current_state == GameState.DECORATING
+	current_state = new_state
+	var decorating := current_state == GameState.DECORATING
+
+	if current_state != GameState.MENU and is_instance_valid(active_menu):
+		active_menu.hide()
+		active_menu = null
+	if is_instance_valid(furniture_book):
+		furniture_book.visible = decorating
+	if is_instance_valid(order_ui) and current_state not in [GameState.PLAYING, GameState.MINIGAME]:
+		order_ui.hide()
+
+	if was_decorating != decorating:
+		decorating_changed.emit(decorating)
+	state_changed.emit(current_state)
+
+
+func _toggle_menu(menu: Control) -> void:
+	if current_state not in [GameState.PLAYING, GameState.MENU]:
+		return
+	if active_menu == menu and current_state == GameState.MENU:
+		set_game_state(GameState.PLAYING)
+		return
+	if is_instance_valid(active_menu):
+		active_menu.hide()
+	active_menu = menu
+	menu.show()
+	set_game_state(GameState.MENU)
+
+
+# Global keyboard shortcuts must also work while a catalog ItemList has focus.
+# Text entry keeps priority. Mouse clicks remain under GUI input handling.
+func _input(event: InputEvent) -> void:
+	if not is_instance_valid(furniture_book) or not event is InputEventKey or event.is_echo():
+		return
+	var focused := get_viewport().gui_get_focus_owner()
+	if focused is LineEdit and (focused as LineEdit).editable:
+		return
+	if focused is TextEdit and (focused as TextEdit).editable:
+		return
+
+	# Orders are a non-modal overlay and may be inspected during preparation.
+	if event.is_action_pressed("order"):
+		if current_state in [GameState.PLAYING, GameState.MINIGAME]:
+			order_ui.visible = not order_ui.visible
+		get_viewport().set_input_as_handled()
+		return
+
+	if current_state in [GameState.MINIGAME, GameState.DIALOGUE]:
+		return
 
 	if event.is_action_pressed("furniture"):
-		if is_instance_valid(furniture_book):
-			furniture_book.visible = not furniture_book.visible
-			
-			if furniture_book.visible:
-				current_state = GameState.DECORATING
-			else:
-				current_state = GameState.PLAYING
-				
-			decorating_changed.emit(current_state == GameState.DECORATING)
-			
-
-	if event.is_action_pressed("recipe"):
-		if is_instance_valid(recipe_book):
-			recipe_book.visible = not recipe_book.visible
+		if current_state == GameState.PLAYING:
+			set_game_state(GameState.DECORATING)
+		elif current_state == GameState.DECORATING:
+			set_game_state(GameState.PLAYING)
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("recipe"):
+		_toggle_menu(recipe_book)
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("music"):
+		_toggle_menu(audioManager)
+		get_viewport().set_input_as_handled()
+	elif event.is_action_pressed("ui_cancel") and current_state == GameState.MENU:
+		set_game_state(GameState.PLAYING)
+		get_viewport().set_input_as_handled()
+
 
 func try_spend_money(amount: int) -> bool:
 	if amount < 0 or money < amount:
diff --git a/Managers/scripts/StationManager.gd b/Managers/scripts/StationManager.gd
index 09300b4..0bd42bc 100644
--- a/Managers/scripts/StationManager.gd
+++ b/Managers/scripts/StationManager.gd
@@ -22,6 +22,7 @@ var cleanStation:CleanStation
 var active_station: BaseStation
 var station_container: Node2D
 var minigame_active: bool = false
+var interactions_enabled: bool = true
 
 func setup(canvas: CanvasLayer) -> void:
 	ui_layer = canvas
@@ -33,7 +34,7 @@ func setup(canvas: CanvasLayer) -> void:
 
 
 func _verify_upgradable(station: BaseStation) -> void:
-	if not station.can_upgrade():
+	if not interactions_enabled or minigame_active or not station.can_upgrade():
 		return
 
 	upgrade_attempt.emit(
@@ -124,7 +125,7 @@ func can_use_station(station: BaseStation) -> bool:
 	return steps[step_index] == station.step
 
 func _minigame_handdler(station: BaseStation) -> void:
-	if minigame_active:
+	if not interactions_enabled or minigame_active:
 		return
 
 	if not can_use_station(station):
diff --git a/Managers/scripts/sceneManager.gd b/Managers/scripts/sceneManager.gd
index d2c0319..d88c222 100644
--- a/Managers/scripts/sceneManager.gd
+++ b/Managers/scripts/sceneManager.gd
@@ -5,6 +5,7 @@ signal room_changed(room: Room)
 signal room_changing
 
 var transitioning: bool = false
+var transitions_enabled: bool = true
 var world: Node2D
 var player: Node2D
 var scene: Room
@@ -18,13 +19,17 @@ func setup(container: Node2D, player_node: Node2D) -> void:
 	change_world(initial_room)
 
 func change_world(destination: PackedScene) -> void:
-	if transitioning or destination == null:
+	if transitioning or not transitions_enabled or destination == null:
 		return
 
 	transitioning = true
 	_load_room.call_deferred(destination)
 
 func _load_room(destination: PackedScene) -> void:
+	# A menu may have opened between the request and its deferred execution.
+	if is_instance_valid(scene) and not transitions_enabled:
+		transitioning = false
+		return
 	var key = destination.resource_path
 	if key.is_empty():
 		key = str(destination.get_instance_id())
diff --git a/Minigames/AddIngredients.tscn b/Minigames/AddIngredients.tscn
index 82b1d32..641d018 100644
--- a/Minigames/AddIngredients.tscn
+++ b/Minigames/AddIngredients.tscn
@@ -18,7 +18,6 @@
 [ext_resource type="Resource" uid="uid://c24xackij7ta" path="res://Recipes/Ingredients/Water.tres" id="17_4hibj"]
 [ext_resource type="Resource" uid="uid://d3gd6ly5ko34y" path="res://Recipes/Ingredients/WippCream.tres" id="18_g5kp1"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/add_ingredients/animation.tres" id="18_isliu"]
-[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="19_iaexj"]
 
 [node name="AddIngredientMG" unique_id=1832348019 instance=ExtResource("1_0kiqm")]
 anchors_preset = 8
@@ -35,6 +34,3 @@ text = "Add Ingredients"
 [node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnimationSlot" parent_id_path=PackedInt32Array(1456100981) index="0" unique_id=444467282]
 sprite_frames = ExtResource("18_isliu")
 frame_progress = 0.81425065
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("19_iaexj")
diff --git a/Minigames/BaseMiniGame.tscn b/Minigames/BaseMiniGame.tscn
index 070e77f..bc32c9b 100644
--- a/Minigames/BaseMiniGame.tscn
+++ b/Minigames/BaseMiniGame.tscn
@@ -49,5 +49,3 @@ unique_name_in_owner = true
 custom_minimum_size = Vector2(500, 200)
 layout_mode = 2
 size_flags_vertical = 3
-
-[node name="AudioStreamPlayer" type="AudioStreamPlayer" parent="." unique_id=213563657]
diff --git a/Minigames/BoilWaterMG.tscn b/Minigames/BoilWaterMG.tscn
index f240ca6..a6170db 100644
--- a/Minigames/BoilWaterMG.tscn
+++ b/Minigames/BoilWaterMG.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_u14h0"]
 [ext_resource type="Script" uid="uid://ee0n0bvix7wn" path="res://Minigames/scripts/BoilWaterMG.gd" id="2_f3e3c"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/boil_water/animation.tres" id="3_8ivwj"]
-[ext_resource type="AudioStream" uid="uid://cde6j1wxqmy74" path="res://Audio/Stations/BoilWater/kettle_boiling.mp3" id="4_l4rk6"]
 
 [node name="BoilWaterMG" unique_id=1832348019 instance=ExtResource("1_u14h0")]
 script = ExtResource("2_f3e3c")
@@ -30,8 +29,6 @@ text = "Exit"
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1184923686]
 unique_name_in_owner = true
 
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_l4rk6")
 
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/On" to="." method="_on_on_pressed"]
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Cancel" to="." method="_on_cancel_pressed"]
diff --git a/Minigames/CleaningMinigame.tscn b/Minigames/CleaningMinigame.tscn
index 164cdbc..1c2792e 100644
--- a/Minigames/CleaningMinigame.tscn
+++ b/Minigames/CleaningMinigame.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_0dfjf"]
 [ext_resource type="Script" uid="uid://ds5jnl3nmrr1v" path="res://Minigames/scripts/CleningMG.gd" id="2_0kj4l"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/cleaning/animation.tres" id="3_6oiwy"]
-[ext_resource type="AudioStream" uid="uid://p4gd0a05q8kq" path="res://Audio/Stations/Cleaning/234470__beansqueso31__dishes.wav" id="4_jdxwb"]
 
 [node name="CleaningMG" unique_id=1832348019 instance=ExtResource("1_0dfjf")]
 script = ExtResource("2_0kj4l")
@@ -29,8 +28,6 @@ text = "Exit"
 [node name="Timer" type="Timer" parent="." index="1" unique_id=75132466]
 one_shot = true
 
-[node name="AudioStreamPlayer2D" parent="." index="2" unique_id=570765975]
-stream = ExtResource("4_jdxwb")
 
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Button" to="." method="_on_button_pressed"]
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Button2" to="." method="_on_button_2_pressed"]
diff --git a/Minigames/DoseBeans.tscn b/Minigames/DoseBeans.tscn
index e7561c5..ff00bc5 100644
--- a/Minigames/DoseBeans.tscn
+++ b/Minigames/DoseBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_21ilu"]
 [ext_resource type="Script" uid="uid://dyds8iq3q07b2" path="res://Minigames/scripts/DoseBeanMG.gd" id="2_xfgr0"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/dose/animation.tres" id="3_xfgr0"]
-[ext_resource type="AudioStream" uid="uid://dw3i3b84sjvxl" path="res://Audio/Stations/SelectBeans/scoop.mp3" id="4_rf73u"]
 
 [node name="DoseMG" unique_id=1832348019 instance=ExtResource("1_21ilu")]
 script = ExtResource("2_xfgr0")
@@ -33,9 +32,6 @@ text = "Exit"
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1255452499]
 unique_name_in_owner = true
 
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_rf73u")
-parameters/looping = true
 
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/On" to="." method="_on_on_pressed"]
 [connection signal="pressed" from="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content/Cancel" to="." method="_on_cancel_pressed"]
diff --git a/Minigames/ExtractCofee.tscn b/Minigames/ExtractCofee.tscn
index f9da048..9d869ca 100644
--- a/Minigames/ExtractCofee.tscn
+++ b/Minigames/ExtractCofee.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_4rls7"]
 [ext_resource type="Script" uid="uid://b7yan4voi2tgr" path="res://Minigames/scripts/ExtractCoffeMG.gd" id="2_4rls7"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/extract/animation.tres" id="3_kruti"]
-[ext_resource type="AudioStream" uid="uid://cjp8tb1wa5ux0" path="res://Audio/Stations/ExtractCoffee/espresso_machine.mp3" id="4_uvsg6"]
 
 [node name="ExtractCoffe" unique_id=1832348019 instance=ExtResource("1_4rls7")]
 script = ExtResource("2_4rls7")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1054054280]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_uvsg6")
diff --git a/Minigames/FetchMinigame.tscn b/Minigames/FetchMinigame.tscn
index a65e275..9cfba62 100644
--- a/Minigames/FetchMinigame.tscn
+++ b/Minigames/FetchMinigame.tscn
@@ -17,7 +17,6 @@
 [ext_resource type="Resource" uid="uid://csdsp2sys3m7c" path="res://Recipes/Toasts.tres" id="14_food"]
 [ext_resource type="Resource" uid="uid://dptm0vx1gafel" path="res://Recipes/VanillaIce.tres" id="15_food"]
 [ext_resource type="Resource" uid="uid://dmpiwt1veec52" path="res://Recipes/VanillaIceCoup.tres" id="16_food"]
-[ext_resource type="AudioStream" uid="uid://cyn4xb660i3nj" path="res://Audio/Stations/Fetch/cup_saucer_02.mp3" id="18_4p7s6"]
 
 [node name="FetchMG" unique_id=895867098 instance=ExtResource("1_base")]
 script = ExtResource("2_script")
@@ -28,6 +27,3 @@ text = "Fetch food"
 
 [node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnimationSlot" parent_id_path=PackedInt32Array(1456100981) index="0" unique_id=444467282]
 sprite_frames = ExtResource("3_animation")
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("18_4p7s6")
diff --git a/Minigames/GrindeBeans.tscn b/Minigames/GrindeBeans.tscn
index e57ff49..84ec03c 100644
--- a/Minigames/GrindeBeans.tscn
+++ b/Minigames/GrindeBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_v8sop"]
 [ext_resource type="Script" uid="uid://o6477cc8gqls" path="res://Minigames/scripts/grindingMG.gd" id="2_asbec"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/grind/animation.tres" id="3_wfy52"]
-[ext_resource type="AudioStream" uid="uid://bju7rgwab1lot" path="res://Audio/Stations/Grind/coffee_grinder.mp3" id="4_sh2hd"]
 
 [node name="GrindBeansMG" unique_id=1832348019 instance=ExtResource("1_v8sop")]
 script = ExtResource("2_asbec")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=909473243]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_sh2hd")
diff --git a/Minigames/PaymentMinigame.tscn b/Minigames/PaymentMinigame.tscn
index 9324d54..c285a69 100644
--- a/Minigames/PaymentMinigame.tscn
+++ b/Minigames/PaymentMinigame.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_ql3ho"]
 [ext_resource type="Script" uid="uid://cs0f4744w43xd" path="res://Minigames/scripts/PaymentMG.gd" id="2_ql3ho"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/serve_payment/animation.tres" id="3_rhpi4"]
-[ext_resource type="AudioStream" uid="uid://45vhqbax5qs8" path="res://Audio/Stations/Payment/cash_register_variations.mp3" id="4_honol"]
 
 [node name="PaymentMinigame" unique_id=1832348019 instance=ExtResource("1_ql3ho")]
 script = ExtResource("2_ql3ho")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=870504236]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_honol")
diff --git a/Minigames/SelectBeans.tscn b/Minigames/SelectBeans.tscn
index e318347..94b7ea8 100644
--- a/Minigames/SelectBeans.tscn
+++ b/Minigames/SelectBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_g34uj"]
 [ext_resource type="Script" uid="uid://dg2qr4ct6ukdt" path="res://Minigames/scripts/SelectBeansMG.gd" id="2_7imiq"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/select_beans/animation.tres" id="3_7imiq"]
-[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="4_aj1ir"]
 
 [node name="SelectBeans" unique_id=1832348019 instance=ExtResource("1_g34uj")]
 script = ExtResource("2_7imiq")
@@ -28,6 +27,3 @@ text = "House Blend"
 layout_mode = 2
 size_flags_vertical = 3
 text = "Robusta"
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_aj1ir")
diff --git a/Minigames/SteamCofee.tscn b/Minigames/SteamCofee.tscn
index c05cabf..2ff239f 100644
--- a/Minigames/SteamCofee.tscn
+++ b/Minigames/SteamCofee.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_isrtm"]
 [ext_resource type="Script" uid="uid://do5hwovwr6nbw" path="res://Minigames/scripts/SteamMG.gd" id="2_k6lur"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/steam_milk/animation.tres" id="3_lllej"]
-[ext_resource type="AudioStream" uid="uid://dd1hlt5y8g5b4" path="res://Audio/Stations/Steam/milk_steaming.mp3" id="4_k6lur"]
 
 [node name="SteamMG" unique_id=1832348019 instance=ExtResource("1_isrtm")]
 script = ExtResource("2_k6lur")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1967344074]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_k6lur")
diff --git a/Minigames/TampBeans.tscn b/Minigames/TampBeans.tscn
index 737fa78..6924d51 100644
--- a/Minigames/TampBeans.tscn
+++ b/Minigames/TampBeans.tscn
@@ -3,7 +3,6 @@
 [ext_resource type="PackedScene" uid="uid://bco3rijdvd7fo" path="res://Minigames/BaseMiniGame.tscn" id="1_j887n"]
 [ext_resource type="Script" uid="uid://bist5u4holbdc" path="res://Minigames/scripts/TampMg.gd" id="2_nm6r6"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/tamp/animation.tres" id="3_rko7w"]
-[ext_resource type="AudioStream" uid="uid://c3bj1edsb51m" path="res://Audio/Stations/press/186389__jeicob22__photoprinting-button-pressing.wav" id="4_nm6r6"]
 
 [node name="TampMG" unique_id=1832348019 instance=ExtResource("1_j887n")]
 script = ExtResource("2_nm6r6")
@@ -32,6 +31,3 @@ text = "Exit"
 
 [node name="Timer" type="Timer" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/content" parent_id_path=PackedInt32Array(349226856) index="3" unique_id=1756902089]
 unique_name_in_owner = true
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("4_nm6r6")
diff --git a/Minigames/Toppings.tscn b/Minigames/Toppings.tscn
index 410a9c9..ba6c300 100644
--- a/Minigames/Toppings.tscn
+++ b/Minigames/Toppings.tscn
@@ -7,7 +7,6 @@
 [ext_resource type="Resource" uid="uid://d1vjna2sjopyo" path="res://Recipes/Ingredients/Cocoa.tres" id="5_uufn7"]
 [ext_resource type="Resource" uid="uid://d3gd6ly5ko34y" path="res://Recipes/Ingredients/WippCream.tres" id="6_e4xxd"]
 [ext_resource type="SpriteFrames" path="res://images/cozy_cafe_assets/minigames/toppings/animation.tres" id="7_6wg58"]
-[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="8_uufn7"]
 
 [node name="ToppingMG" unique_id=1832348019 instance=ExtResource("1_n5v5o")]
 script = ExtResource("2_n5v5o")
@@ -18,6 +17,3 @@ text = "Toppings"
 
 [node name="AnimatedSprite2D" parent="CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AnimationSlot" parent_id_path=PackedInt32Array(1456100981) index="0" unique_id=444467282]
 sprite_frames = ExtResource("7_6wg58")
-
-[node name="AudioStreamPlayer2D" parent="." index="1" unique_id=570765975]
-stream = ExtResource("8_uufn7")
diff --git a/Minigames/scripts/AddIngredientMG.gd b/Minigames/scripts/AddIngredientMG.gd
index 30aba0b..3faf83d 100644
--- a/Minigames/scripts/AddIngredientMG.gd
+++ b/Minigames/scripts/AddIngredientMG.gd
@@ -24,12 +24,11 @@ func _ready() -> void:
 		
 #
 func on_click(ingredient: Resource) -> void:
+	play_one_shot()
 	choose_resource(ingredient)
-	play_sound()
 	
 	
 func on_click_cancel():
 	cancel()
-	stop_sound()
 	
 	
diff --git a/Minigames/scripts/BoilWaterMG.gd b/Minigames/scripts/BoilWaterMG.gd
index 524a4f1..7941408 100644
--- a/Minigames/scripts/BoilWaterMG.gd
+++ b/Minigames/scripts/BoilWaterMG.gd
@@ -18,7 +18,7 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 	
 
 func _on_cancel_pressed() -> void:
@@ -28,5 +28,4 @@ func _on_cancel_pressed() -> void:
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
 	
diff --git a/Minigames/scripts/CleningMG.gd b/Minigames/scripts/CleningMG.gd
index 089b21e..b36b758 100644
--- a/Minigames/scripts/CleningMG.gd
+++ b/Minigames/scripts/CleningMG.gd
@@ -16,6 +16,7 @@ func _on_button_pressed() -> void:
 	progress.value = 0
 	timer.one_shot = true
 	timer.start(get_duration())
+	play_sound(0.0, true)
 
 
 func _on_button_2_pressed() -> void:
diff --git a/Minigames/scripts/DoseBeanMG.gd b/Minigames/scripts/DoseBeanMG.gd
index 0c22c33..bc0c91f 100644
--- a/Minigames/scripts/DoseBeanMG.gd
+++ b/Minigames/scripts/DoseBeanMG.gd
@@ -20,7 +20,7 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
@@ -30,4 +30,3 @@ func _on_cancel_pressed() -> void:
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
diff --git a/Minigames/scripts/ExtractCoffeMG.gd b/Minigames/scripts/ExtractCoffeMG.gd
index 27a1811..a2a662e 100644
--- a/Minigames/scripts/ExtractCoffeMG.gd
+++ b/Minigames/scripts/ExtractCoffeMG.gd
@@ -24,15 +24,13 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
 	cancel()
-	stop_sound()
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
diff --git a/Minigames/scripts/FetchMG.gd b/Minigames/scripts/FetchMG.gd
index 138b3a2..d392a9e 100644
--- a/Minigames/scripts/FetchMG.gd
+++ b/Minigames/scripts/FetchMG.gd
@@ -36,11 +36,9 @@ func _ready() -> void:
 
 
 func _button_pressed(food: Recipe) -> void:
-	audio.play()
-	play_sound()
+	play_one_shot()
 	choose_resource(food)
 
 
 func _button_cancel() -> void:
-	stop_sound()
 	cancel()
diff --git a/Minigames/scripts/PaymentMG.gd b/Minigames/scripts/PaymentMG.gd
index cc3f1e4..f1a5edf 100644
--- a/Minigames/scripts/PaymentMG.gd
+++ b/Minigames/scripts/PaymentMG.gd
@@ -30,13 +30,11 @@ func _on_on_pressed() -> void:
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
-	stop_sound()
 	cancel()
 	
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
-	stop_sound()
 	finish()
 	
diff --git a/Minigames/scripts/SelectBeansMG.gd b/Minigames/scripts/SelectBeansMG.gd
index 04064ef..c25e902 100644
--- a/Minigames/scripts/SelectBeansMG.gd
+++ b/Minigames/scripts/SelectBeansMG.gd
@@ -8,5 +8,5 @@ func _ready() -> void:
 
 
 func on_press()->void:
-	play_sound()
+	play_one_shot()
 	finish()
diff --git a/Minigames/scripts/SteamMG.gd b/Minigames/scripts/SteamMG.gd
index 85b21d0..512c2dc 100644
--- a/Minigames/scripts/SteamMG.gd
+++ b/Minigames/scripts/SteamMG.gd
@@ -25,15 +25,13 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
-	stop_sound()
 	cancel()
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
-	stop_sound()
 	finish()
diff --git a/Minigames/scripts/TampMg.gd b/Minigames/scripts/TampMg.gd
index 8bf2445..aaa0076 100644
--- a/Minigames/scripts/TampMg.gd
+++ b/Minigames/scripts/TampMg.gd
@@ -29,12 +29,10 @@ func _on_on_pressed() -> void:
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
-	stop_sound()
 	cancel()
 	
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
-	stop_sound()
 	finish()
diff --git a/Minigames/scripts/Topping.gd b/Minigames/scripts/Topping.gd
index b3272ac..17c9708 100644
--- a/Minigames/scripts/Topping.gd
+++ b/Minigames/scripts/Topping.gd
@@ -23,11 +23,10 @@ func _ready() -> void:
 	#show_ingredient_preview(ingredient.image)
 
 func on_click(ingredient: Resource) -> void:
-	play_sound()
+	play_one_shot()
 	choose_resource(ingredient)
 	
 func on_click_cancel():
-	stop_sound()
 	cancel()
 	
 	
diff --git a/Minigames/scripts/baseMiniGame.gd b/Minigames/scripts/baseMiniGame.gd
index 5ec7110..23af811 100644
--- a/Minigames/scripts/baseMiniGame.gd
+++ b/Minigames/scripts/baseMiniGame.gd
@@ -14,7 +14,7 @@ var images:Array[Texture2D]
 @onready var animation_slot: Control = %AnimationSlot
 @onready var label:Label = %Label
 @onready var content:VBoxContainer = %content
-@onready var audio: AudioStreamPlayer = $AudioStreamPlayer
+var audio: AudioStreamPlayer
 
 
 	
@@ -24,14 +24,18 @@ var expected_ingredient: Resource
 # Keep the animated illustration; hover displays the ingredient in the corner.
 var ingredient_preview: TextureRect
 var station_level: int = 1
-var permanent_audio_player:AudioStreamPlayer
+var stop_audio_on_finish: bool = true
+var _repeat_work_audio: bool = false
+var _work_audio_start: float = 0.0
 
 func configure_step(recipe: Recipe, step_index: int) -> void:
 	recipe_context = recipe
 	expected_ingredient = recipe.get_step_ingredient(step_index) if recipe != null else null
 
-func configurePermanentAudio(src:AudioStreamPlayer)-> void:
-	audio = src
+func configure_audio(source: AudioStreamPlayer) -> void:
+	audio = source
+	if is_instance_valid(audio) and not audio.finished.is_connected(_on_audio_finished):
+		audio.finished.connect(_on_audio_finished)
 
 func choose_resource(item: Resource) -> void:
 	if finished:
@@ -49,7 +53,8 @@ func finish() -> void:
 		return
 
 	finished = true
-	stop_sound()
+	if stop_audio_on_finish:
+		stop_sound()
 	completed.emit()
 
 func cancel() -> void:
@@ -117,9 +122,36 @@ func set_station_level(level: int) -> void:
 func get_duration() -> float:
 	return maxf(0.01, base_duration / station_level)
 
-func play_sound(start: float = 0.0) -> void:
-	if audio.stream != null:
-		audio.play(start)
+# Timed activity: stop on finish/cancel. Repeat short samples when requested.
+func play_sound(start: float = 0.0, repeat: bool = false) -> void:
+	if finished or not is_instance_valid(audio) or audio.stream == null:
+		return
+	stop_audio_on_finish = true
+	_repeat_work_audio = repeat
+	_work_audio_start = _safe_audio_start(start)
+	audio.play(_work_audio_start)
+
+
+# A short effect remains audible after this minigame is freed.
+func play_one_shot(start: float = 0.0) -> void:
+	if finished or not is_instance_valid(audio) or audio.stream == null:
+		return
+	stop_audio_on_finish = false
+	_repeat_work_audio = false
+	audio.play(_safe_audio_start(start))
+
+
+func _safe_audio_start(start: float) -> float:
+	var duration := audio.stream.get_length()
+	return maxf(0.0, start) if start < duration else 0.0
+
+
+func _on_audio_finished() -> void:
+	if not finished and _repeat_work_audio and is_instance_valid(audio):
+		audio.play(_work_audio_start)
+
 
 func stop_sound() -> void:
-	audio.stop()
+	_repeat_work_audio = false
+	if is_instance_valid(audio):
+		audio.stop()
diff --git a/Minigames/scripts/grindingMG.gd b/Minigames/scripts/grindingMG.gd
index 967ae30..625715f 100644
--- a/Minigames/scripts/grindingMG.gd
+++ b/Minigames/scripts/grindingMG.gd
@@ -24,15 +24,13 @@ func _on_on_pressed() -> void:
 	timer.one_shot = true
 	on.disabled = true
 	timer.start(get_duration())
-	play_sound()
+	play_sound(0.0, true)
 
 func _on_cancel_pressed() -> void:
 	timer.stop()
 	cancel()
-	stop_sound()
 
 
 func _on_timer_timeout() -> void:
 	progress.value = 100
 	finish()
-	stop_sound()
diff --git a/Stations/BaseStation.tscn b/Stations/BaseStation.tscn
index 47374fd..58e2b02 100644
--- a/Stations/BaseStation.tscn
+++ b/Stations/BaseStation.tscn
@@ -55,6 +55,7 @@ text = "asdasdasdasd
 horizontal_alignment = 1
 
 [node name="AudioStreamPlayer" type="AudioStreamPlayer" parent="." unique_id=582432124]
+bus = &"SFX"
 
 [connection signal="body_entered" from="Hitbox" to="." method="_on_hitbox_body_entered"]
 [connection signal="body_exited" from="Hitbox" to="." method="_on_hitbox_body_exited"]
diff --git a/Stations/BoilWaterStation.tscn b/Stations/BoilWaterStation.tscn
index 8578a87..375001e 100644
--- a/Stations/BoilWaterStation.tscn
+++ b/Stations/BoilWaterStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://62sdkkm8sk8o" path="res://images/cozy_cafe_assets/interactables/stations/boil_water/boil2.png" id="3_gt50x"]
 [ext_resource type="Texture2D" uid="uid://bart8bytsjhpm" path="res://images/cozy_cafe_assets/interactables/stations/boil_water/boil3.png" id="4_tw0bx"]
 [ext_resource type="PackedScene" uid="uid://boqponhevmofy" path="res://Minigames/BoilWaterMG.tscn" id="5_gt50x"]
+[ext_resource type="AudioStream" uid="uid://cde6j1wxqmy74" path="res://Audio/Stations/BoilWater/kettle_boiling.mp3" id="audio_station"]
 
 [node name="BoilWater" unique_id=463675002 instance=ExtResource("1_yim2w")]
 script = ExtResource("2_tw0bx")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to BoilWater", "Press U to upgrade"])
 step = 11
 sprites = Array[Texture2D]([ExtResource("2_rcvdw"), ExtResource("3_gt50x"), ExtResource("4_tw0bx")])
 minigame_scene = ExtResource("5_gt50x")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/CleaningStation.tscn b/Stations/CleaningStation.tscn
index e355f74..218c6f4 100644
--- a/Stations/CleaningStation.tscn
+++ b/Stations/CleaningStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://c4ad7msqt5hru" path="res://images/cozy_cafe_assets/interactables/stations/clean/wash2.png" id="4_6rd20"]
 [ext_resource type="Texture2D" uid="uid://cwg7pt72hg5vc" path="res://images/cozy_cafe_assets/interactables/stations/clean/wash3.png" id="5_qa66q"]
 [ext_resource type="PackedScene" uid="uid://ckj241oeonf7b" path="res://Minigames/CleaningMinigame.tscn" id="6_2cjp8"]
+[ext_resource type="AudioStream" uid="uid://p4gd0a05q8kq" path="res://Audio/Stations/Cleaning/234470__beansqueso31__dishes.wav" id="audio_station"]
 
 [node name="CleanStation" unique_id=146720296 instance=ExtResource("1_nhq4i")]
 script = ExtResource("2_svie3")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to Clean", "Press U to upgrade"])
 step = 9
 sprites = Array[Texture2D]([ExtResource("3_gfg68"), ExtResource("4_6rd20"), ExtResource("5_qa66q")])
 minigame_scene = ExtResource("6_2cjp8")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/DoseStation.tscn b/Stations/DoseStation.tscn
index d975c0a..c12e2f7 100644
--- a/Stations/DoseStation.tscn
+++ b/Stations/DoseStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://bfjeec83aesv2" path="res://images/cozy_cafe_assets/interactables/stations/dose/dose2.png" id="3_1se3l"]
 [ext_resource type="Texture2D" uid="uid://16a5nn64nfhr" path="res://images/cozy_cafe_assets/interactables/stations/dose/dose3.png" id="4_yfqhg"]
 [ext_resource type="PackedScene" uid="uid://by34bv0lkt3k3" path="res://Minigames/DoseBeans.tscn" id="6_1se3l"]
+[ext_resource type="AudioStream" uid="uid://dw3i3b84sjvxl" path="res://Audio/Stations/SelectBeans/scoop.mp3" id="audio_station"]
 
 [node name="DoseStation" unique_id=146720296 instance=ExtResource("1_l8qbt")]
 script = ExtResource("2_appcy")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to Dose", "Press U to upgrade"])
 step = 2
 sprites = Array[Texture2D]([ExtResource("2_4dkno"), ExtResource("3_1se3l"), ExtResource("4_yfqhg")])
 minigame_scene = ExtResource("6_1se3l")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/ExtractCoffeStation.tscn b/Stations/ExtractCoffeStation.tscn
index fea167e..ddae92f 100644
--- a/Stations/ExtractCoffeStation.tscn
+++ b/Stations/ExtractCoffeStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://cok2sgcy0wlaq" path="res://images/cozy_cafe_assets/interactables/stations/extract/brew2.png" id="4_jvqoa"]
 [ext_resource type="Texture2D" uid="uid://dh0d1p3x1fa7a" path="res://images/cozy_cafe_assets/interactables/stations/extract/brew3.png" id="5_64att"]
 [ext_resource type="PackedScene" uid="uid://chhsvy1i4n4h4" path="res://Minigames/ExtractCofee.tscn" id="6_jvqoa"]
+[ext_resource type="AudioStream" uid="uid://cjp8tb1wa5ux0" path="res://Audio/Stations/ExtractCoffee/espresso_machine.mp3" id="audio_station"]
 
 [node name="ExtracStation" unique_id=146720296 instance=ExtResource("1_ebayc")]
 script = ExtResource("2_i7kam")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to extract", "Press U to upgrade"])
 step = 4
 sprites = Array[Texture2D]([ExtResource("3_wfudj"), ExtResource("4_jvqoa"), ExtResource("5_64att")])
 minigame_scene = ExtResource("6_jvqoa")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/FetchStation.tscn b/Stations/FetchStation.tscn
index 5b17e95..0f736b2 100644
--- a/Stations/FetchStation.tscn
+++ b/Stations/FetchStation.tscn
@@ -5,6 +5,7 @@
 [ext_resource type="Script" uid="uid://qdpjabe7eod4" path="res://Stations/scripts/FetchStation.gd" id="2_lqdb8"]
 
 [ext_resource type="PackedScene" path="res://Minigames/FetchMinigame.tscn" id="3_fetch_mg"]
+[ext_resource type="AudioStream" uid="uid://cyn4xb660i3nj" path="res://Audio/Stations/Fetch/cup_saucer_02.mp3" id="audio_station"]
 
 [sub_resource type="RectangleShape2D" id="RectangleShape2D_b4dd7"]
 size = Vector2(465.00012, 130.00003)
@@ -16,6 +17,7 @@ step = 10
 sprites = Array[Texture2D]([ExtResource("2_kqkeu")])
 _station_scale = Vector2(1, 1)
 minigame_scene = ExtResource("3_fetch_mg")
+station_sound = ExtResource("audio_station")
 
 [node name="CollisionShape2D" parent="Hitbox" parent_id_path=PackedInt32Array(93348772) index="0" unique_id=1595759462]
 position = Vector2(0.24999994, 17)
diff --git a/Stations/GrindStation.tscn b/Stations/GrindStation.tscn
index bb4de6f..47c9d5e 100644
--- a/Stations/GrindStation.tscn
+++ b/Stations/GrindStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://ducgwwdiaei8n" path="res://images/cozy_cafe_assets/interactables/stations/grind/grind2.png" id="4_y23lv"]
 [ext_resource type="Texture2D" uid="uid://ptwn4ogrsmh7" path="res://images/cozy_cafe_assets/interactables/stations/grind/grind3.png" id="5_ajn3u"]
 [ext_resource type="PackedScene" uid="uid://bnljea71rotpi" path="res://Minigames/GrindeBeans.tscn" id="6_nj2ky"]
+[ext_resource type="AudioStream" uid="uid://bju7rgwab1lot" path="res://Audio/Stations/Grind/coffee_grinder.mp3" id="audio_station"]
 
 [node name="GrindStation" unique_id=146720296 instance=ExtResource("1_qn4xk")]
 script = ExtResource("2_qmuda")
@@ -13,6 +14,7 @@ label_text = Array[String](["Press E to grind", "Press U to upgrade"])
 step = 1
 sprites = Array[Texture2D]([ExtResource("3_msxsg"), ExtResource("4_y23lv"), ExtResource("5_ajn3u")])
 minigame_scene = ExtResource("6_nj2ky")
+station_sound = ExtResource("audio_station")
 metadata/_edit_lock_ = true
 
 [node name="Control" parent="." index="2" unique_id=1111296904]
diff --git a/Stations/IngredientStation.tscn b/Stations/IngredientStation.tscn
index 96e00c4..4887ce4 100644
--- a/Stations/IngredientStation.tscn
+++ b/Stations/IngredientStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://dqky3owgbvuwq" path="res://images/cozy_cafe_assets/interactables/stations/ingredient/ingredient2.png" id="4_o7ccj"]
 [ext_resource type="Texture2D" uid="uid://bv3vn766co36v" path="res://images/cozy_cafe_assets/interactables/stations/ingredient/ingredient3.png" id="5_046ba"]
 [ext_resource type="PackedScene" uid="uid://ttojpcsy33r0" path="res://Minigames/AddIngredients.tscn" id="6_1huhi"]
+[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="audio_station"]
 
 [node name="IngredientStation" unique_id=146720296 instance=ExtResource("1_16771")]
 script = ExtResource("2_d120x")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to add ingredient", "Press U to upgrade"])
 step = 6
 sprites = Array[Texture2D]([ExtResource("3_3xjta"), ExtResource("4_o7ccj"), ExtResource("5_046ba")])
 minigame_scene = ExtResource("6_1huhi")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/PaymentStation.tscn b/Stations/PaymentStation.tscn
index 4db4f24..bd2c38a 100644
--- a/Stations/PaymentStation.tscn
+++ b/Stations/PaymentStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://3lsj2cu34u0f" path="res://images/cozy_cafe_assets/interactables/stations/payment/register2_back.png" id="4_jkq3m"]
 [ext_resource type="Texture2D" uid="uid://dolk48qseqtg1" path="res://images/cozy_cafe_assets/interactables/stations/payment/register3_back.png" id="5_fgno2"]
 [ext_resource type="PackedScene" uid="uid://bl2ghnc47vay5" path="res://Minigames/PaymentMinigame.tscn" id="6_jkq3m"]
+[ext_resource type="AudioStream" uid="uid://45vhqbax5qs8" path="res://Audio/Stations/Payment/cash_register_variations.mp3" id="audio_station"]
 
 [node name="PaymentStation" unique_id=146720296 instance=ExtResource("1_0whr4")]
 z_index = 2
@@ -14,3 +15,4 @@ label_text = Array[String](["Press E to collect payment", "Press U to upgrade"])
 step = 8
 sprites = Array[Texture2D]([ExtResource("3_1nwth"), ExtResource("4_jkq3m"), ExtResource("5_fgno2")])
 minigame_scene = ExtResource("6_jkq3m")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/SelectBeansStation.tscn b/Stations/SelectBeansStation.tscn
index 4f9b668..122c822 100644
--- a/Stations/SelectBeansStation.tscn
+++ b/Stations/SelectBeansStation.tscn
@@ -6,9 +6,11 @@
 [ext_resource type="Texture2D" uid="uid://fxya5ebdhfgp" path="res://images/cozy_cafe_assets/interactables/stations/select/pantry2.png" id="3_sle7f"]
 [ext_resource type="Texture2D" uid="uid://cjc72jdpwlaaj" path="res://images/cozy_cafe_assets/interactables/stations/select/pantry3.png" id="4_7fr8b"]
 [ext_resource type="PackedScene" uid="uid://bi5ej3bu54gv" path="res://Minigames/SelectBeans.tscn" id="5_sle7f"]
+[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="audio_station"]
 
 [node name="SelectBeansStation" unique_id=146720296 instance=ExtResource("1_ydkjr")]
 script = ExtResource("2_x7uu2")
 label_text = Array[String](["Press E to Select", "Press U to upgrade"])
 sprites = Array[Texture2D]([ExtResource("2_qogi1"), ExtResource("3_sle7f"), ExtResource("4_7fr8b")])
 minigame_scene = ExtResource("5_sle7f")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/SteamStation.tscn b/Stations/SteamStation.tscn
index 9d4f0bb..31c2854 100644
--- a/Stations/SteamStation.tscn
+++ b/Stations/SteamStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://b7h0rvemrts11" path="res://images/cozy_cafe_assets/interactables/stations/steam/steam2.png" id="3_51845"]
 [ext_resource type="Texture2D" uid="uid://dbvy7bynnkk0d" path="res://images/cozy_cafe_assets/interactables/stations/steam/steam3.png" id="4_137ih"]
 [ext_resource type="PackedScene" uid="uid://cifb3lsvt7bmp" path="res://Minigames/SteamCofee.tscn" id="5_f831l"]
+[ext_resource type="AudioStream" uid="uid://dd1hlt5y8g5b4" path="res://Audio/Stations/Steam/milk_steaming.mp3" id="audio_station"]
 
 [node name="SteamStation" unique_id=146720296 instance=ExtResource("1_whrc2")]
 script = ExtResource("2_81qk6")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to steam", "Press U to upgrade"])
 step = 5
 sprites = Array[Texture2D]([ExtResource("2_mftqo"), ExtResource("3_51845"), ExtResource("4_137ih")])
 minigame_scene = ExtResource("5_f831l")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/TampBeansStation.tscn b/Stations/TampBeansStation.tscn
index 85f8103..48d6a25 100644
--- a/Stations/TampBeansStation.tscn
+++ b/Stations/TampBeansStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://c6mxub1c4dryb" path="res://images/cozy_cafe_assets/interactables/stations/tamp/prep2.png" id="4_lyj62"]
 [ext_resource type="Texture2D" uid="uid://daoyj1qy0h8g3" path="res://images/cozy_cafe_assets/interactables/stations/tamp/prep3.png" id="5_k0yya"]
 [ext_resource type="PackedScene" uid="uid://d20b48v2b702v" path="res://Minigames/TampBeans.tscn" id="5_ly5pn"]
+[ext_resource type="AudioStream" uid="uid://c3bj1edsb51m" path="res://Audio/Stations/press/186389__jeicob22__photoprinting-button-pressing.wav" id="audio_station"]
 
 [node name="TampsStation" unique_id=146720296 instance=ExtResource("1_6i1lb")]
 script = ExtResource("2_go8gx")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to tamp", "Press U to upgrade"])
 step = 3
 sprites = Array[Texture2D]([ExtResource("3_1mytt"), ExtResource("4_lyj62"), ExtResource("5_k0yya")])
 minigame_scene = ExtResource("5_ly5pn")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/ToppingsStation.tscn b/Stations/ToppingsStation.tscn
index 84f959f..2afe641 100644
--- a/Stations/ToppingsStation.tscn
+++ b/Stations/ToppingsStation.tscn
@@ -6,6 +6,7 @@
 [ext_resource type="Texture2D" uid="uid://c7irvsirdtore" path="res://images/cozy_cafe_assets/interactables/stations/Toppings/toppings2.png" id="4_houif"]
 [ext_resource type="PackedScene" uid="uid://b1yh1l8t10rjp" path="res://Minigames/Toppings.tscn" id="5_2330s"]
 [ext_resource type="Texture2D" uid="uid://tdlqfd7g44y2" path="res://images/cozy_cafe_assets/interactables/stations/Toppings/toppings3.png" id="5_oj0ow"]
+[ext_resource type="AudioStream" uid="uid://bu2llw4axx24y" path="res://Audio/Stations/ingredient/336481__faulkin__coinsslide_03.wav" id="audio_station"]
 
 [node name="ToppingStation" unique_id=146720296 instance=ExtResource("1_k57sn")]
 script = ExtResource("2_k8jfp")
@@ -13,3 +14,4 @@ label_text = Array[String](["Press E to Add Topping", "Press U to upgrade"])
 step = 7
 sprites = Array[Texture2D]([ExtResource("3_g2yfq"), ExtResource("4_houif"), ExtResource("5_oj0ow")])
 minigame_scene = ExtResource("5_2330s")
+station_sound = ExtResource("audio_station")
diff --git a/Stations/scripts/baseStation.gd b/Stations/scripts/baseStation.gd
index f65d5fa..b5f4a7d 100644
--- a/Stations/scripts/baseStation.gd
+++ b/Stations/scripts/baseStation.gd
@@ -19,6 +19,8 @@ signal ask_upgrade
 
 @export_group("Minigame")
 @export var minigame_scene: PackedScene
+@export_group("Audio")
+@export var station_sound: AudioStream
 var ui_layer: CanvasLayer
 
 # Variables
@@ -91,7 +93,9 @@ func _open_minigame(recipe: Recipe = null, step_index: int = -1) -> void:
 		instance.free()
 		return
 	_minigame.configure_step(recipe, step_index)
-	_minigame.configurePermanentAudio(audioStreamPlayer)
+	if station_sound != null and audioStreamPlayer.stream != station_sound:
+		audioStreamPlayer.stream = station_sound
+	_minigame.configure_audio(audioStreamPlayer)
 	_minigame.completed.connect(_on_minigame_completed,	CONNECT_ONE_SHOT)
 	_minigame.cancelled.connect(_cancel_minigame,CONNECT_ONE_SHOT)
 	_minigame.set_station_level(level + 1)
diff --git a/UI/Furniture.tscn b/UI/Furniture.tscn
index d8bad59..083d504 100644
--- a/UI/Furniture.tscn
+++ b/UI/Furniture.tscn
@@ -32,7 +32,9 @@ theme_override_styles/panel = SubResource("StyleBoxFlat_tegjx")
 
 [node name="TabContainer" type="TabContainer" parent="Panel" unique_id=297908210]
 unique_name_in_owner = true
-custom_minimum_size = Vector2(500, 500)
-layout_mode = 0
-offset_right = 8.0
-offset_bottom = 40.0
+layout_mode = 1
+anchors_preset = 15
+anchor_right = 1.0
+anchor_bottom = 1.0
+grow_horizontal = 2
+grow_vertical = 2
diff --git a/UI/Order.tscn b/UI/Order.tscn
index dbb183d..4c688ad 100644
--- a/UI/Order.tscn
+++ b/UI/Order.tscn
@@ -9,6 +9,7 @@ anchor_right = 1.0
 anchor_bottom = 1.0
 grow_horizontal = 2
 grow_vertical = 2
+mouse_filter = 2
 script = ExtResource("1_2xh6i")
 
 [node name="Panel" type="Panel" parent="." unique_id=475189899]
diff --git a/UI/Radio.tscn b/UI/Radio.tscn
index ea1cead..fef0e01 100644
--- a/UI/Radio.tscn
+++ b/UI/Radio.tscn
@@ -98,10 +98,12 @@ anchor_right = 1.0
 anchor_bottom = 1.0
 grow_horizontal = 2
 grow_vertical = 2
+mouse_filter = 2
 script = ExtResource("2_gkr3a")
 tracks = Array[AudioStream]([ExtResource("3_srlmd"), ExtResource("4_alygn"), ExtResource("5_ajrro"), ExtResource("6_ds2hd"), ExtResource("7_nosex"), ExtResource("8_nkk6k"), ExtResource("9_cmaik"), ExtResource("10_1e7g7"), ExtResource("11_2gui5"), ExtResource("12_p7jlh"), ExtResource("13_85uxv"), ExtResource("14_p5mit"), ExtResource("15_p4cno"), ExtResource("16_e2wna"), ExtResource("17_3vlyy"), ExtResource("17_m6gs2"), ExtResource("18_agykp"), ExtResource("19_2l32y"), ExtResource("20_pprbx"), ExtResource("21_fpr8b"), ExtResource("22_l767b"), ExtResource("23_kbeoi"), ExtResource("24_rc7x1"), ExtResource("25_25udg"), ExtResource("26_bi1yp"), ExtResource("27_8xkrn"), ExtResource("28_78yt5"), ExtResource("29_7w4ub"), ExtResource("30_o4cou"), ExtResource("31_orhig"), ExtResource("32_mm6tr"), ExtResource("33_2gqqm"), ExtResource("34_462of"), ExtResource("35_4bvnd"), ExtResource("36_tn4gt"), ExtResource("37_l37kb"), ExtResource("38_ntae2"), ExtResource("39_sfto6"), ExtResource("40_hynjv"), ExtResource("41_2yif2"), ExtResource("42_crk28"), ExtResource("43_mikum"), ExtResource("44_i85ju"), ExtResource("45_id3ne"), ExtResource("46_7a61c"), ExtResource("47_160bu"), ExtResource("48_kbvah"), ExtResource("49_e8dcu"), ExtResource("50_2voki"), ExtResource("51_ksv37"), ExtResource("52_u48qs"), ExtResource("53_sq4g2"), ExtResource("54_paaql"), ExtResource("55_vt2yb"), ExtResource("56_wworr"), ExtResource("57_nu83q"), ExtResource("58_ogwt7"), ExtResource("59_x1ojt"), ExtResource("60_jtodn"), ExtResource("61_w7bf5"), ExtResource("62_fayny"), ExtResource("63_uav3n"), ExtResource("64_0d470"), ExtResource("65_5t0eg"), ExtResource("66_qbncl"), ExtResource("67_dbpt4"), ExtResource("68_alig8"), ExtResource("69_7s0tp"), ExtResource("70_h5f85"), ExtResource("71_05wmp"), ExtResource("72_6rblu"), ExtResource("73_6m2xt"), ExtResource("74_5l25r"), ExtResource("75_etcve"), ExtResource("76_sm23f"), ExtResource("77_bynob"), ExtResource("78_qa6er"), ExtResource("79_qydrl"), ExtResource("80_gqfyq"), ExtResource("81_uev8g"), ExtResource("82_eu2a4"), ExtResource("83_432oq"), ExtResource("84_nyi8b"), ExtResource("85_fl56a"), ExtResource("86_5dgjx"), ExtResource("87_md2v8")])
 
 [node name="AudioStreamPlayer" type="AudioStreamPlayer" parent="." unique_id=418928662]
+bus = &"Music"
 
 [node name="Panel" type="Panel" parent="." unique_id=650206192]
 custom_minimum_size = Vector2(500, 200)
diff --git a/UI/Recipe.tscn b/UI/Recipe.tscn
index d5c5f05..9777da3 100644
--- a/UI/Recipe.tscn
+++ b/UI/Recipe.tscn
@@ -43,6 +43,7 @@ anchor_right = 1.0
 anchor_bottom = 1.0
 grow_horizontal = 2
 grow_vertical = 2
+mouse_filter = 2
 script = ExtResource("1_qungj")
 recipes = Array[ExtResource("2_vblun")]([ExtResource("3_gjhyu"), ExtResource("4_nwpyl"), ExtResource("5_onnvu"), ExtResource("6_o063k"), ExtResource("7_bq6fb"), ExtResource("8_q53a5"), ExtResource("9_r6am3"), ExtResource("10_sni4p"), ExtResource("11_hd0ag"), ExtResource("12_pgepg"), ExtResource("13_vojmb"), ExtResource("14_mscru"), ExtResource("15_unlih"), ExtResource("16_7qrvl"), ExtResource("17_3ijwa"), ExtResource("18_lu7ir"), ExtResource("19_xqdaj"), ExtResource("20_uiy46"), ExtResource("21_4a2lx"), ExtResource("22_rrmia"), ExtResource("23_4bko2"), ExtResource("24_yk8p3")])
 
@@ -112,6 +113,7 @@ stretch_mode = 5
 
 [node name="TextEdit" type="TextEdit" parent="Panel/MarginContainer/HBoxContainer/VBoxContainer2/main" unique_id=866234917]
 unique_name_in_owner = true
+editable = false
 layout_mode = 2
 size_flags_horizontal = 3
 theme_override_styles/normal = SubResource("StyleBoxFlat_gjhyu")
diff --git a/UI/scripts/FurnitureBook.gd b/UI/scripts/FurnitureBook.gd
index 4e6fa34..11dc4ae 100644
--- a/UI/scripts/FurnitureBook.gd
+++ b/UI/scripts/FurnitureBook.gd
@@ -35,8 +35,11 @@ func create_category(category_name: String,	textures: Array[Texture2D]) -> void:
 		return
 
 	var lista = ItemList.new()
-	lista.auto_height = true
-	lista.auto_width = true
+	# Keep the tab within the existing panel; long categories scroll.
+	lista.auto_height = false
+	lista.auto_width = false
+	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
+	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
 	lista.max_columns = 4
 	lista.fixed_icon_size = Vector2i(96, 96)
 
diff --git a/default_bus_layout.tres b/default_bus_layout.tres
new file mode 100644
index 0000000..e820d8e
--- /dev/null
+++ b/default_bus_layout.tres
@@ -0,0 +1,27 @@
+[gd_resource type="AudioBusLayout" format=3]
+
+[resource]
+bus/0/name = &"Master"
+bus/0/solo = false
+bus/0/mute = false
+bus/0/bypass_fx = false
+bus/0/volume_db = 0.0
+bus/0/send = &""
+bus/1/name = &"Music"
+bus/1/solo = false
+bus/1/mute = false
+bus/1/bypass_fx = false
+bus/1/volume_db = 0.0
+bus/1/send = &"Master"
+bus/2/name = &"SFX"
+bus/2/solo = false
+bus/2/mute = false
+bus/2/bypass_fx = false
+bus/2/volume_db = 0.0
+bus/2/send = &"Master"
+bus/3/name = &"Ambience"
+bus/3/solo = false
+bus/3/mute = false
+bus/3/bypass_fx = false
+bus/3/volume_db = 0.0
+bus/3/send = &"Master"
diff --git a/main.gd b/main.gd
index 9aeb7ad..74860b5 100644
--- a/main.gd
+++ b/main.gd
@@ -51,8 +51,8 @@ func _ready() -> void:
 	#spawn entities
 	if is_instance_valid(entity_manager):
 		entity_manager.spawn_entity(entities, Vector2(300, 300),EntityManager.EntityType.PLAYER)
-		station_manager.interaction_started.connect(entity_manager.player.play_interaction)
-		station_manager.interaction_finished.connect(entity_manager.player.finish_interaction)
+		station_manager.interaction_started.connect(_on_minigame_started)
+		station_manager.interaction_finished.connect(_on_minigame_finished)
 		entity_manager.setup(entities, Vector2(300, 300))
 
 	
@@ -62,6 +62,7 @@ func _ready() -> void:
 	
 	#signals
 	game_manager.decorating_changed.connect(furniture_manager.set_editing_enabled)
+	game_manager.state_changed.connect(_on_game_state_changed)
 	station_manager.step_completed.connect(order_manager.complete_step)
 	station_manager.preparation_finished.connect(order_manager.finish_order)
 	entity_manager.customer_created.connect(_on_customer_created)
@@ -133,10 +134,31 @@ func _on_room_changing() -> void:
 	entity_manager.suspend_room()
 	
 func _on_upgrade_attempt(station: BaseStation, price: int) -> void:
-	if not station.can_upgrade():
+	if game_manager.current_state != GameManager.GameState.PLAYING or not station.can_upgrade():
 		return
 
+	# Consume this world action once, even if station hitboxes overlap.
+	get_viewport().set_input_as_handled()
 	if game_manager.try_spend_money(price):
 		station.upgrade()
 	else:
 		print("Not enough money")
+
+
+func _on_game_state_changed(state: GameManager.GameState) -> void:
+	var playing := state == GameManager.GameState.PLAYING
+	var can_move := state in [GameManager.GameState.PLAYING, GameManager.GameState.DECORATING]
+	entity_manager.player.set_movement_locked(not can_move)
+	station_manager.interactions_enabled = playing
+	scene_manager.transitions_enabled = playing
+
+
+func _on_minigame_started() -> void:
+	entity_manager.player.play_interaction()
+	game_manager.set_game_state(GameManager.GameState.MINIGAME)
+
+
+func _on_minigame_finished() -> void:
+	entity_manager.player.finish_interaction()
+	if game_manager.current_state == GameManager.GameState.MINIGAME:
+		game_manager.set_game_state(GameManager.GameState.PLAYING)
diff --git a/project.godot b/project.godot
index 4815801..ab71523 100644
--- a/project.godot
+++ b/project.godot
@@ -93,6 +93,12 @@ music={
 ]
 }
 
+move_furniture={
+"deadzone": 0.2,
+"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":71,"key_label":0,"unicode":103,"location":0,"echo":false,"script":null)
+]
+}
+
 [physics]
 
 3d/physics_engine="Jolt Physics"
PATCH_ALL_B7707E2
  ;;

esac
if [[ "$mode" == "--diff" ]]; then
  cat "$temp"
  exit 0
fi
root="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "ERRO: entra na raiz do repositorio Git do cafe." >&2; exit 1; }
cd "$root"
[[ -f project.godot && -f main.gd && -d Managers && -d Stations ]] || { echo "ERRO: nao encontrei o projeto Godot na raiz Git." >&2; exit 1; }
echo "Base esperada: b7707e2 | Parte: $stage | Operacao: $mode"
echo "HEAD atual: $(git rev-parse --short HEAD)"
args=()
if [[ "$mode" == "--reverse" ]]; then args+=("-R"); fi
if ! git apply "${args[@]}" --whitespace=nowarn --check "$temp"; then
  if [[ "$mode" != "--reverse" ]] && git apply -R --whitespace=nowarn --check "$temp" >/dev/null 2>&1; then
    echo "A parte selecionada parece ja estar aplicada. Nenhuma alteracao." >&2
  else
    echo "O patch nao e aplicavel neste estado. Nenhuma alteracao feita. Revê git status e git diff." >&2
  fi
  exit 1
fi
if [[ "$mode" == "--check" ]]; then
  echo "OK: patch aplicavel. Nenhum ficheiro alterado."
else
  git apply "${args[@]}" --whitespace=nowarn "$temp"
  echo "OK: operacao concluida. Revê git diff --stat e testa no Godot."
fi
