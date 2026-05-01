local colors = require("richtext.color")
local str_string = "string"
local lang = {
	scripts = {},
	default_language = "en",
	current_language = "en",
	supported_languages = {
		"en",
		"zhCN",
		"ja",
		"ko",
		"fr",
		"de",
		"es",
		"ptBR",
		"pl"
	},
	font_file_path = "utilities/fonts/",
	fonts = {
		body = nil,
		heading = nil,
		body = {
			default = "body",
			ja = "ja_body",
			ko = "ko_body",
			zhCN = "zhCN_body"
		},
		heading = {
			de = "nonen_heading",
			default = "heading",
			es = "nonen_heading",
			fr = "nonen_heading",
			ja = "ja_heading",
			ko = "ko_heading",
			pl = "nonen_heading",
			ptBR = "nonen_heading",
			zhCN = "zhCN_heading"
		}
	},
	gui_node_sizes = {}
}

function lang.txt(text_id, replace_params)
	if not lang.text_data[text_id] then
		print("lang text missing", text_id)

		return text_id
	end

	local result = lang.text_data[text_id][lang.current_language]

	if not result or string.len(result) == 0 then
		result = lang.text_data[text_id][lang.default_language]
	end

	if replace_params then
		for to_replace, replace_with in pairs(replace_params) do
			result = string.gsub(result, to_replace, replace_with)
		end
	end

	return result
end

function lang.does_text_exist(text_id)
	return lang.text_data[text_id] ~= nil
end

function lang.detect_language()
	local info = sys.get_sys_info()
	local language = info.language

	if language == "pt" then
		if info.territory == "BR" then
			language = "ptBR"
		end
	elseif language == "zh" then
		if info.territory == "TW" or info.territory == "HK" then
			language = "zhTW"
		else
			language = "zhCN"
		end
	elseif language == "es-419" then
		language = "es"
	end

	language = string.gsub(language, "-", "")
	language = string.gsub(language, "_", "")

	return language
end

function lang.set_language(target_language)
	lang.current_language = target_language
end

function lang.get_font(font_name, override_language)
	local language = override_language or lang.current_language
	local fonts = lang.fonts[font_name]

	if not fonts then
		return
	end

	if not fonts[language] then
		return fonts.default
	else
		return fonts[language]
	end
end

function lang.set_font(node, font_name)
	if not node or not font_name then
		return
	end

	if type(node) == str_string then
		node = gui.get_node(node)
	end

	gui.set_font(node, lang.get_font(font_name))
end

local function get_script()
	local script = debug.getinfo(4, "S")
	script = script or debug.getinfo(1, "S")

	return script
end

function lang.store_gui_base_metrics(node)
	local script = get_script()

	if not script or not script.short_src or not node then
		return
	end

	if type(node) == str_string then
		node = gui.get_node(node)
	end

	local node_id = gui.get_id(node)

	if not lang.gui_node_sizes[script.short_src] then
		lang.gui_node_sizes[script.short_src] = {}
	end

	if not lang.gui_node_sizes[script.short_src][node_id] then
		lang.gui_node_sizes[script.short_src][node_id] = {
			scale = nil,
			size = nil,
			size = gui.get_size(node),
			scale = gui.get_scale(node)
		}
	end
end

function lang.get_gui_base_metrics(node)
	local script = get_script()

	if not script or not script.short_src then
		return
	end

	if not lang.gui_node_sizes[script.short_src] then
		return
	end

	if type(node) == str_string then
		node = gui.get_node(node)
	end

	return lang.gui_node_sizes[script.short_src][gui.get_id(node)]
end

function lang.set_gui_text(node, font, text_id, replace_params)
	if type(node) == str_string then
		node = gui.get_node(node)
	end

	lang.store_gui_base_metrics(node)
	lang.set_font(node, font)
	gui.set_text(node, lang.txt(text_id, replace_params))
end

function lang.format_gui_text(node)
	if type(node) == str_string then
		node = gui.get_node(node)
	end

	local base_metrics = lang.get_gui_base_metrics(node)
	local has_linebreak = gui.get_line_break(node)
	local font = gui.get_font_resource(gui.get_font(node))
	local text = gui.get_text(node)
	local metrics = resource.get_text_metrics(font, text, {
		line_break = nil,
		width = nil,
		line_break = has_linebreak,
		width = base_metrics.size.x
	})
	local x_size = base_metrics.size.x
	local scale_mod = 1

	if not has_linebreak then
		if base_metrics.size.x < metrics.width then
			scale_mod = 1 / (metrics.width / base_metrics.size.x)
		end

		if base_metrics.size.y > 0 and base_metrics.size.y < metrics.height * scale_mod then
			local height_mod = base_metrics.size.y / (metrics.height * scale_mod)
			scale_mod = scale_mod * height_mod
		end
	elseif base_metrics.size.y > 0 and base_metrics.size.y < metrics.height then
		scale_mod = 1 / (metrics.height / base_metrics.size.y)
		local increment = 0.05
		local scale_test = 1
		local best_scale_mod = scale_mod

		for i = 1, 20 do
			scale_test = 1 + i * increment
			metrics = resource.get_text_metrics(font, text, {
				line_break = nil,
				width = nil,
				line_break = has_linebreak,
				width = base_metrics.size.x * scale_test
			})

			if base_metrics.size.y < metrics.height * scale_mod * scale_test then
				-- Nothing
			elseif base_metrics.size.x >= metrics.width * scale_mod * scale_test then
				best_scale_mod = scale_mod * scale_test
			end
		end

		scale_mod = best_scale_mod
		x_size = x_size / scale_mod
	end

	gui.set(node, "size.x", x_size)
	gui.set_scale(node, base_metrics.scale * scale_mod)

	return {
		base_metrics = nil,
		calculated_scale = nil,
		current_metrics = nil,
		scale_mod = nil,
		base_metrics = base_metrics,
		current_metrics = metrics,
		scale_mod = scale_mod,
		calculated_scale = base_metrics.scale * scale_mod
	}
end

function lang.set_gui_color(node, color)
	gui.set_color(node, colors.COLORS[color])
end

function lang:set_label(component, font, text_id, replace_params)
	go.set(component, "font", self[lang.get_font(font)])
	label.set_text(component, lang.txt(text_id, replace_params))
end

local update_mode = "automatic"

function lang.get_unique_characters()
	if not utf8 then
		return
	end

	local results = {}

	for _, code in pairs(lang.supported_languages) do
		local unique = {}

		for key, data in pairs(lang.text_data) do
			for lang_code, lang_data in pairs(data) do
				if lang_code == code then
					utf8.gsub(lang_data, ".", function (c)
						unique[c] = true
					end)
				end
			end
		end

		local ordered_chars = {}

		for char in pairs(unique) do
			table.insert(ordered_chars, char)
		end

		table.sort(ordered_chars, function (a, b)
			return a < b
		end)

		local output = ""

		for _, char in ipairs(ordered_chars) do
			if char ~= "\n" and char ~= "\"" and char ~= "'" and char ~= "\\" then
				output = output .. char
			end
		end

		results[code] = output
	end

	if sys.get_engine_info().is_debug then
		local languages_to_update_chars = {
			ja = true,
			ko = true,
			zhCN = true
		}
		local manual_languages_printed = {}

		for _, data in pairs(lang.fonts) do
			for language_code, font_name in pairs(data) do
				if languages_to_update_chars[language_code] then
					local unique_chars = results[language_code]

					if update_mode == "manual" then
						if not manual_languages_printed[language_code] then
							print("output for ", language_code)
							print("characters: \"" .. unique_chars .. "()%-" .. "\"")
						end

						manual_languages_printed[language_code] = true
					end

					if update_mode == "automatic" then
						local file_path = lang.font_file_path .. font_name .. ".font"
						local file = io.open(file_path, "r")

						if not file then
							print("Failed to open the font file for reading.", file_path)

							return
						end

						local content = file:read("*a")

						file:close()

						local lines = {}

						for line in content:gmatch("([^\r\n]*)\r?\n?") do
							table.insert(lines, line)
						end

						if #lines > 0 and lines[#lines] == "" then
							table.remove(lines, #lines)
						end

						if #lines > 0 then
							table.remove(lines, #lines)
						end

						table.insert(lines, "characters: \"" .. unique_chars .. " !#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[]^_`abcdefghijklmnopqrstuvwxyz{|}~" .. "\"")

						local new_content = table.concat(lines, "\n")
						file = io.open(file_path, "w")

						if not file then
							print("Failed to open the font file for writing.", file_path)

							return
						end

						file:write(new_content)
						file:close()
					end
				end
			end
		end

		if update_mode == "automatic" then
			print("Lang unique characters updated! Need to build again for results.")
		elseif update_mode == "manual" then
			print("Lang characters all printed out! Manual mode used, so you need to paste the characters in yourself.")
		end
	end

	return results
end

lang.text_data = {
	cutscene_trailer1 = {
		de = "In der Nacht meines Aufstiegs ...",
		en = "В ночь моего вознесения...",
		es = "En la noche de mi ascensión...",
		fr = "La nuit de mon ascension...",
		ja = "昇華の夜、 私は……",
		ko = "내가 승천하던 그날 밤...",
		pl = "W noc mego wstąpienia…",
		ptBR = "Na noite da minha ascensão,",
		zhCN = "那天夜里， 我即将飞升……"
	},
	cutscene_trailer2 = {
		de = "Wurde ich von meinem eigenen Fleisch verraten ...",
		en = "меня предала собственная плоть...",
		es = "Mi propia carne me traicionó...",
		fr = "Je fus trahi par ma propre chair...",
		ja = "己の肉体に裏切られた……",
		ko = "난 나의 몸으로부터 배신당했다...",
		pl = "zdradziło mnie moje mięso...",
		ptBR = "fui traído pela minha própria pele...",
		zhCN = "却遭肉体背叛……"
	},
	cutscene_trailer3 = {
		de = "… Meinem eigenen Leib.",
		en = "...моё собственное тело.",
		es = "Mi propio cuerpo...",
		fr = "... Mon propre corps.",
		ja = "……己の体に。 ",
		ko = "...나의 신체로부터 말이다",
		pl = "...moje własne ciało.",
		ptBR = "...pelo o meu próprio corpo.",
		zhCN = "……被自己的躯体背叛。 "
	},
	cutscene_trailer4 = {
		de = "In der Erde begraben, um eine Ewigkeit im Hass zu verrotten.",
		en = "Погребённый под землёй, я был обречён целую вечность гнить, переполненный злобой.",
		es = "Me enterró para que pasara la eternidad pudriéndome con odio.",
		fr = "Enterré pour l’éternité, mon esprit consumé par la haine...",
		ja = "土の下で、 永遠に憎悪を募らせることになった。 ",
		ko = "땅속에 묻힌 채 곪아 터질듯한 증오를 안고 오랜 시간을 버텨왔다.",
		pl = "Zostałem pochowany sześć stóp pod ziemią, bym gnił tam do końca świata.",
		ptBR = "Me enterrou à sete palmos para passar a eternidade apodrecendo à mercê da inimizade.",
		zhCN = "将我深埋地下， 永世以仇恨度日。 "
	},
	cutscene_trailer5 = {
		de = "Während mein abscheuliches Fleisch plant, ewig zu leben.",
		en = "Пока моя омерзительная плоть замышляет жить вечно.",
		es = "Mientras mi abominable carne planea vivir eternamente.",
		fr = "Tandis que ma chair abominable trame des plans pour vivre éternellement.",
		ja = "忌まわしき肉体は永遠の生を得ようとしている。 ",
		ko = "나의 혐오스러운 육신이 영생을 꿈꾸는 동안 말이다.",
		pl = "A me nikczemne ciało planuje żyć wiecznie.",
		ptBR = "Enquanto a anomalia que é o meu corpo trama para viver pra sempre.",
		zhCN = "而我可恶的肉体企图永存不朽。 "
	},
	cutscene_trailer6 = {
		de = "Das darf nicht sein!",
		en = "Этому не бывать!",
		es = "¡No puedo permitirlo!",
		fr = "C’est inadmissible !",
		ja = "負けてなるものか！ ",
		ko = "결코 용서할 수 없다!",
		pl = "Nie godzę się na to!",
		ptBR = "Isso não pode ficar assim!",
		zhCN = "它休想！ "
	},
	cutscene_trailer7 = {
		de = "Ich werde eine Armee aufstellen und die natürliche Ordnung wiederherstellen.",
		en = "Я подниму армию и восстановлю естественный порядок вещей.",
		es = "Crearé un ejército para restaurar el orden natural.",
		fr = "Je vais lever une armée et rétablir l’ordre naturel !",
		ja = "兵を挙げ、 自然の秩序を取り戻してみせよう。 ",
		ko = "군대를 일으켜 자연의 질서를 회복할 것이다.",
		pl = "Zbiorę armię i przywrócę naturalny porządek świata!",
		ptBR = "Vou levantar um exército para restaurar a ordem.",
		zhCN = "我将举兵恢复自然的秩序。 "
	},
	cutscene_trailer8 = {
		de = "Fleisch vergeht!",
		en = "Плоть преходяща!",
		es = "¡La carne es efímera!",
		fr = "La chair est temporaire !",
		ja = "肉体は仮初！ ",
		ko = "육신은 일시적이나!",
		pl = "Ciało jest tymczasowe!",
		ptBR = "A carne é temporária!",
		zhCN = "肉体不可长存！ "
	},
	cutscene_trailer9 = {
		de = "Knochen sind ewig!",
		en = "Кости вечны!",
		es = "¡El hueso perdura!",
		fr = "Les ossements sont éternels !",
		ja = "骨は永遠なり！ ",
		ko = "해골은 영원하다!",
		pl = "Kości są wieczne!",
		ptBR = "Mas o osso é eterno!",
		zhCN = "白骨方得永久！ "
	},
	trailer_play_demo = {
		de = "SPIELE JETZT DIE DEMO",
		en = "УЖЕ ДОСТУПНО",
		es = "JUEGA YA A LA DEMO",
		fr = "JOUEZ À LA DÉMO",
		ja = "ぜひデモをプレイしてください",
		ko = "지금 바로 데모를 플레이하세요",
		pl = "ZAGRAJ W DEMO",
		ptBR = "JOGUE A DEMO AGORA",
		zhCN = "立刻体验试玩版"
	},
	trailer_play_demo = {
		de = "JETZT VERFÜGBAR",
		en = "УЖЕ ДОСТУПНО",
		es = "YA DISPONIBLE",
		fr = "DISPONIBLE",
		ja = "発売中",
		ko = "절찬리 발매 중",
		pl = "GRA JUŻ DOSTĘPNA",
		ptBR = "JÁ DISPONÍVEL",
		zhCN = "现已发售"
	},
	cutscene_dungeon1 = {
		de = "Ich sprenge meine Fesseln und breche durch die Granitplatte, die auf ewig mein Gefängnis sein sollte.",
		en = "Я разрываю свои цепи и проламываю гранитную плиту, что должна была удерживать меня целую вечность.",
		es = "Rompo mis cadenas y emerjo a través de la losa de granito que se suponía que debía retenerme para el resto de la eternidad.",
		fr = "Je me libère de mes chaînes et brise la dalle de granit destinée à me contenir pour l’éternité.",
		ja = "私は鎖を断ち切り、 永遠に自分を封じ込めるはずだった花崗岩の墓石を抜け出した。 ",
		ko = "나는 쇠사슬을 끊고 날 영원속에 가두려고 했던 화강암을 부숴버렸다.",
		pl = "Zrywam łańcuchy i niszczę granitową płytę, która miała więzić mnie przez całą wieczność.",
		ptBR = "Me liberto de minhas correntes e arrebento a placa de granito que estava destinada a me conter pela eternidade.",
		zhCN = "我挣脱枷锁， 冲破了本应将我囚禁一生的花岗岩墓板。 "
	},
	cutscene_dungeon2 = {
		de = "Mit einer Horde aus Knochen unter meinem Befehl schlage ich mich durch die fleischigen Abscheulichkeiten, die mein Grab bewachen. Zeit für meine Rache.",
		en = "Повелевая костяной ордой, я прорубаюсь сквозь мясные мерзости, что стерегут мою гробницу. Настал час мести.",
		es = "Con una horda de huesos a mi disposición, atravieso las carnosas abominaciones que protegen mi tumba. Es la hora de buscar venganza.",
		fr = "À la tête d’une horde d’ossements, je taille en pièces les abominations de chair qui gardent mon tombeau. Le temps est venu de me venger.",
		ja = "骨の軍勢を従え、 私の墓を守っている肉塊どもを切り刻んでやるのだ。 復讐の時が来た。 ",
		ko = "나를 따르는 해골 군단들을 이끌고, 나의 무덤을 지키던 역겹기 그지없는 살덩이들을 벨 것이다. 드디어 복수의 시간이 온 것이다.",
		pl = "Razem z moją lojalną hordą kościanych wojowników przebijam się przez żywe abominacje, które strzegą mojego grobu. Nadszedł czas, by się zemścić.",
		ptBR = "Com uma horda de ossos à minha disposição, passo pelas abominações de carne que protegem o meu túmulo. É hora de buscar a minha vingança.",
		zhCN = "我率领着骷髅部队， 从看守坟墓的肉块中杀出一条血路。 是时候复仇了。 "
	},
	cutscene_sewer1 = {
		de = "Es überrascht kaum, dass das schmutzige Fleisch seinen Weg in die Kanalisation gefunden hat, wo es in Ruhe gären und sich teilen kann. Wir machen uns daran, die übelriechenden Kloaken zu säubern.",
		en = "Нет ничего удивительного в том, что гнусная плоть укрылась в сточных каналах, где может без помех гноиться и множиться. Мы приступаем к очищению зловонных клоак.",
		es = "Tiene sentido que la asquerosa carne busque adentrarse por las alcantarillas, donde puede pudrirse y reproducirse tranquilamente. Nuestra misión era limpiar las malolientes cloacas.",
		fr = "Il est logique que la chair immonde cherche à se réfugier dans les égouts, où elle peut suppurer et se diviser à son aise... Nous avons entrepris de nettoyer ces cloaques malodorants.",
		ja = "汚らわしい肉塊が下水道に入り込み、 静かに腐敗し分裂していくのは理にかなっている。 そこで、 悪臭漂う汚物だめの清掃に乗り出した。 ",
		ko = "더러운 살점이 하수도로 기어들어가, 그곳에서 평화롭게 썩고 증식하려 들 것이라는 건 당연한 일이었지. 우리는 그 악취 나는 오물 구덩이들을 소탕하기 시작했다.",
		pl = "Można zrozumieć, dlaczego ohydne ciało chciałoby udać się do ścieków, gdzie mogłoby w spokoju gnić i się mnożyć. Wyruszyliśmy, by oczyścić to parszywe miejsce.",
		ptBR = "Nada mais lógico que aquela carne imunda procuraria o seu caminho até os esgotos, onde ela pode se putrefazer e se dividir em paz. Começamos com a limpeza das fossas sépticas malcheirosas.",
		zhCN = "污秽的血肉钻进下水道， 显然是想找个安静的敌方溃烂、 增殖。 我们开始清扫臭不可闻的下水道。 "
	},
	cutscene_sewer2 = {
		de = "Mit grimmiger Entschlossenheit waten wir durch den fauligen Schlamm, aber wir finden meinen Leib nicht in der Verwesung.",
		en = "С мрачной решимостью мы бредём сквозь гнилостную жижу, но так и не находим моего тела среди этого тления.",
		es = "Avanzamos entre mugre pestilente con determinación, pero no logramos encontrar mi cuerpo entre tanta putrefacción.",
		fr = "Nous pataugeons dans la boue putride avec une détermination sinistre, mais ne parvenons pas à trouver mon corps parmi la décomposition environnante.",
		ja = "断固たる決意で不快な泥の中を進むが、 私の肉体はなかなか見つからない。 ",
		ko = "단호한 결의 속에 부패한 배설물을 헤치며 걸었지만, 그 안에서 내 몸뚱이를 찾지 못했다.",
		pl = "Z ponurą determinacją przebijaliśmy się przez odrażające łajno, jednak nie odnaleźliśmy wśród wszechobecnego rozkładu mojego ciała.",
		ptBR = "Passamos da imundície pútrida com uma lúgubre determinação, ainda assim, fracassamos em encontrar o meu corpo entre a podridão.",
		zhCN = "我们咬牙在腐臭的淤泥中穿行， 却没能找到我的肉体。 "
	},
	cutscene_cemetery1 = {
		de = "Wir kehren zurück zu den geweihten Stätten, an denen feiger Verrat meinen bevorstehenden Aufstieg vereitelte.",
		en = "Мы возвращаемся на священные земли, где трусливое предательство сорвало моё близкое вознесение.",
		es = "Regresamos a los terrenos sagrados donde la traición más cobarde truncó mi inminente ascenso.",
		fr = "Nous retournons sur les terres sacrées où une lâche trahison a contrecarré mon ascension imminente.",
		ja = "我らは聖なる地に戻った。 腑抜けの裏切り者が、 私の昇華を阻んだ場所だ。 ",
		ko = "우리는 비열한 배신자들이 나의 승천을 저지한 그 신성한 땅으로 돌아간다.",
		pl = "Powracamy na uświęcone ziemie, gdzie akt tchórzliwej zdrady pokrzyżował moje plany. ",
		ptBR = "Voltamos aos solos sagrados, onde a traição covarde frustrou a minha ascensão iminente.",
		zhCN = "我们回到了那片圣地。 卑怯的叛徒曾在这里阻止了我的飞升仪式。 "
	},
	cutscene_cemetery2 = {
		de = "Meine Befürchtungen fallen auf allzu fruchtbaren Boden, denn Horden der auferstandenen Toten setzen uns zu.",
		en = "Боюсь, мои подозрения вот-вот подтвердятся: на нас обрушиваются орды восставших мертвецов.",
		es = "Sospecho que mis temores pronto se harán realidad, pues nos topamos con hordas de muertos revividos.",
		fr = "Je crains que mes soupçons ne se confirment bientôt, car nous voilà attaqués par des hordes de morts-vivants.",
		ja = "嫌な予感が当たりそうだ。 蘇った死者の群れが、 我らに襲いかかってくる。 ",
		ko = "부활한 망자 무리가 우릴 포위한 것을 보니, 나의 의심이 현실이 될 것 같아 두렵다.",
		pl = "Obawiam się, że moje podejrzenia wkrótce się potwierdzą, bo zaczynają otaczać nas hordy żywych trupów.",
		ptBR = "Receio que as minhas suspeitas sejam logo confirmadas, já que estamos sendo atacados pelas hordas dos mortos ressuscitados.",
		zhCN = "恐怕我的忧虑很快就会应验了——复生的亡者正成群结队向我们扑来。 "
	},
	cutscene_cemetery3 = {
		de = "Ich knirsche rasend mit den Zähnen, als wir den Ort erreichen, an dem mir MEIN Aufstieg verhießen war, MEIN Weg zur unbegrenzten Herrschaft!",
		en = "Я скрежещу зубами от ярости, когда мы ступаем на место, где должно было свершиться МОЁ вознесение, МОЙ путь к безудержному могуществу!",
		es = "Rechino los dientes con furia cuando llegamos al lugar del que debía ser mi ascenso, mi elevación al dominio desenfrenado.",
		fr = "Je grince des dents de rage alors que nous arrivons sur le site de ce qui aurait dû être MON ascension, MON accès à une maîtrise sans entraves !",
		ja = "私が昇華し、 際限なき力を手にするはずだった場に辿り着いた。 怒りで歯を食いしばる！ ",
		ko = "나의 승천이, 나의 무한한 패권이 이뤄질뻔한 곳에 도착하니 분노에 차서 이를 갈게 되는구나.",
		pl = "Wściekle zgrzytam zębami, gdyż docieramy do miejsca, gdzie to JA miałem dokonać wzniesienia, to JA miałem stać się wszechpotężny!",
		ptBR = "Estou rangendo os meus dentes de tanta raiva ao chegarmos no local onde deveria ser a MINHA ascensão, a MINHA subida à maestria desenfreada!",
		zhCN = "我咬紧牙关， 怒不可遏。 我们抵达了原本属于“我”的飞升之地， 属于“我”那无拘无束的主宰之路！ "
	},
	cutscene_cemetery4 = {
		de = "Es ist offensichtlich, dass mein Leib das Ritual in meiner Abwesenheit vollendet hat. Er wird unfassbare Macht erlangt haben … Doch das genügt nicht, um mich aufzuhalten.",
		en = "Ясно как день: в моё отсутствие тело завершило ритуал. Оно обрело непостижимую силу... Но и этого не хватит, чтобы меня остановить.",
		es = "Está claro que mi cuerpo ha realizado el ritual en mi ausencia. Habrá obtenido un poder inimaginable..., pero no será suficiente para detenerme.",
		fr = "Il ne fait aucun doute que mon corps a accompli le rituel en mon absence. Ce faisant, il aura vraisemblablement acquis une puissance insondable… Mais cela ne suffira pas à m’arrêter !",
		ja = "私の居ぬ間に、 我が肉体が儀式を遂行したことは一目瞭然だ。 計り知れない力を得たことだろう……だが、 それでも私は止められない。 ",
		ko = "내가 없는 동안 나의 몸이 의식을 올린 것이 틀림없다. 아마도 이루 말할 수 없는 힘을 손에 넣겠지... 하지만, 그것만으로는 날 막을 수 없다.",
		pl = "Najwyraźniej me ciało przeprowadziło rytuał pod moją nieobecność. Zdobędzie niewyobrażalną moc... ale to nie wystarczy, by mnie powstrzymać.",
		ptBR = "Está bem claro que o meu corpo realizou o ritual na minha ausência. Ele recebeu um poder imensurável... Mas isso não bastará para me conter.",
		zhCN = "显然， 我的肉身趁我缺位时完成了仪式。 它获得了难以想象的力量……但仅凭这点力量， 还不足以阻止我的步伐。 "
	},
	cutscene_arena1 = {
		de = "Wir betreten die Arena, die gellenden Rufe und das Geheul der fleischigen Biester übertönt fast meine Befehle. Sie haben sich versammelt, um unserem Untergang beizuwohnen.",
		en = "Мы входим на арену, и мои приказы едва не тонут в визге насмешек и вое плотских тварей, собравшихся поглазеть на нашу гибель.",
		es = "Entramos en la arena y mis órdenes apenas se oyen entre el rugido ensordecedor de los abucheos y los aullidos de los enemigos carnosos reunidos para contemplar nuestra caída.",
		fr = "Nous entrons dans l’Arène, mes ordres presque noyés par les huées stridentes et les hurlements des abominations de chair venues assister à notre débâcle.",
		ja = "闘技場に足を踏み入れた。 私の指示は、 我らの破滅を見物せんと集った肉付きのよい魔物どもの金切り声と嘲笑にかき消されそうだ。 ",
		ko = "투기장에 들어선다. 우리의 몰락을 구경하기 위해 모인 욕망에 가득 찬 악마들이 내지르는 야유와 울음소리에 나의 명령은 거의 들리지 않는다.",
		pl = "Wkraczamy na arenę, a moje rozkazy są niemal całkowicie zagłuszone przez drwiny i ryki parszywych brył mięsa, które zgromadziły się, by stać się świadkami naszej porażki.",
		ptBR = "Entramos na Arena, os meus comandados quase se afogaram por causa das vaias estridentes e dos uivos dos demônios carnais para presenciarem a nossa morte.",
		zhCN = "我们走进了竞技场。 我的命令声几乎被刺耳的嘲笑、 尖啸声淹没。 血肉凝成的恶魔聚集于此， 等着观赏我们自取灭亡的模样。 "
	},
	cutscene_arena2 = {
		de = "Wir wissen nur zu gut, dass es sich um eine Falle handelt.",
		en = "Мы слишком хорошо знаем: это ловушка.",
		es = "Sabemos perfectamente que es una trampa.",
		fr = "Nous savons pertinemment que c’est un piège.",
		ja = "言うまでもない。 罠だ。 ",
		ko = "그런 것들은 전부 함정이란 사실을 알고 있다.",
		pl = "Dobrze wiemy, że to pułapka.",
		ptBR = "Temos pleno conhecimento de que é uma armadilha.",
		zhCN = "我们心知肚明， 这是个陷阱。 "
	},
	cutscene_arena3 = {
		de = "Es bereitet mir großes Vergnügen, dem Publikum beim Verstummen zuzuhören, während wir Champion um Champion niederstrecken. Wir nähern uns unserem endgültigen Ziel.",
		en = "Мне доставляет великое удовольствие слышать, как толпа смолкает, когда мы низвергаем одного чемпиона за другим. Мы близки к нашей высшей цели.",
		es = "Me satisface oír cómo los gritos del público van acallándose a medida que acabamos con campeón tras campeón. Nos estamos acercando al objetivo definitivo.",
		fr = "J’éprouve un immense plaisir à entendre les clameurs de la foule diminuer à mesure que nous abattons champion après champion. Nous approchons de notre cible finale.",
		ja = "覇者を葬り去るたびに、 観客が静まり返っていくのは何とも愉快だ。 我らは着実に、 最終目標へと近付いている。 ",
		ko = "챔피언들을 해치울 때마다 관객석이 조용해지는 것을 들으며 크나큰 희열을 느낀다. 궁극의 목적에 가까워져 가고 있다.",
		pl = "Raduje mnie, gdy słyszę, że widownia staje się coraz cichsza, widząc naszych kolejnych czempionów. Jesteśmy coraz bliżej osiągnięcia celu.",
		ptBR = "Sinto um grande prazer ao ouvir o público ficar em silêncio após despachar campeão atrás de campeão. Estamos nos aproximando de nosso alvo supremo.",
		zhCN = "斗士一个接一个落败， 我欣然听着观众席逐渐鸦雀无声。 我们离最终的目标越来越近了。 "
	},
	cutscene_arena4 = {
		de = "Sie wissen es. Und sie fürchten uns.",
		en = "Они знают это. И они боятся нас.",
		es = "Lo saben. Y nos temen.",
		fr = "Ils le savent. Et ils nous craignent.",
		ja = "奴らもそれを知り、 我らを恐れている。 ",
		ko = "그들도 알고 있다. 그리고 놈들은 우릴 두려워한다.",
		pl = "Wiedzą o tym. I boją się nas.",
		ptBR = "Eles sabem disso. E eles nos temem.",
		zhCN = "他们很清楚。 他们正为此而恐惧。 "
	},
	cutscene_cathedral1 = {
		de = "Wir betreten die Kathedrale des Fleisches, um uns unserer größten Herausforderung zu stellen.",
		en = "Мы вступаем в Собор Плоти, чтобы встретить величайшее из наших испытаний.",
		es = "Entramos en la Catedral de Carne para enfrentarnos a nuestro mayor desafío.",
		fr = "Nous entrons dans la Cathédrale de Chair pour y relever notre plus grand défi à ce jour.",
		ja = "最大の試練に立ち向かうべく、 我らは肉の大聖堂へと足を踏み入れた。 ",
		ko = "가장 거대한 도전에 맞서기 위해 육신의 성당에 들어간다.",
		pl = "Wkraczamy do Katedry Ciała, by zmierzyć się z największym do tej pory wyzwaniem.",
		ptBR = "Entramos na Catedral da Carne para enfrentar o maior desafio já presenciado por nós.",
		zhCN = "我们进入血肉大教堂， 迎接迄今为止最大的挑战。 "
	},
	cutscene_cathedral2 = {
		de = "Eine Monstrosität fällt nach der anderen, wir besiegen die Abscheulichkeiten, die mein Leib in seinem widerwärtigen Streben hervorgebracht hat.",
		en = "Чудовище за чудовищем, мы сокрушаем мерзости, которые моё тело породило ради своих гнусных замыслов.",
		es = "Monstruosidad tras monstruosidad, derrotamos a las abominaciones conjuradas por mi cuerpo para obtener su odioso fin.",
		fr = "L’une après l’autre, nous venons à bout de ces abominations que mon corps a fait naître pour servir ses fins odieuses.",
		ja = "次から次へと現れる化け物を倒していく。 不愉快な目的を果たそうとする我が肉体が呼び出した者たちを。 ",
		ko = "나의 육신이 만들어낸 추악한 존재들을 차례대로 물리치며, 이 끔찍한 결말을 쫓는다.",
		pl = "Niszczymy straszliwe abominacje, które me ciało stworzyło, by osiągnąć swe nikczemne cele.",
		ptBR = "Uma monstruosidade atrás de outra, derrotamos as abominações conjuradas pelo meu corpo na busca de seu abominável fim.",
		zhCN = "怪物前赴后继地涌来。 我的肉身为了它那腐臭不堪的目的， 召唤出无数畸形怪物， 被我和我的军团逐一击败。 "
	},
	cutscene_cathedral3 = {
		de = "Wir erreichen endlich das innere Heiligtum, in dem mein verabscheuenswerter Kadaver ausharrt.",
		en = "Наконец мы достигаем внутреннего святилища, где нас поджидает моя отвратительная туша.",
		es = "Por fin llegamos al santuario interior, donde mi despreciable carcasa nos espera.",
		fr = "Nous arrivons enfin au saint des saints, où ma carcasse répugnante nous attend.",
		ja = "ついに聖所へと辿り着くと、 我が忌まわしき肉体が待ち構えていた。 ",
		ko = "마침내 나의 혐오스러운 육신이 기다리고 있는 내실에 도착했다.",
		pl = "W końcu docieramy do komnaty, w której oczekuje na nas moje obmierzłe truchło.",
		ptBR = "Finalmente chegamos ao santuário secreto, onde a minha carcaça repugnante nos espera.",
		zhCN = "我们终于来到教堂的私室。 我那句可憎的躯壳已经等候我们多时。 "
	},
	cutscene_cathedral4 = {
		de = "Unser Disput braust auf, mit viel Klang und Wut.",
		en = "Мы схватываемся, и воздух сотрясают ярость и грохот.",
		es = "Nos enfrentamos con gran furia.",
		fr = "Nous combattons avec force bruit et fureur...",
		ja = "我らは怒り狂い、 ぶつかり合う。 ",
		ko = "크게 함성을 지르고 분노에 차올라 싸운다.",
		pl = "Wściekle i głośno mierzymy się ze sobą.",
		ptBR = "Nós brigamos com um grande barulho e fúria.",
		zhCN = "我们大吵了一架， 场上腥风血雨。 "
	},
	cutscene_cathedral5 = {
		de = "Mein Triumph ist unausweichlich. Die Ordnung wurde sodann wiederhergestellt.",
		en = "Мой триумф неизбежен. Наконец-то порядок восстановлен.",
		es = "Mi triunfo es inevitable. Por fin he restaurado el orden.",
		fr = "Mais mon triomphe est inéluctable. L’ordre est enfin rétabli.",
		ja = "我が勝利は必然だ。 とうとう秩序が回復した。 ",
		ko = "나의 승리는 당연한 것이다. 마침내 질서가 회복되었다.",
		pl = "Mój triumf był nieunikniony. Przywróciłem naturalny porządek.",
		ptBR = "O meu triunfo é inevitável. Ao menos, a ordem é restabelecida.",
		zhCN = "我必定会凯旋归来。 如今， 一切终于回归它应有的位置。 "
	},
	cutscene_cathedral6 = {
		de = "Ich reiße meinen Leib aus seinem fleischigen Gefängnis und vollende endlich meinen Aufstieg.",
		en = "Я вырываю своё тело из оков его мясной темницы, и моё вознесение наконец завершается.",
		es = "Libero mi cuerpo de los grilletes de su prisión de carne y completo, por fin, mi ascenso.",
		fr = "Je libère mon corps des chaînes de sa prison charnelle, achevant enfin mon ascension.",
		ja = "私は肉体の牢獄という枷から解き放たれ、 ようやく昇華を成し遂げたのだ。 ",
		ko = "난 육신의 감옥의 족쇄로부터 내 몸을 뜯어내고 마침내 나의 승천을 마무리한다.",
		pl = "Wyrywam moje ciało z okowów więzienia mięsa i mogę wreszcie dokonać wstąpienia.",
		ptBR = "Eu rasgo o meu corpo das algemas de sua prisão carnuda, finalmente completando a minha ascensão.",
		zhCN = "我撕下这具血肉的镣铐， 飞升仪式此刻终于完成了。 "
	},
	cutscene_cathedral7 = {
		de = "Nichts kann den Gezeiten der Knochen widerstehen.",
		en = "Ничто не устоит перед приливом костей.",
		es = "Nada puede resistirse a la marea de huesos.",
		fr = "Rien ne peut résister à cette marée d’ossements.",
		ja = "骨の奔流に抗えるものなどない。 ",
		ko = "해골 군단의 진군은 아무도 막을 수 없다.",
		pl = "Nie ma nic, czego nie zniszczyłaby fala kości.",
		ptBR = "Nada pode resistir a maré de ossos.",
		zhCN = "没人能阻挡白骨的洪流。 "
	},
	cutscene_cathedral8 = {
		de = "Meiner unaufhaltsamen Skelett-Legion.",
		en = "Перед моей неудержимой скелетной легией.",
		es = "Mi legión de esqueletos imparable.",
		fr = "Mon invincible légion squelettique...",
		ja = "我がガイコツ軍団、 「Skull Horde」は……",
		ko = "무적의 해골 군단.",
		pl = "Mój niepowstrzymany legion szkieletów.",
		ptBR = "A minha legião esqueletal imparável.",
		zhCN = "我麾下不可阻挡的骷髅大军。 "
	},
	cutscene_cathedral9 = {
		de = "MEINER SKELETTHORDE!!!",
		en = "МОЕЙ ОРДОЙ ЧЕРЕПОВ!!!",
		es = "¡Mi horda de calaveras!",
		fr = "MA HORDE DE CRÂNES !",
		ja = "決して止まらない！ ！",
		ko = "그게 바로 나의 해골 군단이다!!!",
		pl = "MOJA HORDA CZASZEK!!!",
		ptBR = "A MINHA HORDA DE CRÂNIOS!!!",
		zhCN = "我的骸骨军团！ ！！ "
	},
	main_menu_demo = {
		de = "DEMO",
		en = "ДЕМО",
		es = "DEMO",
		fr = "DÉMO",
		ja = "デモ",
		ko = "데모",
		pl = "DEMO",
		ptBR = "DEMO",
		zhCN = "试玩版"
	},
	main_menu_play = {
		de = "SPIELEN",
		en = "ИГРАТЬ",
		es = "JUGAR",
		fr = "JOUER",
		ja = "プレイ",
		ko = "플레이",
		pl = "ZAGRAJ",
		ptBR = "JOGAR",
		zhCN = "开始游戏"
	},
	main_menu_continue = {
		de = "FORTFAHREN",
		en = "ПРОДОЛЖИТЬ",
		es = "CONTINUAR",
		fr = "CONTINUER",
		ja = "続ける",
		ko = "계속",
		pl = "KONTYNUUJ",
		ptBR = "CONTINUAR",
		zhCN = "继续"
	},
	main_menu_back = {
		de = "ZURÜCK",
		en = "НАЗАД",
		es = "ATRÁS",
		fr = "PRÉCÉDENT",
		ja = "戻る",
		ko = "뒤로 가기",
		pl = "POWRÓT",
		ptBR = "VOLTAR",
		zhCN = "返回"
	},
	main_menu_new_run = {
		de = "NEUER LAUF",
		en = "НОВЫЙ ЗАБЕГ",
		es = "NUEVA PARTIDA",
		fr = "NOUVELLE PARTIE",
		ja = "新しいラン",
		ko = "새 게임",
		pl = "NOWE PODEJŚCIE",
		ptBR = "NOVA PARTIDA",
		zhCN = "新游戏"
	},
	main_menu_campaign = {
		de = "KAMPAGNE",
		en = "КАМПАНИЯ",
		es = "CAMPAÑA",
		fr = "CAMPAGNE",
		ja = "ストーリーモード",
		ko = "캠페인",
		pl = "KAMPANIA",
		ptBR = "CAMPANHA",
		zhCN = "剧情模式"
	},
	main_menu_reset_save = {
		de = "SPIELSTAND ZURÜCKSETZEN",
		en = "СБРОСИТЬ СОХРАНЕНИЕ",
		es = "BORRAR PARTIDA",
		fr = "RÉINITIALISER SAUVEGARDE",
		ja = "セーブを削除",
		ko = "진행도 초기화",
		pl = "ZRESETUJ ZAPIS",
		ptBR = "REINICIAR SALVAMENTO",
		zhCN = "存档重置"
	},
	main_menu_settings = {
		de = "EINSTELLUNGEN",
		en = "НАСТРОЙКИ",
		es = "OPCIONES",
		fr = "PARAMÈTRES",
		ja = "設定",
		ko = "설정",
		pl = "USTAWIENIA",
		ptBR = "CONFIGURAÇÕES",
		zhCN = "游戏设置"
	},
	main_menu_newsletter = {
		de = "NEWSLETTER",
		en = "НОВОСТНАЯ РАССЫЛКА",
		es = "BOLETÍN",
		fr = "BULLETIN D’INFORMATIONS",
		ja = "ニュースレター",
		ko = "뉴스레터",
		pl = "NEWSLETTER",
		ptBR = "NEWSLETTER",
		zhCN = "新闻动态"
	},
	main_menu_discord = {
		de = "DISCORD",
		en = "DISCORD",
		es = "DISCORD",
		fr = "DISCORD",
		ja = "Discord",
		ko = "디스코드",
		pl = "DISCORD",
		ptBR = "DISCORD",
		zhCN = "DISCORD"
	},
	main_menu_credits = {
		de = "MITWIRKENDE",
		en = "АВТОРЫ",
		es = "CRÉDITOS",
		fr = "CRÉDITS",
		ja = "クレジット",
		ko = "만든 사람들",
		pl = "TWÓRCY",
		ptBR = "CRÉDITOS",
		zhCN = "制作人员"
	},
	main_menu_quit = {
		de = "BEENDEN",
		en = "ВЫХОД",
		es = "SALIR",
		fr = "QUITTER",
		ja = "終了",
		ko = "종료",
		pl = "WYJDŹ",
		ptBR = "SAIR",
		zhCN = "退出游戏"
	},
	main_menu_bug_report = {
		de = "FEHLERBERICHT",
		en = "СООБЩИТЬ ОБ ОШИБКЕ",
		es = "INFORME DE ERRORES",
		fr = "SIGNALER UN BUG",
		ja = "バグレポート",
		ko = "버그 제보하기",
		pl = "ZGŁOŚ BŁĄD",
		ptBR = "RELATÓRIO DE ERROS",
		zhCN = "报告问题"
	},
	main_menu_demo_quickplay = {
		de = "DEMO-SCHNELLSPIEL",
		en = "ДЕМО: БЫСТРАЯ ИГРА",
		es = "PARTIDA RÁPIDA (DEMO)",
		fr = "PARTIE RAPIDE DÉMO",
		ja = "デモクイックプレイ",
		ko = "퀵플레이 (데모)",
		pl = "DEMO: SZYBKA ROZGRYWKA",
		ptBR = "DEMO: PARTIDA RÁPIDA",
		zhCN = "跳过剧情"
	},
	main_menu_wishlist = {
		de = "Wunschliste",
		en = "В список желаемого",
		es = "Lista de deseados",
		fr = "Liste de souhaits",
		ja = "ウィッシュリスト",
		ko = "찜하기",
		pl = "Dodaj do listy życzeń",
		ptBR = "Lista de desejos",
		zhCN = "添加至愿望单"
	},
	main_menu_supporter = {
		de = "Supporter",
		en = "Набор поддержки",
		es = "Patrocinador",
		fr = "Soutien",
		ja = "サポーター",
		ko = "후원자",
		pl = "Wspierający",
		ptBR = "Apoiador",
		zhCN = "支持者"
	},
	main_menu_pricing_survey = {
		de = "PREISUMFRAGE",
		en = "ОПРОС О ЦЕНЕ",
		es = "ENCUESTA DE PRECIO",
		fr = "ENQUÊTE SUR LES PRIX",
		ja = "価格調査",
		ko = "가격 설문",
		pl = "ANKIETA NA TEMAT CENY",
		ptBR = "PESQUISA SOBRE A PRECIFICAÇÃO",
		zhCN = "定价调查"
	},
	main_menu_ledger_of_triumphs = {
		de = "Verzeichnis der Triumphe",
		en = "КНИГА ТРИУМФОВ",
		es = "Libro de triunfos",
		fr = "Registre des Triomphes",
		ja = "勝利の記録簿",
		ko = "영광의 기록",
		pl = "Księga Triumfów",
		ptBR = "Registro Dos Triunfos",
		zhCN = "成就一览"
	},
	main_menu_tome_of_knowledge = {
		de = "Foliant des Wissens",
		en = "ТОМ ЗНАНИЙ",
		es = "Libro de conocimientos",
		fr = "Tome de la connaissance",
		ja = "知識の書",
		ko = "지식의 책",
		pl = "Tom wiedzy",
		ptBR = "Livro do Conhecimento",
		zhCN = "知识之书"
	},
	toggle_completed = {
		de = "Abgeschlossene an-/ausschalten",
		en = "Показать выполненные",
		es = "Mostrar/ocultar completados",
		fr = "Afficher/Masquer terminés",
		ja = "達成済みを表示/非表示",
		ko = "변경 완료",
		pl = "Przełączono",
		ptBR = "Alternância concluída",
		zhCN = "切换完成"
	},
	button_back = {
		de = "Zurück",
		en = "НАЗАД",
		es = "Atrás",
		fr = "Précédent",
		ja = "戻る",
		ko = "뒤로 가기",
		pl = "Powrót",
		ptBR = "Voltar",
		zhCN = "返回"
	},
	settings_general = {
		de = "Allgemein",
		en = "Общие",
		es = "General",
		fr = "Général",
		ja = "一般",
		ko = "일반",
		pl = "Ogólne",
		ptBR = "Geral",
		zhCN = "常规"
	},
	settings_display = {
		de = "Anzeige",
		en = "Экран",
		es = "Pantalla",
		fr = "Affichage",
		ja = "表示",
		ko = "디스플레이",
		pl = "Grafika",
		ptBR = "Exibição",
		zhCN = "显示"
	},
	settings_camera = {
		de = "Kamera",
		en = "Камера",
		es = "Cámara",
		fr = "Caméra",
		ja = "カメラ",
		ko = "카메라",
		pl = "Kamera",
		ptBR = "Câmera",
		zhCN = "摄像机"
	},
	settings_audio = {
		de = "Audio",
		en = "Звук",
		es = "Sonido",
		fr = "Audio",
		ja = "オーディオ",
		ko = "오디오",
		pl = "Dźwięk",
		ptBR = "Áudio",
		zhCN = "声音"
	},
	settings_gameplay = {
		de = "Gameplay",
		en = "Игра",
		es = "Mecánica",
		fr = "Jouabilité",
		ja = "ゲームプレイ",
		ko = "게임플레이",
		pl = "Rozgrywka",
		ptBR = "Jogabilidade",
		zhCN = "游戏"
	},
	settings_heading_difficulty = {
		de = "Schwierigkeit",
		en = "Сложность",
		es = "Dificultad",
		fr = "Difficulté",
		ja = "難易度",
		ko = "난이도",
		pl = "Poziom trudności",
		ptBR = "Dificuldade",
		zhCN = "难度设置"
	},
	settings_input = {
		de = "Eingabe",
		en = "Управление",
		es = "Controles",
		fr = "Commandes",
		ja = "入力",
		ko = "입력장치",
		pl = "Sterowanie",
		ptBR = "Entrada",
		zhCN = "输入"
	},
	settings_accessibility = {
		de = "Barrierefreiheit",
		en = "Доступность",
		es = "Accesibilidad",
		fr = "Accessibilité",
		ja = "アクセシビリティ",
		ko = "접근성",
		pl = "Dostępność",
		ptBR = "Acessibilidade",
		zhCN = "辅助功能"
	},
	settings_fullscreen = {
		de = "Vollbild",
		en = "Полноэкранный режим",
		es = "Pantalla completa",
		fr = "Plein écran",
		ja = "フルスクリーン",
		ko = "전체화면",
		pl = "Pełny ekran",
		ptBR = "Tela cheia",
		zhCN = "全 屏"
	},
	settings_screen_shake = {
		de = "Bildschirmwackeln",
		en = "Тряска экрана",
		es = "Vibración de la pantalla",
		fr = "Tremblements d’écran",
		ja = "画面揺れ",
		ko = "화면 흔들림",
		pl = "Drżenie ekranu",
		ptBR = "Tremor de tela",
		zhCN = "屏幕晃动"
	},
	settings_dynamic_camera_zoom = {
		de = "Dynamischer Kamerazoom",
		en = "Динамический зум камеры",
		es = "Zoom dinámico",
		fr = "Zoom dynamique de la caméra",
		ja = "ダイナミックカメラズーム",
		ko = "다이나믹 카메라 줌",
		pl = "Dynamiczne zbliżanie kamery",
		ptBR = "Ampliação dinâmica da câmera",
		zhCN = "视角动态缩放"
	},
	settings_dynamic_camera_zoom_explainer = {
		de = "Wie viel die Kamera herein- und herauszoomt, je nach Geschwindigkeit des Spielers",
		en = "Насколько камера приближает и отдаляет вид в зависимости от скорости игрока",
		es = "Cuánto se acerca o se aleja la cámara en función de la velocidad del jugador.",
		fr = "Ampleur du zoom avant et arrière de la caméra en fonction de la vitesse du joueur",
		ja = "プレイヤーのスピードに応じて、 カメラが拡大・縮小する程度",
		ko = "플레이어의 속도에 따라 카메라의 줌 아웃 정도를 결정합니다",
		pl = "To, jak bardzo kamera przybliża się i oddala w zależności od prędkości gracza",
		ptBR = "O quanto a ampliação e redução da câmera tem o seu efeito, sendo baseado na velocidade do jogador",
		zhCN = "视角根据玩家速度缩放的程度"
	},
	settings_zoom_level = {
		de = "Zoomstufe",
		en = "Уровень зума",
		es = "Nivel de zoom",
		fr = "Niveau de zoom",
		ja = "ズームレベル",
		ko = "줌 레벨",
		pl = "Stopień zbliżenia",
		ptBR = "Nível de ampliação",
		zhCN = "缩放级别"
	},
	settings_zoom_level_explainer = {
		de = "Kamerazoom insgesamt",
		en = "Общий уровень приближения камеры",
		es = "El zoom de cámara general.",
		fr = "Zoom général de la caméra",
		ja = "全体的なカメラの拡大・縮小",
		ko = "전체 카메라 줌 레벨",
		pl = "Ogólne zbliżenie kamery",
		ptBR = "Ampliação geral da câmera",
		zhCN = "视角整体缩放"
	},
	settings_camera_pan_style = {
		de = "Kamera Schwenk-Stil",
		en = "Смещение камеры",
		es = "Estilo de movimiento de cámara",
		fr = "Style de déplacement de la caméra",
		ja = "カメラの動かし方",
		ko = "카메라 회전 스타일",
		pl = "Styl przesuwania kamery",
		ptBR = "Estilo de câmera pan",
		zhCN = "视角移动方式"
	},
	settings_camera_pan_style_explainer = {
		de = "Wenn dies auf \"Bewegung\" gesetzt wird, folgt die Kamera den Bewegungen des Spielercharakters. Bei der Einstellung \"Maus\" schwenkt die Kamera in die Richtung der Mausbewegung.",
		en = "В режиме \"Движение\" камера смещается вслед за персонажем. В режиме \"Мышь\" камера смещается в сторону курсора.",
		es = "En «movimiento», la cámara se mueve con el jugador; en «ratón», la cámara se mueve hacia la dirección del ratón.",
		fr = "Lorsque ce paramètre est réglé sur \"Déplacements\", la caméra suit les déplacements du joueur. Lorsqu’il est réglé sur \"Souris\", la caméra suit la direction de la souris.",
		ja = "「移動」に設定すると、 プレイヤーの移動に合わせてカメラが動きます。 「マウス」に設定すると、 マウスの方向に合わせてカメラが動きます。 ",
		ko = "\"이동\"으로 설정시, 플레이어의 움직임에 따라 카메라가 회전합니다. \"마우스\"로 설정시, 마우스의 방향에 따라 카메라가 회전합니다.",
		pl = "Gdy wybierzesz ustawienie Ruch, kamera przesuwa się wraz z ruchem postaci. Ustawienie Mysz oznacza, że kamera rusza się z ruchem myszą.",
		ptBR = "Quando for definida para \"movimentação\", a câmera segue a movimentação do jogador. Quando for definida para \"mouse\", a câmera segue a direção do mouse.",
		zhCN = "设置为“移动”时， 镜头会随着玩家移动而平移。 设置为“鼠标”时， 镜头会随着鼠标方向而平移。 "
	},
	settings_camera_pan_style_movement = {
		de = "Bewegung",
		en = "Движение",
		es = "Movimiento",
		fr = "Déplacements",
		ja = "移動",
		ko = "이동",
		pl = "Ruch",
		ptBR = "Movimentação",
		zhCN = "移动"
	},
	settings_camera_pan_style_mouse = {
		de = "Maus",
		en = "Мышь",
		es = "Ratón",
		fr = "Souris",
		ja = "マウス",
		ko = "마우스",
		pl = "Mysz",
		ptBR = "Mouse",
		zhCN = "鼠标"
	},
	settings_camera_pan_style_none = {
		de = "Nichts",
		en = "Нет",
		es = "Nada",
		fr = "Aucun",
		ja = "なし",
		ko = "없음",
		pl = "Brak",
		ptBR = "Nenhum",
		zhCN = "无"
	},
	settings_sfx = {
		de = "Soundeffekte",
		en = "Эффекты",
		es = "Efectos de sonido",
		fr = "Effets audio",
		ja = "SFX",
		ko = "효과음",
		pl = "Efekty dźwiękowe",
		ptBR = "Efeitos",
		zhCN = "音 效"
	},
	settings_music = {
		de = "Musik",
		en = "Музыка",
		es = "Música",
		fr = "Musique",
		ja = "BGM",
		ko = "음악",
		pl = "Muzyka",
		ptBR = "Música",
		zhCN = "音 乐"
	},
	settings_input_rebinding = {
		de = "Tasten neu zuweisen",
		en = "Переназначение клавиш",
		es = "Reasignar controles",
		fr = "Réattribution touches",
		ja = "入力リバインド",
		ko = "조작키 설정",
		pl = "Sterowanie",
		ptBR = "Atribuição de teclas",
		zhCN = "键位重设"
	},
	settings_rebind_here = {
		de = "Hier zuweisen",
		en = "Назначить здесь",
		es = "Modificar",
		fr = "Réattribuer",
		ja = "リバインド",
		ko = "설정하기",
		pl = "Zmień przypisanie",
		ptBR = "Atribua aqui",
		zhCN = "点击这里"
	},
	settings_language = {
		de = "Sprache",
		en = "ЯЗЫК",
		es = "Idioma",
		fr = "Langue",
		ja = "言語",
		ko = "언어",
		pl = "Język",
		ptBR = "Idioma",
		zhCN = "语 言"
	},
	settings_default_settings = {
		de = "Standardeinstellungen",
		en = "Настройки по умолчанию",
		es = "Ajustes por defecto",
		fr = "Paramètres par défaut",
		ja = "デフォルト設定",
		ko = "기본 설정 값",
		pl = "Ustawienia domyślne",
		ptBR = "Configurações padrões",
		zhCN = "默认设置"
	},
	settings_reset_settings = {
		de = "Einstellungen zurücksetzen",
		en = "Сбросить настройки",
		es = "Restablecer ajustes",
		fr = "Réinitialiser les paramètres",
		ja = "設定をリセット",
		ko = "설정 초기화",
		pl = "Zresetuj ustawienia",
		ptBR = "Redefinir configurações",
		zhCN = "重置设置"
	},
	settings_tutorial = {
		de = "Tutorial",
		en = "Обучение",
		es = "Tutorial",
		fr = "Tutoriel",
		ja = "チュートリアル",
		ko = "튜토리얼",
		pl = "Samouczek",
		ptBR = "Tutorial",
		zhCN = "教程"
	},
	settings_reset_tutorial = {
		de = "Tutorial zurücksetzen",
		en = "Сбросить обучение",
		es = "Restablecer tutorial",
		fr = "Réinitialiser le tutoriel",
		ja = "チュートリアルをリセット",
		ko = "튜토리얼 초기화",
		pl = "Zresetuj samouczek",
		ptBR = "Redefinir tutoriais",
		zhCN = "重置教程"
	},
	settings_disable_tutorial = {
		de = "Einführung deaktivieren",
		en = "Отключить обучение",
		es = "Deshabilitar tutorial",
		fr = "Désactiver le tutoriel",
		ja = "チュートリアルなし",
		ko = "튜토리얼 비활성화",
		pl = "Wyłącz samouczek",
		ptBR = "Desativar tutoriais",
		zhCN = "关闭教程"
	},
	settings_show_oath_progress = {
		de = "Eid-Fortschritt anzeigen",
		en = "Показывать прогресс клятвы в HUD",
		es = "Mostrar progreso de juramento en interfaz",
		fr = "Afficher la progression des Serments dans l’ATH",
		ja = "HUDに誓いの進行状況を表示",
		ko = "HUD에 서약 진행 상황을 표시",
		pl = "Pokaż postęp Przysięgi na interfejsie",
		ptBR = "Mostrar progresso do Juramento na interface",
		zhCN = "在HUD中显示誓约进度"
	},
	settings_post_boss_cleanup = {
		de = "Besiegt nach dem Boss die restlichen Gegner",
		en = "Побеждать оставшихся врагов после босса",
		es = "Derrota a los enemigos restantes después del jefe.",
		fr = "Éliminez les ennemis restants après le boss.",
		ja = "ボス撃破後、 残っている敵を倒せ",
		ko = "보스 처치 후 잔당 소탕",
		pl = "Pokonaj pozostałych wrogów po pokonaniu bossa",
		ptBR = "Derrote os inimigos restantes após o chefe",
		zhCN = "击败Boss后， 剿灭残余敌军"
	},
	settings_post_boss_cleanup_explainer = {
		de = "Wenn aktiviert, müsst Ihr nach dem Besiegen des Bosses die verbleibenden Gegner auf der Karte töten. Wenn deaktiviert, endet der Durchlauf sofort.",
		en = "Если включено, после победы над боссом нужно добить врагов, оставшихся на карте. Если выключено, забег заканчивается сразу.",
		es = "Si está activado, debes matar a los enemigos que queden en el mapa tras derrotar al jefe. Si está desactivado, la partida termina inmediatamente.",
		fr = "Si activé, vous devez tuer les ennemis restants sur la carte après avoir vaincu le boss. Si désactivé, la partie se termine immédiatement.",
		ja = "オンの場合、 ボス撃破後にマップ上に残っている敵を倒す必要があります。 オフの場合、 ランは即座に終了します。 ",
		ko = "옵션 적용 시, 보스를 물리친 후 맵에 남은 적들을 모두 처치해야 합니다. 미적용 시에는, 보스를 물리치는 즉시 해당 스테이지가 종료됩니다.",
		pl = "Jeśli włączone, po pokonaniu bossa musisz zabić pozostałych na mapie wrogów. Jeśli wyłączone, rozgrywka kończy się natychmiast.",
		ptBR = "Se ativado, você deve matar os inimigos restantes no mapa após derrotar o chefe. Se desativado, a partida termina imediatamente.",
		zhCN = "若开启， 你必须在击败首领后消灭地图上剩余的敌人。 若关闭， 游戏流程会立即结束。 "
	},
	settings_show_damage_numbers = {
		de = "Schadenszahlen anzeigen",
		en = "Показывать числа урона",
		es = "Mostrar daño",
		fr = "Afficher les quantités de dégâts",
		ja = "ダメージ数表示",
		ko = "대미지를 숫자로 표시합니다",
		pl = "Pokaż wartości obrażeń",
		ptBR = "Exibir números de dano",
		zhCN = "显示伤害数值"
	},
	settings_show_friendly_healthbars = {
		de = "Lebensbalken Verbündeter anzeigen ab:",
		en = "Порог показа полосок здоровья союзников",
		es = "Mostrar barra de salud aliada en",
		fr = "Afficher les barres de vie des alliés à",
		ja = "味方のHPゲージ表示率",
		ko = "아군의 체력바를 표시합니다",
		pl = "Pokazywanie pasków zdrowia sojuszników",
		ptBR = "Exibir barras de saúde de aliados em",
		zhCN = "友方血条显示程度"
	},
	settings_show_friendly_healthbars_explainer = {
		de = "Steuert, ab wie viel % der Gesundheit der Lebensbalken einer eigenen Einheit angezeigt wird (100% bedeutet, dass er immer sichtbar ist, 0% bedeutet, dass er nie sichtbar ist).",
		en = "Определяет, при каком % здоровья будет показываться полоска здоровья союзного юнита (100% - всегда, 0% - никогда)",
		es = "Controla el porcentaje de salud de los aliados en el que empezará a mostrarse la barra de salud de las unidades (100 %: siempre visible; 0 %: nunca visible).",
		fr = "Ceci détermine à quel % de vie la barre de vie d’une unité alliée est affichée (100 % signifie qu’elle est toujours visible, 0 % qu’elle ne l’est jamais)",
		ja = "味方ユニットのHPゲージを表示する基準となるHPの割合（100%なら常に表示、 0%ならまったく表示されない）",
		ko = "아군 유닛의 체력 표시 기준을 설정합니다. (100%면 항상 표시, 0%는 항상 미표시)",
		pl = "To ustawienie określa, przy jakim % zdrowia pokazany zostanie pasek zdrowia jednostki sojuszniczej (100% oznacza, że jest widoczny zawsze, 0% - nigdy)",
		ptBR = "Isso controla em qual % de saúde uma barra de saúde da unidade aliada será exibida (100% significam sempre visível, 0% significa invisível)",
		zhCN = "生命值百分比下降到多少， 开始显示友方单位血条（100%则总是显示， 0%则永不显示）。 "
	},
	settings_show_enemy_healthbars = {
		de = "Lebensbalken von Gegnern anzeigen ab:",
		en = "Порог показа полосок здоровья врагов",
		es = "Mostrar barra de salud enemiga en",
		fr = "Afficher les barres de vie des ennemis à",
		ja = "敵のHPゲージ表示率",
		ko = "적의 체력바를 표시합니다",
		pl = "Pokazywanie pasków zdrowia wrogów",
		ptBR = "Exibir barras de saúde dos inimigos em",
		zhCN = "敌方血条显示程度"
	},
	settings_show_enemy_healthbars_explainer = {
		de = "Steuert, ab wie viel % der Lebensbalken einer gegnerischen Einheit angezeigt wird (100% bedeutet, dass er immer sichtbar ist, 0% bedeutet, dass er nie sichtbar ist).",
		en = "Определяет, при каком % здоровья будет показываться полоска здоровья вражеского юнита (100% - всегда, 0% - никогда)",
		es = "Controla el porcentaje de salud de los enemigos en el que empezará a mostrarse la barra de salud de las unidades (100 %: siempre visible; 0 %: nunca visible).",
		fr = "Ceci détermine à quel % de vie la barre de vie d’une unité ennemie est affichée (100 % signifie qu’elle est toujours visible, 0 % qu’elle ne l’est jamais)",
		ja = "敵ユニットのHPゲージを表示する基準となるHPの割合（100%なら常に表示、 0%ならまったく表示されない）",
		ko = "적 유닛의 체력 표시 기준을 설정합니다. (100%면 항상 표시, 0%는 항상 미표시)",
		pl = "To ustawienie określa, przy jakim % zdrowia pokazany zostanie pasek zdrowia wrogiej jednostki (100% oznacza, że jest widoczny zawsze, 0% - nigdy)",
		ptBR = "Isso controla em qual % de saúde uma barra de saúde da unidade inimiga será exibida (100% significam sempre visível, 0% significa invisível)",
		zhCN = "生命值百分比下降到多少， 开始显示敌方单位血条（100%则总是显示， 0%则永不显示）。 "
	},
	settings_fps_cap = {
		de = "FPS-Begrenzung",
		en = "Ограничение FPS",
		es = "Límite de fps",
		fr = "Limite d’IPS",
		ja = "FPS上限",
		ko = "FPS 제한",
		pl = "Limit klatek",
		ptBR = "Limite de QPS",
		zhCN = "帧数上限"
	},
	settings_fps_cap_variable = {
		de = "Variabel",
		en = "Переменный",
		es = "Variable",
		fr = "Variable",
		ja = "可変",
		ko = "가변",
		pl = "Zmienny",
		ptBR = "Variável",
		zhCN = "变量"
	},
	settings_vsync = {
		de = "VSync",
		en = "VSync",
		es = "Sinc. vertical",
		fr = "Synchro. verticale",
		ja = "垂直同期",
		ko = "Vsync",
		pl = "Synchronizacja pionowa",
		ptBR = "Sinc. vertical",
		zhCN = "垂直同步"
	},
	settings_gamma = {
		de = "Gamma",
		en = "Гамма",
		es = "Gamma",
		fr = "Gamma",
		ja = "ガンマ",
		ko = "감마",
		pl = "Gamma",
		ptBR = "Gamma",
		zhCN = "伽马值"
	},
	settings_crt = {
		de = "CRT-Filter",
		en = "CRT-фильтр",
		es = "Filtro CRT",
		fr = "Filtre CRT",
		ja = "CRTフィルター",
		ko = "CRT 필터",
		pl = "Filtr CRT",
		ptBR = "Filtro CRT",
		zhCN = "CRT滤镜"
	},
	settings_scanlines = {
		de = "Scanlinien",
		en = "Сканлайны",
		es = "Líneas de escaneo",
		fr = "Lignes de balayage",
		ja = "スキャンライン",
		ko = "스캔라인",
		pl = "Linie ekranu",
		ptBR = "Linhas",
		zhCN = "扫描线"
	},
	settings_distortion = {
		de = "Perspektivkrümmung",
		en = "Искажение перспективы",
		es = "Distorsión de perspectiva",
		fr = "Distorsion de perspective",
		ja = "透視歪み",
		ko = "원근감 왜곡",
		pl = "Zniekształcenie perspektywy",
		ptBR = "Distorção de perspectiva",
		zhCN = "透视变形"
	},
	settings_chromatic = {
		de = "Chromatische Aberration",
		en = "Хроматическая аберрация",
		es = "Aberración cromática",
		fr = "Aberration chromatique",
		ja = "色収差",
		ko = "색수차",
		pl = "Aberracja chromatyczna",
		ptBR = "Aberração Cromática",
		zhCN = "色 散"
	},
	settings_highlight_player = {
		de = "Spielfigur hervorheben",
		en = "Подсветка игрока",
		es = "Resaltar jugador",
		fr = "Mettre en évidence le joueur",
		ja = "プレイヤーを強調",
		ko = "플레이어 하이라이트",
		pl = "Wyróżnij gracza",
		ptBR = "Destacar jogador",
		zhCN = "玩家高亮"
	},
	settings_highlight_player_explainer = {
		de = "Fügt einen animierten Ring um den Spielercharakter hinzu, um ihn hervorzuheben.",
		en = "Добавляет анимированное кольцо вокруг персонажа игрока, чтобы его было легче заметить.",
		es = "Añade un anillo animado alrededor del personaje del jugador para que se vea mejor.",
		fr = "Ajoute un anneau animé autour du personnage du joueur de manière à le faire ressortir.",
		ja = "プレイヤーキャラクターの周囲に動く輪を追加し、 目立たせます。 ",
		ko = "플레이어 캐릭터 주위에 애니메이션 링을 추가하여 플레이어 캐릭터를 강조합니다.",
		pl = "Otacza postać gracza animowanym pierścieniem, by była lepiej widoczna.",
		ptBR = "Um anel animado é adicionado ao redor do jogador para que ele fique destacado.",
		zhCN = "在玩家角色周围添加光环动效， 使角色更加突出。 "
	},
	settings_dev_promo = {
		de = "Entwickler-Promo erlauben",
		en = "Показывать промо разработчика",
		es = "Permitir promoción del desarrollador",
		fr = "Autoriser la promo du développeur",
		ja = "開発元の宣伝を許可",
		ko = "개발자 홍보 표시",
		pl = "Pozwól na reklamę twórcy gry",
		ptBR = "Permitir anúncio do desenvolvedor",
		zhCN = "显示开发者的宣传"
	},
	settings_dev_promo_explainer = {
		de = "Wenn diese Option aktiviert ist, siehst du eine kleine Promo-Schaltfläche im Hauptmenü und gelegentlich eine Promo, wenn das Spiel gestartet wird.",
		en = "Если включено, в главном меню появится маленькая кнопка промо, а при запуске игры изредка будет показываться промо.",
		es = "Si lo marcas, verás un botón de promoción en el menú principal y, ocasionalmente, una promoción cuando arranques el juego.",
		fr = "Si cette case est cochée, vous verrez un petit bouton Promo dans le menu principal et (très occasionnellement) une publicité lorsque vous lancerez le jeu.",
		ja = "チェックを入れると、 メインメニューに小さな宣伝ボタンが表示され、 ゲーム起動時に宣伝が表示されることがあります。 ",
		ko = "해당 옵션을 체크하면 메인 메뉴 화면에 작은 홍보 버튼이 나타나며, 게임이 출시되었을 때 종종 알림을 보내옵니다.",
		pl = "Jeśli się zgodzisz, w menu głównym wyświetlany będzie niewielki przycisk reklamowy, a czasem (bardzo rzadko) również reklama, gdy ukaże się nowa gra.",
		ptBR = "Caso esteja marcado, você verá um pequeno botão de propaganda no menu principal e, muito ocasionalmente, uma propaganda quando o jogo for aberto.",
		zhCN = "勾选后， 主菜单上会出现一个小小的宣传键。 游戏启动时偶尔会出现宣传广告。 "
	},
	settings_toggle_supporter = {
		de = "Supporter-Effekte ein-/ausschalten",
		en = "Показывать эффекты набора поддержки",
		es = "Habilitar efectos de patrocinador",
		fr = "Activer/Désactiver les effets Soutien",
		ja = "サポーター効果を切り替え",
		ko = "후원자 이펙트 토글",
		pl = "Efekty wspierającego",
		ptBR = "Alternar efeitos do Apoiador",
		zhCN = "切换支持者效果"
	},
	settings_toggle_supporter_explainer = {
		de = "Wenn dies nicht angewählt ist, werden die Effekte des Supporter-Pakets versteckt. Erfordert Neustart des Spiels.",
		en = "Если выключить, эффекты набора поддержки будут скрыты. Требуется перезапуск игры.",
		es = "Si no lo marcas, oculta los efectos del lote de patrocinador. Hay que reiniciar el juego.",
		fr = "Si cette case n’est pas cochée, les effets du pack Soutien sont désactivés. Un redémarrage du jeu est nécessaire.",
		ja = "チェックを外すと、 サポーターパックの効果が非表示になります。 ゲームの再起動が必要です。 ",
		ko = "체크 해제 시, 후원자 팩의 이펙트가 숨김 처리됩니다. 게임을 재시작해야 합니다.",
		pl = "Jeśli to wyłączysz, nie będzie widać efektów pakietu wspierającego. Wymaga to ponownego uruchomienia gry.",
		ptBR = "Caso esteja desmarcado, ocultará os efeitos do Pacote do Apoiador. É necessário que o jogo seja reiniciado.",
		zhCN = "如果取消勾选， 则会隐藏支持者包的效果。 需要重启游戏才能生效。 "
	},
	settings_pause_on_focus_loss = {
		de = "Spiel pausieren, wenn das Fenster nicht im Vordergrund ist",
		en = "Ставить игру на паузу при потере фокуса",
		es = "Pausar juego si la ventana no está en primer plano",
		fr = "Mettre le jeu en pause lorsque la fenêtre n’est pas active",
		ja = "ウィンドウがフォーカスされていないとき一時停止",
		ko = "현재 창이 활성창이 아닌 경우 게임 일시 정지",
		pl = "Pauzuj grę przy zmianie okna",
		ptBR = "Pausar o jogo quando a janela estiver fora de foco",
		zhCN = "切换窗口时暂停游戏"
	},
	settings_skip_tier_upgrade_animation = {
		de = "Animationen bei Rang-Upgrade überspringen",
		en = "Пропускать анимацию повышения ранга",
		es = "Omitir animación de mejora",
		fr = "Passer l’animation de rang supérieur",
		ja = "アップグレード演出をスキップ",
		ko = "티어 업그레이드 애니메이션 생략",
		pl = "Pomiń animację ulepszenia",
		ptBR = "Pular animação de aprimoramento de nível",
		zhCN = "跳过升级动画"
	},
	settings_skip_tier_upgrade_animation_explainer = {
		de = "Wenn diese Option aktiviert ist, wird die Animation versteckt, die den Rangaufstieg einer Einheit markiert.",
		en = "Если включено, будет скрыта анимация повышения ранга юнита.",
		es = "Si lo marcas, se omitirá la animación cuando una unidad aumenta de rango.",
		fr = "Si cette case est cochée, l’animation jouée lorsqu’une unité passe au rang supérieur est masquée.",
		ja = "チェックを入れると、 ユニットのティアが上がった時に再生されるアニメーションがスキップされます。 ",
		ko = "해당 옵션을 체크하면 유닛의 등급이 상승할 때 등장하는 애니메이션을 생략합니다.",
		pl = "Jeśli ta opcja jest aktywna, pomija to animację, która jest wyświetlana, gdy ranga jednostki wzrasta.",
		ptBR = "Caso esteja marcado, isso ocultará a animação que é reproduzida quando uma unidade subir de ranque.",
		zhCN = "勾选后， 单位等级提升不再播放动画。 "
	},
	settings_toggle_to_see_more_info = {
		de = "\"Mehr Infos\" benutzt Umschalten statt Halten",
		en = "«Подробнее» по нажатию, а не по удержанию",
		es = "Presionar en vez de mantener para ver más información",
		fr = "Pression courte et non maintenue pour \"Plus d’infos\"",
		ja = "「詳細情報」を単押しで開く",
		ko = "\"상세 정보\" 를 길게 누르는 대신 토글 방식으로 사용",
		pl = "\"Więcej informacji\" - naciśnięcie, nie przytrzymanie",
		ptBR = "\"Mais informação\" utiliza a alternância em vez de segurar",
		zhCN = "“详情信息”界面一键开启/关闭"
	},
	settings_toggle_to_see_more_info_explainer = {
		de = "Wenn diese Option aktiviert ist, wird die \"Mehr Infos\"-Ansicht durch Antippen der Taste aktiviert. Wenn nicht, musst du die \"Mehr Infos\"-Taste halten, um die Statistiken zu sehen.",
		en = "Если включено, окно «Подробнее» открывается по нажатию кнопки. Если выключено, кнопку «Подробнее» нужно удерживать, чтобы видеть характеристики.",
		es = "Si lo marcas, la pantalla de más información aparecerá presionando el botón. Si no lo marcas, tendrás que mantener pulsado para verla.",
		fr = "Si cette case est cochée, la vue \"Plus d’infos\" s’affiche en appuyant sur la touche. Si elle ne l’est pas, vous devez maintenir la touche \"Plus d’infos\" pour afficher les statistiques. ",
		ja = "チェックを入れると、 ボタンを単押しで「詳細情報」が開きます。 入れなければ、 「詳細情報」ボタンを長押しする必要があります。 ",
		ko = "해당 옵션을 체크하면 버튼을 눌러서 \"상세 정보\"를 켜고 끕니다. 체크하지 않으면 \"상세 정보\"버튼을 길게 눌러서 스탯을 확인합니다.",
		pl = "Jeśli wybierzesz tę opcję, przechodzisz do widoku \"Więcej informacji\" naciśnięciem przycisku. Jeśli nie, by zobaczyć atrybuty, musisz przytrzymać przycisk \"Więcej informacji\".",
		ptBR = "Caso esteja marcado, você alterna a exibição de \"Mais informação\" ao pressionar o botão. Se não estiver marcado, você deve segurar o botão de \"Mais informação\" para ver os atributos. ",
		zhCN = "勾选后， 可一键开启、 关闭“详情信息”界面。 如果未勾选， 则必须按住“详情信息”键查看属性。 "
	},
	settings_show_achievements_during_run = {
		de = "Freigeschaltete Errungenschaften während eines Laufs anzeigen",
		en = "Показывать достижения во время забега",
		es = "Mostrar desbloqueos de logros durante la partida",
		fr = "Afficher les succès débloqués pendant la partie",
		ja = "ラン中に実績の解除を表示",
		ko = "게임 진행중 업적 달성 여부 표시",
		pl = "Pokazuj odblokowane osiągnięcia podczas rozgrywki",
		ptBR = "Mostrar os desbloqueios de conquistas durante a partida",
		zhCN = "在游戏內显示成就解锁提示"
	},
	settings_input_style = {
		de = "Eingabetyp",
		en = "Тип ввода",
		es = "Tipo de control",
		fr = "Type de commandes",
		ja = "入力方式",
		ko = "입력 방식",
		pl = "Typ sterowania",
		ptBR = "Tipo de entrada",
		zhCN = "输入类型"
	},
	settings_input_autodetect = {
		de = "Automatisch erkennen",
		en = "Автоопределение",
		es = "Detectar autom.",
		fr = "Détection automatique",
		ja = "自動検出",
		ko = "자동 감지",
		pl = "Automatyczne wykrywanie",
		ptBR = "Detecção automática",
		zhCN = "自动检测"
	},
	settings_input_force_gamepad = {
		de = "Gamepad erzwingen",
		en = "Принудительно геймпад",
		es = "Forzar mando",
		fr = "Forcer la manette",
		ja = "ゲームパッドを強制使用",
		ko = "게임패드만 사용",
		pl = "Tylko pad",
		ptBR = "Forçar controle",
		zhCN = "强制使用手柄"
	},
	settings_input_force_keyboard = {
		de = "Tastatur erzwingen",
		en = "Принудительно клавиатура",
		es = "Forzar teclado",
		fr = "Forcer le clavier",
		ja = "キーボードを強制使用",
		ko = "키보드만 사용",
		pl = "Tylko klawiatura",
		ptBR = "Forçar teclado",
		zhCN = "强制使用键盘"
	},
	settings_input_style_explainer = {
		de = "Wähle den gewünschten Steuerungsmodus. Bei „Automatisch erkennen“ wird automatisch je nach letztem erkannten Eingabegerät umgeschaltet.",
		en = "Выберите предпочитаемый тип ввода. В режиме автоопределения игра будет автоматически переключаться на последнее обнаруженное устройство.",
		es = "Determina el tipo de controles que prefieres usar. Si habilitas la detección automática, el juego cambiará solo según el último dispositivo detectado.",
		fr = "Définissez le type de commandes que vous souhaitez utiliser. En mode Détection automatique, le jeu sélectionnera automatiquement le dernier périphérique utilisé.",
		ja = "使用する入力方式を設定します。 「自動検出」を選ぶと、 最後に検出された入力に応じて自動で切り替わります。 ",
		ko = "사용하고자 하는 입력 장치를 선택하세요. 자동 감지를 선택하면, 마지막으로 사용된 입력 방식에 따라 자동으로 전환됩니다。 ",
		pl = "Ustaw preferowany typ sterowania. Jeśli wybierzesz automatyczne wykrywanie, sterowanie będzie przełączane automatycznie na podstawie ostatniego użytego urządzenia.",
		ptBR = "Veja o estilo de entrada que você deseja usar. Se estiver em detecção automática, o jogo irá alterar automaticamente baseado na última entrada detectada.",
		zhCN = "选择你偏好的输入方式。 如果选择自动检测， 游戏会根据最近一次的输入设备自动切换。 "
	},
	settings_threat_mode = {
		de = "Bedrohungsmodus",
		en = "Режим угрозы",
		es = "Modo de amenaza",
		fr = "Mode de menace",
		ja = "脅威モード",
		ko = "위협 모드",
		pl = "Tryb gry",
		ptBR = "Modo de ameaça",
		zhCN = "威胁值模式"
	},
	settings_threat_mode_peril = {
		de = "Risikomodus",
		en = "Режим опасности",
		es = "Modo de peligro",
		fr = "Mode Péril",
		ja = "危機モード",
		ko = "위기 모드",
		pl = "Tryb nadchodzącej zguby",
		ptBR = "Modo de perigo",
		zhCN = "危难模式"
	},
	settings_threat_mode_explorer = {
		de = "Erkundungsmodus",
		en = "Режим исследования",
		es = "Modo de exploración",
		fr = "Mode Exploration",
		ja = "探索モード",
		ko = "탐험가 모드",
		pl = "Tryb odkrywcy",
		ptBR = "Modo de exploração",
		zhCN = "探索模式"
	},
	settings_threat_mode_explainer = {
		de = "Risiko (Standard): Die Dungeon-Bedrohung steigt mit jeder Umdrehung der Sanduhr an.\nErkundung: Die Ebenen haben festgelegte Dungeon-Bedrohungsstufen.\nAchtung: Diese Einstellung kann während eines Laufs nicht geändert werden.",
		en = "Опасность (по умолчанию): угроза подземелья растет с каждым поворотом песочных часов.\nИсследование: этажи имеют заранее заданные уровни угрозы.\nЭту настройку нельзя менять во время забега.",
		es = "Peligro (por defecto): La amenaza de la mazmorra aumenta con cada giro del reloj de arena.\nExploración: Las plantas tienen niveles de amenaza preestablecidos.\nNota: Este ajuste no se puede modificar durante una partida.",
		fr = "Péril (par défaut) : la menace augmente à chaque retournement du sablier.\nExploration : chaque étage présente un niveau de menace prédéfini.\nRemarque : ce paramètre ne peut pas être modifié pendant une partie.",
		ja = "危機（デフォルト）： 砂時計が一度回転するごとに、 ダンジョンの脅威が上昇する。 \n探索： 階層ごとに、 ダンジョンの脅威レベルがあらかじめ決められている。 \nこの設定はプレイ中に変更できません。 ",
		ko = "위기(기본값): 모래시계가 돌아갈 때마다 던전의 위협도가 증가합니다.\n탐험가: 각 층마다 고정된 위협 수준이 있습니다.\n이 설정은 게임 도중 변경할 수 없습니다.",
		pl = "Nadchodząca zguba (tryb domyślny): zagrożenie rośnie z każdym obrotem klepsydry.\nTryb odkrywcy: każdy poziom ma ustaloną wartość zagrożenia.\nUwaga: tego ustawienia nie można zmienić w trakcie rozgrywki.",
		ptBR = "Perigo (padrão): a ameaça da masmorra aumentará com cada giro da ampulheta.\nExploração: os andares têm níveis de ameaça pré-definidos.\nObserve que esta configuração não poderá ser alterada durante a partida.",
		zhCN = "危难模式（默认）： 沙漏倒转时， 地城威胁值上涨。 \n探索模式： 每个楼层内都有预设的地城威胁等级。 \n请注意， 该设置在游戏过程中无法更改。 "
	},
	settings_threat_timer = {
		de = "Bedrohungs-Timer",
		en = "Таймер угрозы",
		es = "Temporizador de amenaza",
		fr = "Chrono de menace",
		ja = "脅威タイマー",
		ko = "위협 타이머",
		pl = "Odliczanie do zagrożenia",
		ptBR = "Cronômetro da ameaça",
		zhCN = "威胁值倒计时"
	},
	settings_threat_timer_explainer = {
		de = "Legt fest, wie lange es dauert, bis die Sanduhr sich dreht. Dies beeinflusst im Erkundungsmodus auch die Anzahl der Bedrohungsstufen pro Ebene.\nAchtung: Diese Einstellung kann während eines Laufs nicht geändert werden.",
		en = "Меняет время между поворотами песочных часов. В режиме исследования это также влияет на число уровней угрозы на этаж.\nЭту настройку нельзя менять во время забега.",
		es = "Cambia cuánto tarda en girar el reloj de arena. Ten en cuenta que esto también influirá en el número de niveles de amenaza por planta en el modo de exploración.\nNota: Este ajuste no se puede modificar durante una partida.",
		fr = "Modifie le délai avant que le sablier ne se retourne. Cela affectera également le nombre de niveaux de menace par étage en mode Exploration.\nRemarque : ce paramètre ne peut pas être modifié en cours de partie.",
		ja = "砂時計が回転するまでの時間を変更します。 なお、 これは探索モードでの階層ごとの脅威レベルの数字にも影響を与えます。 \nこの設定はプレイ中に変更できません。 ",
		ko = "모래시계가 뒤집히는데 걸리는 시간을 변경합니다. 탐험가 모드에서는 이 설정이 층마다 존재하는 위협 단계의 수에 영향을 줍니다.\n이 설정은 게임 도중 변경할 수 없습니다.",
		pl = "Zmienia to, co ile czasu obraca się klepsydra. Uwaga: wpłynie to również na to, ile jest poziomów zagrożenia na piętro w trybie odkrywcy.\nUwaga: tego ustawienia nie można zmienić w trakcie rozgrywki.",
		ptBR = "Altera o tempo necessário para que a ampulheta gire. Observe que isto também terá um impacto no número de níveis de ameaça por andar no modo de Exploração.\nObserve que esta configuração não poderá ser alterada durante a partida.",
		zhCN = "更改沙漏倒转所需的时间。 探索模式下每个楼层的威胁等级也会受到影响。 \n请注意， 该设置在游戏过程中无法更改。 "
	},
	settings_difficulty = {
		de = "Schwierigkeitsgrad",
		en = "Сложность",
		es = "Dificultad",
		fr = "Difficulté",
		ja = "難易度",
		ko = "난이도",
		pl = "Poziom trudności",
		ptBR = "Dificuldade",
		zhCN = "游戏难度"
	},
	settings_difficulty_explainer = {
		de = "Ändert die Basiswerte gegnerischer Einheiten.\nAchtung: Diese Einstellung kann während eines Laufs nicht geändert werden.",
		en = "Меняет базовые характеристики вражеских юнитов.\nЭту настройку нельзя менять во время забега.",
		es = "Cambia las estadísticas de base de las unidades enemigas.\nNota: Este ajuste no se puede modificar durante una partida.",
		fr = "Modifie les statistiques de base des unités ennemies.\nRemarque : ce paramètre ne peut pas être modifié en cours de partie.",
		ja = "敵ユニットの基礎ステータスを変更します。 \nこの設定はプレイ中に変更できません。 ",
		ko = "적 유닛의 기본 능력치를 변경합니다.\n이 설정은 게임 도중 변경할 수 없습니다.",
		pl = "Zmienia podstawowe atrybuty jednostek wroga.\nUwaga: tego ustawienia nie można zmienić w trakcie rozgrywki.",
		ptBR = "Altera os atributos base das unidades inimigas.\nObserve que esta configuração não poderá ser alterada durante a partida.",
		zhCN = "更改敌方单位的基础属性。 \n请注意， 该设置在游戏过程中无法更改。 "
	},
	settings_difficulty_easy = {
		de = "Gemütlich",
		en = "Легко",
		es = "Casual",
		fr = "Détente",
		ja = "カジュアル",
		ko = "캐주얼",
		pl = "Łatwy",
		ptBR = "Casual",
		zhCN = "休闲"
	},
	settings_difficulty_normal = {
		de = "Normal",
		en = "Обычная",
		es = "Normal",
		fr = "Normal",
		ja = "ノーマル",
		ko = "보통",
		pl = "Normalny",
		ptBR = "Normal",
		zhCN = "普通"
	},
	settings_difficulty_hard = {
		de = "Schwer",
		en = "Сложно",
		es = "Difícil",
		fr = "Difficile",
		ja = "ハード",
		ko = "어려움",
		pl = "Trudny",
		ptBR = "Difícil",
		zhCN = "困难"
	},
	settings_difficulty_very_hard = {
		de = "Brutal",
		en = "Брутально",
		es = "Brutal",
		fr = "Brutal",
		ja = "ブルータル",
		ko = "가혹함",
		pl = "Brutalny",
		ptBR = "Brutal",
		zhCN = "残酷"
	},
	input_title = {
		de = "EINGABE",
		en = "УПРАВЛЕНИЕ",
		es = "CONTROLES",
		fr = "TOUCHE",
		ja = "入力",
		ko = "입력",
		pl = "STEROWANIE",
		ptBR = "ENTRADA",
		zhCN = "键 位"
	},
	input_move_left = {
		de = "Nach links bewegen",
		en = "Двигаться влево",
		es = "Ir a la izquierda",
		fr = "Déplac. gauche",
		ja = "左移動",
		ko = "왼쪽으로 이동",
		pl = "Ruch w lewo",
		ptBR = "Mover para a esquerda",
		zhCN = "向左移动"
	},
	input_move_right = {
		de = "Nach rechts bewegen",
		en = "Двигаться вправо",
		es = "Ir a la derecha",
		fr = "Déplac. droite",
		ja = "右移動",
		ko = "오른쪽으로 이동",
		pl = "Ruch w prawo",
		ptBR = "Mover para a direita",
		zhCN = "向右移动"
	},
	input_move_up = {
		de = "Nach oben bewegen",
		en = "Двигаться вверх",
		es = "Ir arriba",
		fr = "Déplac. haut",
		ja = "上移動",
		ko = "위로 이동",
		pl = "Ruch w górę",
		ptBR = "Mover para cima",
		zhCN = "向上移动"
	},
	input_move_down = {
		de = "Nach unten bewegen",
		en = "Двигаться вниз",
		es = "Ir abajo",
		fr = "Déplac. bas",
		ja = "下移動",
		ko = "아래로 이동",
		pl = "Ruch w dół",
		ptBR = "Mover para baixo",
		zhCN = "向下移动"
	},
	input_add_button = {
		de = "TASTE HINZUFÜGEN",
		en = "ДОБАВИТЬ КНОПКУ",
		es = "AÑADIR TECLA/BOTÓN",
		fr = "AJOUTER TOUCHE",
		ja = "ボタンを追加",
		ko = "버튼 추가",
		pl = "DODAJ PRZYCISK",
		ptBR = "ADICIONAR BOTÃO",
		zhCN = "添加按键"
	},
	input_clear = {
		de = "ZURÜCKSETZEN",
		en = "ОЧИСТИТЬ",
		es = "ELIMINAR",
		fr = "EFFACER",
		ja = "リセット",
		ko = "지우기",
		pl = "WYCZYŚĆ",
		ptBR = "LIMPAR",
		zhCN = "清除"
	},
	input_hold_any_key_to_reset_all_input = {
		de = "Beliebige Taste gedrückt halten, um alle Eingaben zurückzusetzen",
		en = "Зажмите любую клавишу, чтобы сбросить всё управление",
		es = "Mantén cualquier tecla para restablecer todos los controles.",
		fr = "Maintenir une touche pour tout réinitialiser",
		ja = "任意のキーを長押しですべてリセットされます",
		ko = "모든 키설정을 초기화하려면 아무 키나 길게 누르세요",
		pl = "Przytrzymaj dowolny przycisk, by zresetować przypisanie",
		ptBR = "Segure qualquer tecla para reiniciar todas as entradas",
		zhCN = "随便按住一个键就能重置所有键位"
	},
	input_ability = {
		de = "Fähigkeit",
		en = "Способность",
		es = "Usar habilidad",
		fr = "Capacité",
		ja = "アビリティ",
		ko = "능력",
		pl = "Umiejętność",
		ptBR = "Habilidade",
		zhCN = "能力"
	},
	input_minimap = {
		de = "Minikartengröße umschalten",
		en = "Переключить размер мини-карты",
		es = "Cambiar tamaño del minimapa",
		fr = "Modifier taille de la minicarte",
		ja = "ミニマップの大きさ切り替え",
		ko = "미니 맵 크기 조정",
		pl = "Przełącz rozmiar minimapy",
		ptBR = "Alternar tamanho do minimapa",
		zhCN = "切换小地图尺寸"
	},
	input_more_info = {
		de = "Mehr Infos-Anzeige",
		en = "Экран подробностей",
		es = "Pantalla de más información",
		fr = "Plus d’infos",
		ja = "詳細情報画面",
		ko = "상세 정보 화면",
		pl = "Ekran dodatkowych informacji",
		ptBR = "Tela de mais informação",
		zhCN = "详情信息界面"
	},
	input_squad_info = {
		de = "Truppeninfo-Anzeige",
		en = "Экран отряда",
		es = "Pantalla de información del pelotón",
		fr = "Infos de l’escouade",
		ja = "部隊情報画面",
		ko = "분대 정보 화면",
		pl = "Ekran informacji o oddziale",
		ptBR = "Tela de informações da equipe",
		zhCN = "战队信息界面"
	},
	input_item_info = {
		de = "Gegenstandsinfo-Anzeige",
		en = "Информация о предмете",
		es = "Pantalla de información de objetos",
		fr = "Infos des objets",
		ja = "アイテム情報画面",
		ko = "아이템 정보 화면",
		pl = "Ekran informacji o przedmiotach",
		ptBR = "Tela de informações de itens",
		zhCN = "物品信息界面"
	},
	input_rally = {
		de = "Einheiten versammeln",
		en = "Собрать отряд",
		es = "Reunir unidades",
		fr = "Rallier les unités",
		ja = "ユニットを集結",
		ko = "유닛 집결",
		pl = "Zbierz jednostki",
		ptBR = "Agrupar unidades",
		zhCN = "集结单位"
	},
	input_banish = {
		de = "Verbannen",
		en = "Изгнать",
		es = "Desterrar",
		fr = "Bannir",
		ja = "追放",
		ko = "추방",
		pl = "Przegnaj",
		ptBR = "Banir",
		zhCN = "放逐"
	},
	input_reroll = {
		de = "Neuwürfeln",
		en = "Обновить",
		es = "Reintentar",
		fr = "Nouv. choix",
		ja = "リロール",
		ko = "갱신",
		pl = "Przelosuj",
		ptBR = "Revigorar",
		zhCN = "刷新"
	},
	SPACE = {
		de = "LEERTASTE",
		en = "SPACE",
		es = "ESPACIO",
		fr = "ESPACE",
		ja = "Space",
		ko = "스페이스키",
		pl = "SPACJA",
		ptBR = "ESPAÇO",
		zhCN = "空格"
	},
	ESC = {
		de = "ESC",
		en = "ESC",
		es = "ESC",
		fr = "ECHAP",
		ja = "Esc",
		ko = "ESC",
		pl = "ESC",
		ptBR = "ESC",
		zhCN = "退出/Esc"
	},
	UP = {
		de = "HOCH",
		en = "UP",
		es = "ARRIBA",
		fr = "HAUT",
		ja = "上",
		ko = "위 방향키",
		pl = "W_GÓRĘ",
		ptBR = "CIMA",
		zhCN = "方向键“上”"
	},
	DOWN = {
		de = "RUNTER",
		en = "DOWN",
		es = "ABAJO",
		fr = "BAS",
		ja = "下",
		ko = "아래 방향키",
		pl = "W_DÓŁ",
		ptBR = "BAIXO",
		zhCN = "方向键“下”"
	},
	LEFT = {
		de = "LINKS",
		en = "LEFT",
		es = "IZQUIERDA",
		fr = "GAUCHE",
		ja = "左",
		ko = "왼쪽 방향키",
		pl = "W_LEWO",
		ptBR = "ESQUERDA",
		zhCN = "方向键“左”"
	},
	RIGHT = {
		de = "RECHTS",
		en = "RIGHT",
		es = "DERECHA",
		fr = "DROITE",
		ja = "右",
		ko = "오른쪽 방향키",
		pl = "W_PRAWO",
		ptBR = "DIREITA",
		zhCN = "方向键“右”"
	},
	LSHIFT = {
		de = "LSHIFT",
		en = "SHIFT",
		es = "MAYÚS IZQ.",
		fr = "MAJ G.",
		ja = "左Shift",
		ko = "왼쪽 Shift키",
		pl = "SHIFT_L",
		ptBR = "SHIFTE",
		zhCN = "左Shift"
	},
	RSHIFT = {
		de = "RSHIFT",
		en = "R-SHIFT",
		es = "MAYÚS DER.",
		fr = "MAJ D.",
		ja = "右Shift",
		ko = "오른쪽 Shift키",
		pl = "SHIFT_P",
		ptBR = "SHIFTD",
		zhCN = "右Shift"
	},
	LCTRL = {
		de = "LSTRG",
		en = "CTRL",
		es = "CTRL IZQ.",
		fr = "CTRL G.",
		ja = "左Ctrl",
		ko = "왼쪽 Ctrl키",
		pl = "CTRL_L",
		ptBR = "CTRLE",
		zhCN = "左Ctrl"
	},
	RCTRL = {
		de = "RSTRG",
		en = "R-CTRL",
		es = "CTRL DER.",
		fr = "CTRL D.",
		ja = "右Ctrl",
		ko = "오른쪽 Ctrl키",
		pl = "CTRL_P",
		ptBR = "CTRLD",
		zhCN = "右Ctrl"
	},
	LALT = {
		de = "ALT",
		en = "ALT",
		es = "ALT IZQ.",
		fr = "ALT G.",
		ja = "左Alt",
		ko = "왼쪽 Alt키",
		pl = "ALT_L",
		ptBR = "ALTE",
		zhCN = "左Alt"
	},
	RALT = {
		de = "ALTGR",
		en = "R-ALT",
		es = "ALT DER.",
		fr = "ALT GR",
		ja = "右Alt",
		ko = "오른쪽 Alt키",
		pl = "ALT_P",
		ptBR = "ALTD",
		zhCN = "右Alt"
	},
	TAB = {
		de = "TAB",
		en = "TAB",
		es = "TAB",
		fr = "TAB",
		ja = "Tab",
		ko = "Tab키",
		pl = "TAB",
		ptBR = "TAB",
		zhCN = "制表/Tab"
	},
	ENTER = {
		de = "EINGABE",
		en = "ENTER",
		es = "ENTRAR",
		fr = "ENTRÉE",
		ja = "Enter",
		ko = "Enter키",
		pl = "ENTER",
		ptBR = "ENTER",
		zhCN = "回车/Enter"
	},
	BACKSPACE = {
		de = "ZURÜCK",
		en = "BACKSPACE",
		es = "RETROCESO",
		fr = "RET. ARR.",
		ja = "Backspace",
		ko = "Backspace키",
		pl = "BACKSPACE",
		ptBR = "BACKSPACE",
		zhCN = "退格/Backspace/Bksp"
	},
	INS = {
		de = "EINF",
		en = "INSERT",
		es = "INSERT",
		fr = "INSER",
		ja = "Insert",
		ko = "INS",
		pl = "INS",
		ptBR = "INS",
		zhCN = "插入/Insert/Ins"
	},
	DEL = {
		de = "ENTF",
		en = "DELETE",
		es = "SUPR",
		fr = "SUPPR",
		ja = "Delete",
		ko = "DEL",
		pl = "DEL",
		ptBR = "DEL",
		zhCN = "删除/Delete/Del"
	},
	PGUP = {
		de = "BILDHOCH",
		en = "PGUP",
		es = "RE PÁG",
		fr = "DÉFIL. H.",
		ja = "PageUp",
		ko = "PGUP",
		pl = "PGUP",
		ptBR = "PGUP",
		zhCN = "向上翻页/Page Up/PgUp"
	},
	PGDN = {
		de = "BILDRUNTER",
		en = "PGDN",
		es = "AV PÁG",
		fr = "DÉFIL. B.",
		ja = "PageDown",
		ko = "PGDN",
		pl = "PGDN",
		ptBR = "PGDN",
		zhCN = "向下翻页/Page Down/PgDn"
	},
	HOME = {
		de = "POS1",
		en = "HOME",
		es = "INICIO",
		fr = "DÉBUT",
		ja = "Home",
		ko = "HOME",
		pl = "HOME",
		ptBR = "HOME",
		zhCN = "起始/Home"
	},
	END = {
		de = "ENDE",
		en = "END",
		es = "FIN",
		fr = "FIN",
		ja = "End",
		ko = "END",
		pl = "END",
		ptBR = "END",
		zhCN = "末尾/End"
	},
	NUM0 = {
		de = "NUM0",
		en = "NUM0",
		es = "0 (NUM.)",
		fr = "NUM0",
		ja = "Num0",
		ko = "NUM0",
		pl = "NUM0",
		ptBR = "NUM0",
		zhCN = "数字键盘0"
	},
	NUM1 = {
		de = "NUM1",
		en = "NUM1",
		es = "1 (NUM.)",
		fr = "NUM1",
		ja = "Num1",
		ko = "NUM1",
		pl = "NUM1",
		ptBR = "NUM1",
		zhCN = "数字键盘1"
	},
	NUM2 = {
		de = "NUM2",
		en = "NUM2",
		es = "2 (NUM.)",
		fr = "NUM2",
		ja = "Num2",
		ko = "NUM2",
		pl = "NUM2",
		ptBR = "NUM2",
		zhCN = "数字键盘2"
	},
	NUM3 = {
		de = "NUM3",
		en = "NUM3",
		es = "3 (NUM.)",
		fr = "NUM3",
		ja = "Num3",
		ko = "NUM3",
		pl = "NUM3",
		ptBR = "NUM3",
		zhCN = "数字键盘3"
	},
	NUM4 = {
		de = "NUM4",
		en = "NUM4",
		es = "4 (NUM.)",
		fr = "NUM4",
		ja = "Num4",
		ko = "NUM4",
		pl = "NUM4",
		ptBR = "NUM4",
		zhCN = "数字键盘4"
	},
	NUM5 = {
		de = "NUM5",
		en = "NUM5",
		es = "5 (NUM.)",
		fr = "NUM5",
		ja = "Num5",
		ko = "NUM5",
		pl = "NUM5",
		ptBR = "NUM5",
		zhCN = "数字键盘5"
	},
	NUM6 = {
		de = "NUM6",
		en = "NUM6",
		es = "6 (NUM.)",
		fr = "NUM6",
		ja = "Num6",
		ko = "NUM6",
		pl = "NUM6",
		ptBR = "NUM6",
		zhCN = "数字键盘6"
	},
	NUM7 = {
		de = "NUM7",
		en = "NUM7",
		es = "7 (NUM.)",
		fr = "NUM7",
		ja = "Num7",
		ko = "NUM7",
		pl = "NUM7",
		ptBR = "NUM7",
		zhCN = "数字键盘7"
	},
	NUM8 = {
		de = "NUM8",
		en = "NUM8",
		es = "8 (NUM.)",
		fr = "NUM8",
		ja = "Num8",
		ko = "NUM8",
		pl = "NUM8",
		ptBR = "NUM8",
		zhCN = "数字键盘8"
	},
	NUM9 = {
		de = "NUM9",
		en = "NUM9",
		es = "9 (NUM.)",
		fr = "NUM9",
		ja = "Num9",
		ko = "NUM9",
		pl = "NUM9",
		ptBR = "NUM9",
		zhCN = "数字键盘9"
	},
	NUMDIV = {
		de = "NUMTEILEN",
		en = "NUMDIV",
		es = "/ (NUM.)",
		fr = "NUMDIV",
		ja = "NumDiv",
		ko = "키패드/",
		pl = "/ (NUM.)",
		ptBR = "NUMDIV",
		zhCN = "数字键盘/"
	},
	NUMMULT = {
		de = "NUMMULT",
		en = "NUMMULT",
		es = "* (NUM.)",
		fr = "NUMMULT",
		ja = "NumMult",
		ko = "키패드*",
		pl = "* (NUM.)",
		ptBR = "NUMMULT",
		zhCN = "数字键盘*"
	},
	NUMSUB = {
		de = "MUMMINUS",
		en = "NUMSUB",
		es = "- (NUM.)",
		fr = "NUMSOUS",
		ja = "NumSub",
		ko = "키패드-",
		pl = "- (NUM.)",
		ptBR = "NUMSUB",
		zhCN = "数字键盘-"
	},
	NUMADD = {
		de = "NUMPLUS",
		en = "NUMADD",
		es = "NUMADD",
		fr = "NUMADD",
		ja = "NumAdd",
		ko = "키패드+",
		pl = "+ (NUM.)",
		ptBR = "NUMADD",
		zhCN = "数字键盘+"
	},
	NUMDEC = {
		de = "NUMKOMMA",
		en = "NUMDEC",
		es = ". (NUM.)",
		fr = "NUMDÉC",
		ja = "NumDec",
		ko = "키패드.",
		pl = ". (NUM.)",
		ptBR = "NUMDEC",
		zhCN = "数字键盘."
	},
	NUMEQUAL = {
		de = "NUMGLEICH",
		en = "NUMEQUAL",
		es = "NUMEQUAL",
		fr = "NUMÉGAL",
		ja = "NumEqual",
		ko = "키패드=",
		pl = "= (NUM.)",
		ptBR = "NUMIGUAL",
		zhCN = "数字键盘="
	},
	NUMENTER = {
		de = "NUMEINGABE",
		en = "NUMENTER",
		es = "INTRO",
		fr = "NUMENTR",
		ja = "NumEnter",
		ko = "키패드Enter",
		pl = "NUMENTER",
		ptBR = "NUMENTER",
		zhCN = "数字键盘回车/Numpad Enter"
	},
	NUMLOCK = {
		de = "NUMLOCK",
		en = "NUMLOCK",
		es = "BLOQ NUM",
		fr = "VERRNUM",
		ja = "NumLock",
		ko = "NUMLOCK",
		pl = "NUMLOCK",
		ptBR = "NUMLOCK",
		zhCN = "数字键盘锁定/Numlock/Num"
	},
	CAPS = {
		de = "FESTSTELL",
		en = "CAPS",
		es = "BLOQ MAYÚS",
		fr = "MAJ",
		ja = "Caps",
		ko = "Caps Lock",
		pl = "CAPS",
		ptBR = "CAPS",
		zhCN = "大写锁定/Caps"
	},
	SCROLLOCK = {
		de = "ROLLEN",
		en = "SCROLLOCK",
		es = "BLOQ DESPL",
		fr = "VERRDÉFIL",
		ja = "ScrollLock",
		ko = "SCROLLOCK",
		pl = "SCROLLLOCK",
		ptBR = "SCROLLOCK",
		zhCN = "滚动锁定/ScrollLock/ScrLk"
	},
	MOUSE_WHEEL_UP = {
		de = "MAUSRAD_HOCH",
		en = "MOUSE_WHEEL_UP",
		es = "RUEDA ARRIBA",
		fr = "MOLETTE_SOURIS_HAUT",
		ja = "マウス上スクロール",
		ko = "마우스 휠 위로",
		pl = "KOŁO_MYSZY_W_GÓRĘ",
		ptBR = "RODA_DO_MOUSE_CIMA",
		zhCN = "鼠标滑轮向上"
	},
	MOUSE_WHEEL_DOWN = {
		de = "MAUSRAD_RUNTER",
		en = "MOUSE_WHEEL_DOWN",
		es = "RUEDA ABAJO",
		fr = "MOLETTE_SOURIS_BAS",
		ja = "マウス下スクロール",
		ko = "마우스 휠 아래로",
		pl = "KOŁO_MYSZY_W_DÓŁ",
		ptBR = "RODA_DO_MOUSE_BAIXO",
		zhCN = "鼠标滑轮向下"
	},
	L_CLICK = {
		de = "L_KLICK",
		en = "L_CLICK",
		es = "CLIC IZQUIERDO",
		fr = "CLIC_G",
		ja = "左クリック",
		ko = "왼쪽 버튼 클릭",
		pl = "LPM",
		ptBR = "CLIQUE_E",
		zhCN = "鼠标左键"
	},
	M_CLICK = {
		de = "M_KLICK",
		en = "M_CLICK",
		es = "CLIC CENTRAL",
		fr = "CLIC_M",
		ja = "ミドルクリック",
		ko = "가운데 버튼 클릭",
		pl = "ŚPM",
		ptBR = "CLIQUE_M",
		zhCN = "鼠标中键"
	},
	R_CLICK = {
		de = "R_KLICK",
		en = "R_CLICK",
		es = "CLIC DERECHO",
		fr = "CLIC_D",
		ja = "右クリック",
		ko = "오른쪽 버튼 클릭",
		pl = "PPM",
		ptBR = "CLIQUE_D",
		zhCN = "鼠标右键"
	},
	MOUSE_MOVE = {
		de = "MAUSBEWEGUNG",
		en = "MOUSE_MOVE",
		es = "MOVER RATÓN",
		fr = "DÉP_SOURIS",
		ja = "マウス移動",
		ko = "마우스 이동",
		pl = "RUCH_MYSZĄ",
		ptBR = "MOV_MOUSE",
		zhCN = "鼠标移动"
	},
	MOUSE_1 = {
		de = "MAUS_1",
		en = "MOUSE_1",
		es = "RATÓN 1",
		fr = "SOURIS_1",
		ja = "マウスボタン1",
		ko = "MOUSE_1",
		pl = "MYSZ_1",
		ptBR = "MOUSE_1",
		zhCN = "鼠标1号键"
	},
	MOUSE_2 = {
		de = "MAUS_2",
		en = "MOUSE_2",
		es = "RATÓN 2",
		fr = "SOURIS_2",
		ja = "マウスボタン2",
		ko = "MOUSE_2",
		pl = "MYSZ_2",
		ptBR = "MOUSE_2",
		zhCN = "鼠标2号键"
	},
	MOUSE_3 = {
		de = "MAUS_3",
		en = "MOUSE_3",
		es = "RATÓN 3",
		fr = "SOURIS_3",
		ja = "マウスボタン3",
		ko = "MOUSE_3",
		pl = "MYSZ_3",
		ptBR = "MOUSE_3",
		zhCN = "鼠标3号键"
	},
	MOUSE_4 = {
		de = "MAUS_4",
		en = "MOUSE_4",
		es = "RATÓN 4",
		fr = "SOURIS_4",
		ja = "マウスボタン4",
		ko = "MOUSE_4",
		pl = "MYSZ_4",
		ptBR = "MOUSE_4",
		zhCN = "鼠标4号键"
	},
	MOUSE_5 = {
		de = "MAUS_5",
		en = "MOUSE_5",
		es = "RATÓN 5",
		fr = "SOURIS_5",
		ja = "マウスボタン5",
		ko = "MOUSE_5",
		pl = "MYSZ_5",
		ptBR = "MOUSE_5",
		zhCN = "鼠标5号键"
	},
	MOUSE_6 = {
		de = "MAUS_6",
		en = "MOUSE_6",
		es = "RATÓN 6",
		fr = "SOURIS_6",
		ja = "マウスボタン6",
		ko = "MOUSE_6",
		pl = "MYSZ_6",
		ptBR = "MOUSE_6",
		zhCN = "鼠标6号键"
	},
	MOUSE_7 = {
		de = "MAUS_7",
		en = "MOUSE_7",
		es = "RATÓN 7",
		fr = "SOURIS_7",
		ja = "マウスボタン7",
		ko = "MOUSE_7",
		pl = "MYSZ_7",
		ptBR = "MOUSE_7",
		zhCN = "鼠标7号键"
	},
	MOUSE_8 = {
		de = "MAUS_8",
		en = "MOUSE_8",
		es = "RATÓN 8",
		fr = "SOURIS_8",
		ja = "マウスボタン8",
		ko = "MOUSE_8",
		pl = "MYSZ_8",
		ptBR = "MOUSE_8",
		zhCN = "鼠标8号键"
	},
	reset_save_sure = {
		de = "Bist du sicher?",
		en = "СБРОСИТЬ СОХРАНЕНИЕ?",
		es = "¿Seguro?",
		fr = "Confirmer ?",
		ja = "本当によろしいですか？ ",
		ko = "계속 하시겠습니까?",
		pl = "Na pewno?",
		ptBR = "Tem certeza?",
		zhCN = "确定？ "
	},
	reset_save_yes = {
		de = "Ja, zurücksetzen",
		en = "ДА, СБРОСИТЬ",
		es = "Sí, borrar",
		fr = "Oui, réinitialiser",
		ja = "はい",
		ko = "네, 초기화합니다",
		pl = "Tak, zresetuj",
		ptBR = "Sim, reiniciar",
		zhCN = "确定重置"
	},
	reset_save_no = {
		de = "Nein, abbrechen",
		en = "НЕТ, ОТМЕНА",
		es = "No, cancelar",
		fr = "Non, annuler",
		ja = "いいえ",
		ko = "아뇨, 취소합니다",
		pl = "Nie, anuluj",
		ptBR = "Não, cancelar",
		zhCN = "算了"
	},
	pause_paused = {
		de = "ANGEHALTEN",
		en = "ПАУЗА",
		es = "PAUSA",
		fr = "PAUSE",
		ja = "一時停止",
		ko = "일시정지",
		pl = "PAUZA",
		ptBR = "PAUSADO",
		zhCN = "游戏暂停"
	},
	pause_resume = {
		de = "Fortfahren",
		en = "Продолжить",
		es = "Reanudar",
		fr = "Reprendre",
		ja = "再開",
		ko = "재개",
		pl = "Wznów",
		ptBR = "Continuar",
		zhCN = "继续游戏"
	},
	end_run = {
		de = "Speichern & Beenden",
		en = "Завершить забег",
		es = "Guardar y salir",
		fr = "Sauvegarder et quitter",
		ja = "セーブして終了",
		ko = "저장 후 종료",
		pl = "Zapisz i wyjdź",
		ptBR = "Salvar e sair",
		zhCN = "保存并退出"
	},
	end_run_confirm = {
		de = "Ja, speichern und beenden",
		en = "Да, завершить забег",
		es = "Sí, guardar y salir",
		fr = "Oui, sauvegarder et quitter",
		ja = "はい、 セーブして終了",
		ko = "예, 저장 후 종료",
		pl = "Tak, zapisz i wyjdź",
		ptBR = "Sim, salvar e sair",
		zhCN = "是， 保存并退出"
	},
	end_run_old = {
		de = "Lauf beenden",
		en = "Завершить забег",
		es = "Terminar partida",
		fr = "Terminer la partie",
		ja = "ランを終える",
		ko = "플레이 종료",
		pl = "Zakończ podejście",
		ptBR = "Finalizar partida",
		zhCN = "结束本局"
	},
	end_run_confirm_old = {
		de = "Ja, Lauf beenden",
		en = "Да, завершить забег",
		es = "Sí, terminar",
		fr = "Oui, terminer la partie",
		ja = "はい",
		ko = "네, 플레이를 종료합니다",
		pl = "Tak, zakończ podejście",
		ptBR = "Sim, finalizar a partida",
		zhCN = "是， 结束游戏"
	},
	end_run_cancel = {
		de = "Nein, Lauf fortführen",
		en = "Нет, продолжить забег",
		es = "No, continuar",
		fr = "Non, continuer à jouer",
		ja = "いいえ",
		ko = "아니요, 플레이를 계속합니다",
		pl = "Nie, kontynuuj podejście",
		ptBR = "Não, continuar a partida",
		zhCN = "否， 继续游戏"
	},
	pause_main_menu = {
		de = "Hauptmenü",
		en = "Главное меню",
		es = "Menú principal",
		fr = "Menu principal",
		ja = "メインメニュー",
		ko = "메인 메뉴",
		pl = "Menu główne",
		ptBR = "Menu Principal",
		zhCN = "主 菜 单"
	},
	pause_settings = {
		de = "Einstellungen",
		en = "Настройки",
		es = "Opciones",
		fr = "Paramètres",
		ja = "設定",
		ko = "설정",
		pl = "Ustawienia",
		ptBR = "Configurações",
		zhCN = "设置"
	},
	lang_select_language = {
		de = "Deutsch",
		en = "English",
		es = "Español",
		fr = "Français",
		ja = "日本語",
		ko = "한국어",
		pl = "Polski",
		ptBR = "Português do Brasil",
		zhCN = "简体中文"
	},
	lang_select_which_language = {
		de = "Welche Sprache soll es sein?",
		en = "Какой язык выбрать?",
		es = "¿En qué idioma quieres jugar?",
		fr = "Choisissez votre langue",
		ja = "言語を選んでください",
		ko = "어떤 언어를 사용하시겠습니까?",
		pl = "W jakim języku chcesz grać?",
		ptBR = "Qual idioma você gostaria de usar?",
		zhCN = "希望使用哪种语言？ "
	},
	cancel = {
		de = "Abbrechen",
		en = "Отмена",
		es = "Cancelar",
		fr = "Annuler",
		ja = "やめる",
		ko = "취소",
		pl = "Anuluj",
		ptBR = "Cancelar",
		zhCN = "取消"
	},
	continue = {
		de = "Fortfahren",
		en = "Продолжить",
		es = "Continuar",
		fr = "Continuer",
		ja = "続ける",
		ko = "계속",
		pl = "Kontynuuj",
		ptBR = "Continuar",
		zhCN = "继续"
	},
	accept = {
		de = "Akzeptieren",
		en = "Принять",
		es = "Aceptar",
		fr = "Accepter",
		ja = "承認",
		ko = "수락",
		pl = "Akceptuj",
		ptBR = "Aceitar",
		zhCN = "接受"
	},
	reject = {
		de = "Ablehnen",
		en = "Отклонить",
		es = "Rechazar",
		fr = "Rejeter",
		ja = "拒否",
		ko = "거절",
		pl = "Odrzuć",
		ptBR = "Rejeitar",
		zhCN = "拒绝"
	},
	banish = {
		de = "Verbannen",
		en = "Изгнать",
		es = "Desterrar",
		fr = "Bannir",
		ja = "追放",
		ko = "추방",
		pl = "Przegnaj",
		ptBR = "Banir",
		zhCN = "放逐"
	},
	buy = {
		de = "Kaufen",
		en = "Купить",
		es = "Comprar",
		fr = "Acheter",
		ja = "購入",
		ko = "구매",
		pl = "Kup",
		ptBR = "Comprar",
		zhCN = "购买"
	},
	not_now = {
		de = "Jetzt nicht",
		en = "Не сейчас",
		es = "Ahora no",
		fr = "Pas maintenant",
		ja = "今は結構",
		ko = "나중에",
		pl = "Nie teraz",
		ptBR = "Agora não",
		zhCN = "暂不"
	},
	activate = {
		de = "Aktivieren",
		en = "Активировать",
		es = "Activar",
		fr = "Activer",
		ja = "作動",
		ko = "활성화",
		pl = "Aktywuj",
		ptBR = "Ativar",
		zhCN = "启动"
	},
	current = {
		de = "Aktuell",
		en = "Текущее",
		es = "Actual",
		fr = "Actuel",
		ja = "現在",
		ko = "현상태",
		pl = "Aktualnie",
		ptBR = "Atual",
		zhCN = "当前"
	},
	next = {
		de = "Folgend",
		en = "Следующее",
		es = "Siguiente",
		fr = "Prochain",
		ja = "次回",
		ko = "다음",
		pl = "Po ulepszeniu",
		ptBR = "Próximo",
		zhCN = "下一个"
	},
	try_again = {
		de = "Erneut versuchen",
		en = "Повторить",
		es = "Reintentar",
		fr = "Réessayer",
		ja = "再挑戦",
		ko = "다시 시도하기",
		pl = "Spróbuj ponownie",
		ptBR = "Tentar novamente",
		zhCN = "再来一次"
	},
	select = {
		de = "Auswählen",
		en = "Выбрать",
		es = "Seleccionar",
		fr = "Sélectionner",
		ja = "選択",
		ko = "선택",
		pl = "Wybierz",
		ptBR = "Selecionar",
		zhCN = "选择"
	},
	press_any_key = {
		de = "Drücke eine Taste",
		en = "Нажмите любую клавишу",
		es = "Pulsa cualquier tecla",
		fr = "Appuyez sur une touche",
		ja = "任意のキーを押してください",
		ko = "아무 키나 누르세요",
		pl = "Naciśnij dowolny klawisz",
		ptBR = "Pressione qualquer tecla",
		zhCN = "按下任意键"
	},
	saving_game = {
		de = "Spiel wird gespeichert …",
		en = "Сохранение...",
		es = "Guardando...",
		fr = "Sauvegarde en cours...",
		ja = "セーブ中……",
		ko = "게임 저장 중...",
		pl = "Zapisywanie gry...",
		ptBR = "Salvando o jogo...",
		zhCN = "正在保存游戏……"
	},
	thanks_for_playing = {
		de = "Danke fürs Spielen!",
		en = "Спасибо за игру!",
		es = "¡Gracias por jugar!",
		fr = "Merci d’avoir joué !",
		ja = "Thanks for playing!",
		ko = "플레이해 주셔서 감사합니다!",
		pl = "Dziękujemy za grę!",
		ptBR = "Obrigado por jogar!",
		zhCN = "感谢体验！ "
	},
	demo_completed = {
		de = "Demo abgeschlossen",
		en = "Демо пройдено",
		es = "Demo completada",
		fr = "Démo terminée",
		ja = "デモクリア",
		ko = "데모 버전 클리어",
		pl = "Ukończono demo",
		ptBR = "Demo concluída",
		zhCN = "试玩版通关"
	},
	remember_to_wishlist = {
		de = "Denke daran, die Vollversion auf die Wunschliste zu setzen",
		en = "Не забудьте добавить полную версию в список желаемого",
		es = "¡Añade la versión completa del juego a tu lista de deseados!",
		fr = "N’oubliez pas d’ajouter le jeu à votre liste de souhaits !",
		ja = "ウィッシュリストへの追加をお願いします",
		ko = "정식 버전 게임도 꼭 찜해주세요",
		pl = "Pamiętaj, by dodać pełną wersję do listy życzeń",
		ptBR = "Lembre-se de adicionar a versão completa à lista de desejos",
		zhCN = "记得把正式版加入愿望单！ "
	},
	demo_run_end_heading = {
		de = "Hoffentlich gefällt dir die Demo!",
		en = "Надеемся, демо вам нравится!",
		es = "¡Esperamos que te esté gustando la demo!",
		fr = "Nous espérons que vous appréciez la démo !",
		ja = "デモ版をお楽しみいただけましたか？ ",
		ko = "데모를 재밌게 즐기셨길 바랍니다!",
		pl = "Mamy nadzieję, że demo ci się podobało!",
		ptBR = "Espero que você esteja gostando da versão de demonstração!",
		zhCN = "希望你试玩得开心！ "
	},
	demo_run_end_remember = {
		de = "Bitte daran denken:",
		en = "Не забудьте:",
		es = "Recuerda añadirlo a tu",
		fr = "N’oubliez pas d’ajouter le jeu à votre",
		ja = "よろしければ、 以下にお進みください。 ",
		ko = "잊지 마세요!",
		pl = "Przypominamy:",
		ptBR = "Por favor, lembre-se da:",
		zhCN = "温馨提示： "
	},
	demo_run_end_full_version = {
		de = "Die Vollversion des Spiels wird mehrere Dungeons, spielbare Charaktere, Vorteile, Fertigkeitsbäume und viel mehr Content haben!",
		en = "В полной версии игры будут несколько подземелий, играбельные персонажи, перки, деревья навыков и еще много контента!",
		es = "La versión completa del juego tendrá varias mazmorras, personajes, ventajas, árboles de habilidades ¡y más contenido!",
		fr = "La version complète du jeu proposera une multitude de donjons, personnages jouables, bonus et arbres de compétences, ainsi que des tonnes d’autres contenus supplémentaires !",
		ja = "ゲーム本編では、 複数のダンジョン、 プレイアブルキャラクター、 パーク、 スキルツリーなどが追加されます！ ",
		ko = "정식 버전에는 더 많은 던전과 플레이 가능한 캐릭터, 특성, 스킬 트리 등 더 풍부한 콘텐츠가 수록될 예정입니다!",
		pl = "W pełnej wersji gry znajdziesz wiele lochów i grywalnych postaci, wzmocnienia, drzewka umiejętności i o wiele więcej zawartości!",
		ptBR = "A versão completa do jogo incluirá diversas masmorras, personagens jogáveis, vantagens, árvores de habilidade e muito mais conteúdo!",
		zhCN = "更多地城、 可玩角色、 特殊能力、 技能树等精彩内容， 尽在游戏完整版， 敬请期待！ "
	},
	credits_game_design = {
		de = "Spieldesign",
		en = "Гейм-дизайн",
		es = "Diseño del juego",
		fr = "Conception du jeu",
		ja = "ゲームデザイン",
		ko = "게임 디자인",
		pl = "Design gry",
		ptBR = "Design de jogo",
		zhCN = "游戏设计"
	},
	credits_story = {
		de = "Story",
		en = "Сюжет",
		es = "Historia",
		fr = "Scénario",
		ja = "ストーリー",
		ko = "스토리",
		pl = "Fabuła",
		ptBR = "História",
		zhCN = "剧 情"
	},
	credits_music = {
		de = "Musik",
		en = "Музыка",
		es = "Música",
		fr = "Musique",
		ja = "ミュージック",
		ko = "음악",
		pl = "Muzyka",
		ptBR = "Música",
		zhCN = "音 乐"
	},
	credits_sfx = {
		de = "Effekte",
		en = "Звуковые эффекты",
		es = "Efectos de sonido",
		fr = "Effets audio",
		ja = "SFX",
		ko = "효과음",
		pl = "Efekty dźwiękowe",
		ptBR = "Efeitos",
		zhCN = "音 效"
	},
	credits_visual_design = {
		de = "Gestaltung",
		en = "Визуальный дизайн",
		es = "Diseño visual",
		fr = "Conception visuelle",
		ja = "ビジュアルデザイン",
		ko = "시각 디자인",
		pl = "Projekt grafiki",
		ptBR = "Design visual",
		zhCN = "设觉设计"
	},
	credits_art = {
		de = "Grafik",
		en = "Арт",
		es = "Arte",
		fr = "Infographie",
		ja = "アート",
		ko = "아트",
		pl = "Grafika",
		ptBR = "Arte",
		zhCN = "美 术"
	},
	credits_colors = {
		de = "Farben",
		en = "Цвета",
		es = "Colores",
		fr = "Couleurs",
		ja = "カラー",
		ko = "컬러",
		pl = "Kolory",
		ptBR = "Cores",
		zhCN = "颜 色"
	},
	credits_tech_art = {
		de = "Tech-Art",
		en = "Тех-арт",
		es = "Arte técnico",
		fr = "Effets graphiques",
		ja = "テクノロジーアート",
		ko = "테크 아트",
		pl = "Techniczne aspekty grafiki",
		ptBR = "Artista Técnico",
		zhCN = "科技艺术"
	},
	credits_additional_effects = {
		de = "Zusätzliche Effekte",
		en = "Доп. эффекты",
		es = "Efectos adicionales",
		fr = "Effets additionnels",
		ja = "追加エフェクト",
		ko = "부가효과",
		pl = "Dodatkowe efekty",
		ptBR = "Efeitos adicionais",
		zhCN = "附加效果"
	},
	credits_voice_acting = {
		de = "Sprachausgabe",
		en = "Озвучка",
		es = "Doblaje",
		fr = "Doublage",
		ja = "ボイスアクティング",
		ko = "목소리 연기",
		pl = "Dubbing",
		ptBR = "Dublagem",
		zhCN = "配 音"
	},
	credits_special_thanks = {
		de = "Besonderen Dank an",
		en = "Особая благодарность",
		es = "Agradecimientos",
		fr = "Remerciements particuliers",
		ja = "スペシャルサンクス",
		ko = "Special thanks to",
		pl = "Specjalne podziękowania dla",
		ptBR = "Agradecimentos especiais",
		zhCN = "特别鸣谢"
	},
	credits_defold_team = {
		de = "und den Rest des Defold-Teams",
		en = "и остальной команде Defold",
		es = "Y al resto del equipo de Defold",
		fr = "et le reste de l’équipe Defold",
		ja = "残りのDefoldチームのメンバー",
		ko = "Defold 팀의 모든 팀원들",
		pl = "i reszty ekipy z Defold",
		ptBR = "e à toda a equipe da Defold.",
		zhCN = "以及Defold团队的其他成员"
	},
	credits_testers = {
		de = "Testende",
		en = "Тестировщики",
		es = "Testeo",
		fr = "Testeurs",
		ja = "テスター",
		ko = "테스터",
		pl = "Testerzy",
		ptBR = "Testadores",
		zhCN = "测试人员"
	},
	credits_community_localisation_contributors = {
		de = "Mitwirkende der Community-Lokalisierung",
		en = "Участники локализации от сообщества",
		es = "Colaboradores de la localización de la comunidad",
		fr = "Contributeurs de la localisation communautaire",
		ja = "コミュニティローカライズ協力者",
		ko = "커뮤니티 현지화 기여자",
		pl = "Współtwórcy lokalizacji społeczności",
		ptBR = "Contribuidores da localização da comunidade",
		zhCN = "社区本地化贡献者"
	},
	credits_community_localisation_contributors_monolight = {
		de = "MonoLight_연참",
		en = "MonoLight_연참",
		es = "MonoLight_연참",
		fr = "MonoLight_연참",
		ja = "MonoLight_연참",
		ko = "MonoLight_연참",
		pl = "MonoLight_연참",
		ptBR = "MonoLight_연참",
		zhCN = "MonoLight_연참"
	},
	daily_run = {
		de = "Täglicher Lauf",
		en = "Ежедневный забег",
		es = "Partida diaria",
		fr = "Défi quotidien",
		ja = "デイリーラン",
		ko = "일일 플레이",
		pl = "Rozgrywka dnia",
		ptBR = "Jogo diário",
		zhCN = "每日游戏"
	},
	daily_run_practice_mode = {
		de = "Täglicher Lauf (Übungsmodus)",
		en = "Ежедневный забег (тренировка)",
		es = "Partida diaria (práctica)",
		fr = "Défi quotidien (mode d’entraînement)",
		ja = "デイリーラン（練習モード）",
		ko = "일일 플레이 (연습 모드)",
		pl = "Rozgrywka dnia (tryb treningowy)",
		ptBR = "Jogo diário (Modo treino)",
		zhCN = "每日游戏（练习模式）"
	},
	daily_leaderboard = {
		de = "Tabelle",
		en = "Таблица лидеров",
		es = "Clasificación",
		fr = "Classement",
		ja = "ランキング",
		ko = "리더보드",
		pl = "Tablica wyników",
		ptBR = "Placares",
		zhCN = "排行榜"
	},
	daily_yesterdays_leaderboard = {
		de = "Tabelle von gestern",
		en = "Вчерашняя таблица лидеров",
		es = "Clasificación de ayer",
		fr = "Classement de la veille",
		ja = "昨日のランキング",
		ko = "어제 자 리더보드",
		pl = "Wczorajsza tablica wyników",
		ptBR = "Placares de ontem",
		zhCN = "昨日排行榜"
	},
	daily_score = {
		de = "Punkte",
		en = "Счёт",
		es = "Puntuación",
		fr = "Score",
		ja = "スコア",
		ko = "점수",
		pl = "Wynik",
		ptBR = "Pontuação",
		zhCN = "分数"
	},
	daily_ranking = {
		de = "Dein Punktestand",
		en = "Ваше место",
		es = "Tu puesto",
		fr = "Votre classement",
		ja = "自分の順位",
		ko = "순위",
		pl = "Twoje miejsce w rankingu",
		ptBR = "Sua posição",
		zhCN = "你的排名"
	},
	daily_first_counts = {
		de = "Nur dein erster Punktestand zählt",
		en = "Засчитывается только первый результат",
		es = "Solo cuenta tu primera puntuación.",
		fr = "Seul votre premier score compte",
		ja = "最初のスコアのみ反映されます",
		ko = "첫번째 기록만 인정됩니다",
		pl = "Liczy się tylko twój pierwszy wynik",
		ptBR = "Apenas a sua primeira pontuação contará",
		zhCN = "只记录每天第一次的分数"
	},
	roman_1 = {
		de = "I",
		en = "I",
		es = "I",
		fr = "I",
		ja = "I",
		ko = "I",
		pl = "I",
		ptBR = "I",
		zhCN = "I"
	},
	roman_2 = {
		de = "II",
		en = "II",
		es = "II",
		fr = "II",
		ja = "II",
		ko = "II",
		pl = "II",
		ptBR = "II",
		zhCN = "II"
	},
	roman_3 = {
		de = "III",
		en = "III",
		es = "III",
		fr = "III",
		ja = "III",
		ko = "III",
		pl = "III",
		ptBR = "III",
		zhCN = "III"
	},
	roman_4 = {
		de = "IV",
		en = "IV",
		es = "IV",
		fr = "IV",
		ja = "IV",
		ko = "IV",
		pl = "IV",
		ptBR = "IV",
		zhCN = "IV"
	},
	roman_5 = {
		de = "V",
		en = "V",
		es = "V",
		fr = "V",
		ja = "V",
		ko = "V",
		pl = "V",
		ptBR = "V",
		zhCN = "V"
	},
	roman_6 = {
		de = "VI",
		en = "VI",
		es = "VI",
		fr = "VI",
		ja = "VI",
		ko = "VI",
		pl = "VI",
		ptBR = "VI",
		zhCN = "VI"
	},
	roman_7 = {
		de = "VII",
		en = "VII",
		es = "VII",
		fr = "VII",
		ja = "VII",
		ko = "VII",
		pl = "VII",
		ptBR = "VII",
		zhCN = "VII"
	},
	roman_8 = {
		de = "VIII",
		en = "VIII",
		es = "VIII",
		fr = "VIII",
		ja = "VIII",
		ko = "VIII",
		pl = "VIII",
		ptBR = "VIII",
		zhCN = "VIII"
	},
	roman_9 = {
		de = "IX",
		en = "IX",
		es = "IX",
		fr = "IX",
		ja = "IX",
		ko = "IX",
		pl = "IX",
		ptBR = "IX",
		zhCN = "IX"
	},
	roman_10 = {
		de = "X",
		en = "X",
		es = "X",
		fr = "X",
		ja = "X",
		ko = "X",
		pl = "X",
		ptBR = "X",
		zhCN = "X"
	},
	roman_11 = {
		de = "XI",
		en = "XI",
		es = "XI",
		fr = "XI",
		ja = "XI",
		ko = "XI",
		pl = "XI",
		ptBR = "XI",
		zhCN = "XI"
	},
	roman_12 = {
		de = "XII",
		en = "XII",
		es = "XII",
		fr = "XII",
		ja = "XII",
		ko = "XII",
		pl = "XII",
		ptBR = "XII",
		zhCN = "XII"
	},
	threat_1 = {
		de = "Einfach",
		en = "Легко",
		es = "Fácil",
		fr = "Facile",
		ja = "余裕",
		ko = "쉬움",
		pl = "Banalny",
		ptBR = "Fácil",
		zhCN = "简单"
	},
	threat_2 = {
		de = "Unbedeutend",
		en = "Пустяковая",
		es = "Sencillo",
		fr = "Faisable",
		ja = "些末",
		ko = "간단함",
		pl = "Łatwy",
		ptBR = "Frívolo",
		zhCN = "琐碎"
	},
	threat_3 = {
		de = "Anspruchsvoll",
		en = "Тяжёлая",
		es = "Exigente",
		fr = "Difficile",
		ja = "困難",
		ko = "부담스러움",
		pl = "Wymagający",
		ptBR = "Exigente",
		zhCN = "严苛"
	},
	threat_4 = {
		de = "Unterdrückend",
		en = "Гнетущая",
		es = "Agobiante",
		fr = "Oppressant",
		ja = "苛酷",
		ko = "숨막힘",
		pl = "Wyczerpujący",
		ptBR = "Opressivo",
		zhCN = "压抑"
	},
	threat_5 = {
		de = "Bestrafend",
		en = "Карающая",
		es = "Martirizante",
		fr = "Châtiment",
		ja = "懲罰",
		ko = "가혹함",
		pl = "Przytłaczający",
		ptBR = "Punitivo",
		zhCN = "惩戒"
	},
	threat_6 = {
		de = "Zermürbend",
		en = "Изматывающая",
		es = "Agotador",
		fr = "Éprouvant",
		ja = "拷問",
		ko = "고통스러움",
		pl = "Druzgocący",
		ptBR = "Esgotante",
		zhCN = "折磨"
	},
	threat_7 = {
		de = "Rücksichtslos",
		en = "Безжалостная",
		es = "Implacable",
		fr = "Impitoyable",
		ja = "無情",
		ko = "무자비",
		pl = "Bezwzględny",
		ptBR = "Impiedoso",
		zhCN = "残暴"
	},
	threat_8 = {
		de = "Alptraum",
		en = "Кошмарная",
		es = "Aterrador",
		fr = "Cauchemar",
		ja = "悪夢",
		ko = "악몽",
		pl = "Koszmar",
		ptBR = "Pesadelo",
		zhCN = "噩梦"
	},
	threat_9 = {
		de = "Hölle",
		en = "Адская",
		es = "Infernal",
		fr = "Infernal",
		ja = "地獄",
		ko = "지옥",
		pl = "Piekło",
		ptBR = "Inferno",
		zhCN = "地狱"
	},
	threat_10 = {
		de = "Apokalypse",
		en = "Апокалипсис",
		es = "Apocalipsis",
		fr = "Apocalypse",
		ja = "終末",
		ko = "파멸",
		pl = "Apokalipsa",
		ptBR = "Apocalipse",
		zhCN = "天启"
	},
	threat_glitched = {
		de = "gL1tCh3d! >:)",
		en = "Сбой",
		es = "gL1tCh3d! >:)",
		fr = "gL1tCh3d! >:)",
		ja = "gL1tCh3d! >:)",
		ko = "gL1tCh3d! >:)",
		pl = "gL1tCh3d! >:)",
		ptBR = "gL1tCh3d! >:)",
		zhCN = "gL1tCh3d! >:)"
	},
	tutorial_this_is_you = {
		de = "Seid gegrüßt, Meister. Eine Skeletthorde steht bereit, um sämtliche Befehle zu befolgen. Führt uns in die Mitte dieses Dungeons, damit wir das niederträchtige Fleisch ausmerzen können.",
		en = "Приветствуем, мастер. Орда скелетов готова исполнить ваш приказ. Ведите нас к центру этого подземелья, чтобы мы очистили его от мерзкой плоти.",
		es = "Saludos, maestro. Una horda esquelética está lista para seguir tus órdenes. Guíanos hasta el centro de la mazmorra para que podamos eliminar la carne maligna que la habita.",
		fr = "Salutations, Maître. Une horde squelettique se tient prête à obéir à vos ordres. Guidez-nous au cœur de ce donjon afin que nous le purgions de la chair maudite qui hante ses couloirs.",
		ja = "ごきげんよう、 マスター。 \nガイコツ一団はいつでもあなた様の命令に従えますぞ。 どうか我らを\nこのダンジョンの中心へと導き、 邪悪な肉塊を一掃させてくださいませ。 ",
		ko = "어서 오십시오, 주인님. 해골 군단들이 명령을 기다리고 있습니다. 저희를 던전의 중앙으로 인도하여 주시어, 그곳에서 사악한 존재들을 몰아낼수 있도록 해주십시오.",
		pl = "Witaj, mój panie. Horda szkieletów czeka na twoje rozkazy. Zaprowadź nas na sam środek tego lochu, byśmy mogli oczyścić go z parszywego mięsa.",
		ptBR = "Saudações, Mestre. Uma horda esqueletal está prontinha para seguir o seu comando. Nos guie para o centro desta masmorra, para que a gente possa exterminar toda a carne perversa contida nela.",
		zhCN = "向你问好， 主人。 整个骷髅部队随时听候你的调遣。 带领我们前往这座地城的中心地带， 剿灭那群邪恶的肉体吧。 "
	},
	tutorial_minimap_introduction = {
		de = "Dies ist die Karte. Sie zeigt an, wo wir sind und wohin wir gehen müssen. Sollten wir uns verlaufen, hilft die Taste unten, um die Karte zu vergrößern.",
		en = "Это ваша карта. Она поможет понять, где вы находитесь и куда нужно идти. Если заблудитесь, нажмите кнопку ниже, чтобы развернуть карту.",
		es = "Este es tu mapa. Úsalo para identificar dónde te encuentras y adónde necesitas ir. Si te pierdes, pulsa el botón de abajo para ampliarlo.",
		fr = "Voici votre carte. Servez-vous-en pour savoir où vous vous trouvez ainsi que là où vous devez vous rendre. Si jamais vous vous perdez, il suffit d’appuyer sur la touche indiquée ci-dessous pour agrandir la carte.",
		ja = "こちらがマップです。 現在地や行き先を確かめるのにお使いください。 \n迷った時は、 下に表示されているボタンを押せばマップを広げられますぞ。 ",
		ko = "이건 지도입니다. 지도를 통해 현재 위치와 어디로 가야 하는지를 확인하십시오. 길을 잃으셨다면, 아래 표시된 버튼을 눌러 지도를 확장할 수 있습니다.",
		pl = "Oto twoja mapa. Używaj jej, by sprawdzać, gdzie jesteś i gdzie musisz iść. Jeśli się zgubisz, możesz nacisnąć przycisk pokazany poniżej, by ją rozwinąć.",
		ptBR = "Este é o seu mapa. Use-o para rastrear onde você está e onde você precisa ir. Se você se perder, você pode apertar o botão exibido abaixo para expandir o mapa.",
		zhCN = "这是地图， 可以追踪你当前所在的位置， 以及目的地的位置。 如果你迷路了， 就按下面这个键展开地图。 "
	},
	tutorial_close_minimap = {
		de = "Selbstverständlich ist sie jetzt noch nicht besonders hilfreich, da sie sich in Nebel hüllt. Die Karte kann mit einem Antippen der gleichen Taste wieder verkleinert werden.",
		en = "Сейчас от нее мало пользы, ведь почти все скрыто туманом. Свернуть мини-карту можно, нажав ту же кнопку еще раз.",
		es = "Ahora mismo no es muy útil porque hay niebla por todas partes. Minimízalo pulsando el mismo botón de nuevo.",
		fr = "Naturellement, elle n’est pas très utile pour l’instant, étant donné qu’elle est presque totalement recouverte de brouillard. Vous pouvez lui rendre sa taille initiale en appuyant à nouveau sur la même touche.",
		ja = "まあ今はほとんど霧で覆われておりますから、 さほど役に立ちませんがな。 もう一度同じボタンを押して、 マップを折りたたんでくださいませ。 ",
		ko = "물론, 당장은 별로 도움이 되진 않을 겁니다. 대부분이 안개속에 가려져 있으니 말이죠. 방금 누른 버튼을 한번 더 눌러 지도를 접을 수 있습니다.",
		pl = "W tej chwili nie będzie szczególnie przydatna, gdyż znaczna jej część pozostaje zakryta. Możesz ją schować, naciskając ponownie ten sam przycisk.",
		ptBR = "No momento, ele não é muito útil, claro, já que a sua maior parte está envolta em névoa. Você poderá ocultar o minimapa ao pressionar o mesmo botão novamente.",
		zhCN = "当然啦， 现在的地图还不太好用， 大部分内容都笼罩在雾里呢。 再次按下此键， 即可折叠小地图。 "
	},
	tutorial_move_around = {
		de = "Meister, Ihr seid ein mächtiger Zauberer. Ihr habt die Fähigkeit, die Welt zu durchschreiten, ohne einen Körper zu benötigen. Drückt diese Taste, um Euch zu bewegen.",
		en = "Мастер, вы могущественный чародей. Вы способны странствовать по миру и без тела. Нажмите эту кнопку, чтобы двигаться.",
		es = "Maestro, eres un hechicero poderoso, así que tienes la habilidad de avanzar por el mundo sin cuerpo. Pulsa este botón para moverte.",
		fr = "Maître ! Un puissant nécromancien tel que vous n’a pas besoin de corps pour traverser ce monde. Appuyez sur cette touche pour vous déplacer.",
		ja = "マスターはお強い魔術師ですから、 \n肉体を必要とせずとも世界を渡ることができるのです。 \n移動にはこのボタンをお使いください。 ",
		ko = "주인님, 당신은 매우 강력한 마법사이십니다. 실체가 없이도 세계를 횡단할 수 있는 능력을 갖고 계시죠. 버튼을 눌러 이동하십시오.",
		pl = "Mój panie, jesteś potężnym czarnoksiężnikiem. Jesteś w stanie przemierzać świat nawet bez ciała. Naciśnij ten przycisk, by się poruszać.",
		ptBR = "Mestre, você é um feiticeiro poderoso. Você tem a habilidade de atravessar o mundo sem a necessidade de utilizar um corpo. Pressione esse botão para se mover.",
		zhCN = "主人， 你是法力通天的强大巫师， 无需肉身就能跨越世界。 按此键移动。 "
	},
	tutorial_ability = {
		de = "Jeder Nekromant hat eine besondere Fähigkeit. Eure lässt Einheiten in der Nähe in <color=highlight>Raserei</color> <img=stack_icons:frenzy,icon_size/> verfallen\n\nLöst die Fähigkeit jetzt aus:",
		en = "У каждого некроманта есть особая способность. Ваша вводит ближайшие юниты в <color=highlight>безумие</color> <img=stack_icons:frenzy,icon_size/>\n\nАктивируйте способность сейчас:",
		es = "Cada nigromante tiene una habilidad especial: la tuya es la de provocar <color=highlight>frenesí</color> <img=stack_icons:frenzy,icon_size/> en las unidades cercanas.\n\nPrueba a activarla.",
		fr = "Chaque nécromancien dispose d’une compétence spéciale. La vôtre consiste à plonger les unités alliées à proximité dans un état de <color=highlight>Frénésie</color> temporaire <img=stack_icons:frenzy,icon_size/>.\n\nEssayez d’activer votre compétence :",
		ja = "ネクロマンサーには特殊アビリティがありましてな。 あなた様の場合は、 付近のユニットを<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/>状態にするアビリティです。 \n\n早速、 発動してみてください。 ",
		ko = "각각의 네크로맨서들은 특수한 능력을 갖고 있습니다. 주인님의 능력은 근처의 유닛을 <color=highlight>광란</color> <img=stack_icons:frenzy,icon_size/> 상태로 만드는 것입니다\n\n지금 바로 능력을 사용해 보십시오.",
		pl = "Każdy nekromanta ma jakąś specjalną umiejętność. Twoja to zdolność wprowadzania pobliskich jednostek w stan <color=highlight>szału</color> <img=stack_icons:frenzy,icon_size/>\n\nUżyj jej teraz:",
		ptBR = "Cada necromante tem uma habilidade especial. A sua é de fazer com que as unidades nas proximidades entrem em <color=highlight>Frenesi</color> <img=stack_icons:frenzy,icon_size/>\n\nAtive a habilidade agora:",
		zhCN = "每个亡灵法师都有一种特殊能力。 你的能力是让附近的单位陷入<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/>状态。 \n\n立刻发动该能力： "
	},
	tutorial_ability_not_ready = {
		de = "Meister, Ihr müsst eure Fähigkeit aufladen lassen! Wartet, bis der Kreis wieder aufgefüllt ist.",
		en = "Мастер, способности нужно время на перезарядку! Дождитесь, пока круг снова заполнится.",
		es = "Maestro, tienes que dejar que la habilidad se recargue. Espera a que el círculo se rellene por completo.",
		fr = "Maître, vous devez laisser à votre compétence le temps de se recharger ! Patientez jusqu’à ce que le cercle soit entièrement rempli.",
		ja = "マスター、 アビリティをチャージしなくては！ 円のゲージが満タンになるまで、 お待ちください。 ",
		ko = "능력을 재충전해야 합니다, 주인님! 원이 찰 때까지 기다려 주십시오.",
		pl = "Mój panie, musisz poczekać, aż twoja umiejętność ponownie się naładuje! Będzie gotowa, gdy okrąg się wypełni.",
		ptBR = "Mestre, você precisa permitir que a sua habilidade recarregue! Espere até que o ciclo seja reabastecido.",
		zhCN = "主人， 要使用能力， 必须先充能！ 请耐心等待圆圈重新填满。 "
	},
	tutorial_ability_ready_again = {
		de = "Eure Spezialfähigkeit ist erneut verfügbar. Setzt sie ein, wenn der richtige Zeitpunkt gekommen ist.",
		en = "Ваша особая способность снова готова. Используйте ее в подходящий момент.",
		es = "Tu habilidad especial vuelve a estar lista. Úsala cuando sea el momento.",
		fr = "Votre compétence spéciale est à nouveau prête à être utilisée. Servez-vous-en lorsque vous le jugez opportun !",
		ja = "特殊アビリティがまた使えるようになっておりますな。 タイミングを見計らって、 お使いください。 ",
		ko = "특수능력을 다시 사용할 수 있게 되었습니다. 시기적절하게 사용하십시오.",
		pl = "Twoja specjalna umiejętność znów jest gotowa. Użyj jej w odpowiednim momencie.",
		ptBR = "A sua habilidade especial está pronta mais uma vez. Use-a quando for o momento certo.",
		zhCN = "特殊能力已再度准备就绪。 寻找适当的时机， 使用能力吧。 "
	},
	tutorial_threat = {
		de = "Wenn sich die Sanduhr dreht, erhöht sich die <color=bad_red><shakeletters>Dungeon-Bedrohung</shakeletters></color>. Mit jeder Zunahme werden Eure Gegner stärker, widerstandsfähiger und zahlreicher.\n\n(Wenn Ihr möchtet, entfernt der <color=highlight><waveletters>Erkundungsmodus</waveletters></color> die Sanduhr. Stattdessen steigt die <color=bad_red>Dungeon-Bedrohung</color> auf jeder Ebene um einen festen Wert. Die Option ist in den Einstellungen verfügbar und gilt für neue Durchläufe.)",
		en = "Когда эти песочные часы переворачиваются, растет <color=bad_red><shakeletters>угроза подземелья</shakeletters></color>. С каждым повышением враги становятся сильнее, выносливее и многочисленнее.",
		es = "Cuando gire este reloj de arena, aumentará el nivel de <color=bad_red><shakeletters>amenaza de la mazmorra</shakeletters></color>. Con cada aumento, tus rivales se hacen más fuertes, más resistentes y más abundantes.\n\n(Si lo prefieres, el <color=highlight><waveletters>Modo de exploración</waveletters></color> elimina el reloj de arena. En su lugar, la <color=bad_red>amenaza de la mazmorra</color> aumenta en una cantidad fija en cada piso. La opción está disponible en Ajustes y se aplica a nuevas partidas.)",
		fr = "Chaque fois que ce sablier se retourne, le niveau de <color=bad_red><shakeletters>menace du donjon</shakeletters></color> augmente. À chaque augmentation, vos ennemis deviennent plus nombreux, plus forts et plus résistants.\n\n(Si vous préférez, le <color=highlight><waveletters>Mode Exploration</waveletters></color> supprime le sablier. À la place, la <color=bad_red>menace du donjon</color> augmente d’une valeur fixe à chaque étage. L’option est disponible dans les paramètres et s’applique aux nouvelles parties.)",
		ja = "こちらの砂時計が回転すると、 <color=bad_red><shakeletters>ダンジョンの脅威</shakeletters></color>が上昇します。 上昇するごとに、 敵は強さも耐久力も数も増していくのです。 \n\n（ご希望であれば、 <color=highlight><waveletters>探索モード</waveletters></color>では砂時計がなくなり、 代わりに各フロアごとに一定量の<color=bad_red>ダンジョンの脅威</color>が増加します。 このオプションは設定から選択でき、 新しいランに適用されます。 ）",
		ko = "모래시계가 회전하면, <color=bad_red><shakeletters>던전의 위험도</shakeletters></color>가 증가합니다. 위험도가 증가할때마다, 적의 힘과 회복력, 그리고 등장하는 수가 증가합니다.\n\n(원하신다면 <color=highlight><waveletters>탐험가 모드</waveletters></color>에서는 모래시계가 사라집니다. 대신 각 층마다 <color=bad_red>던전의 위험도</color>가 일정량 증가합니다. 이 옵션은 설정에서 선택할 수 있으며, 새로운 플레이에 적용됩니다.)",
		pl = "Gdy klepsydra się obraca, <color=bad_red><shakeletters>poziom zagrożenia</shakeletters></color> wzrasta. Za każdym razem, gdy to się dzieje, twoi wrogowie stają się silniejsi i wytrzymalsi, a ich liczba się zwiększa.\n\n(Jeśli wolisz, <color=highlight><waveletters>Tryb odkrywcy</waveletters></color> usuwa klepsydrę. Zamiast tego <color=bad_red>poziom zagrożenia</color> zwiększa się o stałą wartość na każdym poziomie. Opcja jest dostępna w ustawieniach i dotyczy nowych rozgrywek.)",
		ptBR = "Quando esta ampulheta se virar, a <color=bad_red><shakeletters>ameaça da masmorra</shakeletters></color> irá subir. Com cada aumento, os seus inimigos ficam mais fortes, subindo a resiliência e seus números.\n\n(Se preferir, o <color=highlight><waveletters>Modo de exploração</waveletters></color> remove a ampulheta. Em vez disso, a <color=bad_red>ameaça da masmorra</color> aumenta em uma quantidade fixa a cada andar. A opção está disponível nas Configurações e se aplica a novas partidas.)",
		zhCN = "沙漏倒转时， <color=bad_red><shakeletters>地城威胁值</shakeletters></color>上涨。 每次上涨， 敌方的力量、 耐力和数量都会增长。 \n\n（如果你愿意， <color=highlight><waveletters>探索模式</waveletters></color>会移除沙漏。 改为在每一层按固定数值增加<color=bad_red>地城威胁值</color>。 该选项可在设置中开启， 并仅适用于新一局游戏。 ）"
	},
	tutorial_xp_and_money = {
		de = "<color=highlight>Dukaten</color> <img=HUD:money_icon,icon_size/> werden zum Kauf und Neuwürfeln von <color=highlight>Truppen</color> verwendet.\n\n<color=bad_red>Korpuskel</color> <img=HUD:xp_icon,icon_size/> werden für den Kauf und das Neuwürfeln von <color=bad_red>Gegenständen</color> benutzt.",
		en = "<color=highlight>Дукаты</color> <img=HUD:money_icon,icon_size/> используются для покупки и обновления <color=highlight>бойцов отряда</color>.\n\n<color=bad_red>Корпускулы</color> <img=HUD:xp_icon,icon_size/> используются для покупки и обновления <color=bad_red>предметов</color>.",
		es = "Los <color=highlight>ducados</color> <img=HUD:money_icon,icon_size/> sirven para comprar y reintentar la selección de <color=highlight>miembros del pelotón</color>.\n\nLos <color=bad_red>corpúsculos</color> <img=HUD:xp_icon,icon_size/> sirven para hacer lo mismo con los <color=bad_red>objetos</color>.",
		fr = "Les <color=highlight>ducats</color> <img=HUD:money_icon,icon_size/> vous permettent d’acheter et de regénérer de nouveaux <color=highlight>membres d’escouade</color>.\n\nLes <color=bad_red>corpuscules</color> <img=HUD:xp_icon,icon_size/> permettent quant à eux d’acheter et de regénérer de nouveaux <color=bad_red>artefacts</color>.",
		ja = "<color=highlight>ダカット</color> <img=HUD:money_icon,icon_size/>は<color=highlight>部隊員</color>の購入とリロールに……\n\n<color=bad_red>血球</color> <img=HUD:xp_icon,icon_size/>は<color=bad_red>アイテム</color>の購入とリロールに使えますぞ。 ",
		ko = "<color=highlight>두카트</color> <img=HUD:money_icon,icon_size/>는 <color=highlight>분대 구성원</color>의 고용 및 목록 새로고침에 쓰입니다.\n\n<color=bad_red>혈괴</color> <img=HUD:xp_icon,icon_size/>는 <color=bad_red>아이템</color> 구매와 목록 새로고침에 쓰입니다.",
		pl = "<color=highlight>Dukaty</color> <img=HUD:money_icon,icon_size/> są używane, by kupować i ponownie losować <color=highlight>członków oddziału</color>.\n\n<color=bad_red>Krople krwi</color> <img=HUD:xp_icon,icon_size/> są używane, by kupować i ponownie losować <color=bad_red>przedmioty</color>.",
		ptBR = "Os <color=highlight>Ducados</color> <img=HUD:money_icon,icon_size/> são utilizados para a compra e revigoramento dos <color=highlight>membros da equipe</color>.\n\nOs <color=bad_red>Corpúsculos</color> <img=HUD:xp_icon,icon_size/> são utilizados para a compra e revigoramento de <color=bad_red>itens</color>.",
		zhCN = "<color=highlight>达卡金币</color> <img=HUD:money_icon,icon_size/>可用于购买、 刷新<color=highlight>战队队员</color>。 \n\n<color=bad_red>血细胞</color> <img=HUD:xp_icon,icon_size/>可用于购买、 刷新<color=bad_red>物品</color>。 "
	},
	tutorial_player_hit = {
		de = "Ihr wurdet getroffen! Freches Fleisch!\n\nGanz gleich. Wenn Ihr getroffen werdet, wird der Schaden zu gleichen Teilen auf Eure Diener aufgeteilt. Dieser Schaden umgeht jegliche ihrer Verteidigungen, also seid auf der Hut und lasst Eure Diener kämpfen.",
		en = "Вас ударили! Наглая плоть!\n\nНичего страшного. Когда вы получаете удар, урон равномерно распределяется между вашими приспешниками. Но этот урон игнорирует всю их защиту, так что будьте осторожны и позволяйте сражаться им.",
		es = "¡Te han atacado! ¡Carne insolente!\n\nNo importa. Cuando te atacan, el daño se distribuye entre tus secuaces. No obstante, el daño ignora todas sus defensas, así que ve con cuidado y deja que sean ellos quienes luchen.",
		fr = "Vous avez subi une attaque ! Chair insolente !\n\nMais peu importe. Lorsque vous êtes touché, les dégâts sont répartis de manière égale entre vos serviteurs. Cependant, ces dégâts ne tiennent pas compte de leurs défenses, alors déplacez-vous avec prudence et laissez vos serviteurs combattre à votre place !",
		ja = [[
攻撃を受けてしまわれましたか！ おのれ、 無礼者め！ 

さて、 気を取り直して…… 攻撃を受けた場合は、 ダメージが手下に均等に配分されます。 
ただし、 このダメージは防御力を完全に無視しますから、 
慎重に動きつつ、 戦わせてくださいませ。 ]],
		ko = "공격받으셨군요! 이런 무례한 생물 같으니!\n\n괜찮습니다. 주인님께서 공격받으시면, 모든 피해는 부대원들에게 골고루 분산됩니다. 하지만, 대미지는 부대원들의 방어를 뚫기 때문에, 부대원들을 잘 보살펴서 전투를 이어갈 수 있도록 해주십시오.",
		pl = "Zostałeś trafiony! Hańba temu bezczelnemu mięsu!\n\nNie ma to znaczenia. Gdy trafia cię wróg, obrażenia są równo rozprowadzane między twoich sługusów. Przebijają się one przez wszystkie ich zabezpieczenia, więc działaj ostrożnie i pozwól raczej im walczyć.",
		ptBR = "Você foi atingido! Carne insolente!\n\nNão importa. Quando você for atingido, o dano é distribuído igualmente entre os seus lacaios. Entretanto, este dano ignora todas as suas defesas, então ande com cuidado e deixe que os seus lacaios lutem em seu lugar.",
		zhCN = "你遭到攻击了！ 可恨的肉块， 真是太猖狂了！ \n\n不过没关系， 你被击中时， 伤害将平均分摊在你的随从身上。 要注意的是， 这类伤害无视他们的减伤能力。 最好还是小心行事， 上阵厮杀的事就留给随从吧。 "
	},
	tutorial_unit_killed = {
		de = "Eine Eurer Einheiten wurde besiegt! Eure Einheiten werden in der Reihenfolge wieder zum Leben erweckt, in der sie fielen, was unten links zu sehen ist. Die Zeitangabe zeigt, wie lang jede Einheit dafür benötigt.",
		en = "Один из ваших юнитов пал! Юниты будут возрождаться в том порядке, в котором погибли; это показано внизу слева. Таймер показывает, сколько времени осталось до возрождения каждого юнита.",
		es = "¡Han matado a una de tus unidades! Los secuaces reaparecerán en el orden en el que han muerto (indicado abajo a la izquierda). Verás un cronómetro que te indica cuánto tiempo tardará cada unidad en reaparecer.",
		fr = "Une de vos unités a été vaincue ! Vos unités réapparaîtront dans l’ordre dans lequel elles ont été éliminées, indiqué en bas à gauche de l’écran. Un chronomètre indique le délai précédent la réapparition de chaque unité.",
		ja = "ユニットの一人が倒されたようですな！ ユニットは、 左下に表示されている倒された順番でリスポーンします。 各ユニットのリスポーンまでにかかる時間も、 表示されております。 ",
		ko = "분대원 중 하나가 쓰러졌습니다! 분대원들은 쓰러진 순서대로 부활하며, 왼쪽 아래에서 순서를 확인할 수 있습니다. 시간은 부활까지 남은 시간을 의미합니다.",
		pl = "Jedna z twoich jednostek poległa! Jednostki odradzają się w takiej samej kolejności, w jakiej zginęły, ukazanej w lewym dolnym rogu. Pokazane jest też, jak długo każda jednostka się odradza.",
		ptBR = "Uma de suas unidades foi abatida! As suas unidades irão renascer na ordem em que foram mortas, podendo ser consultadas no canto inferior esquerdo. Um cronômetro exibirá o tempo necessário para que cada unidade renasça.",
		zhCN = "你麾下一个单位被杀死了！ 你的单位将按照死亡顺序依次复活， 如左下角所示。 旁边的倒计时代表着单位复活所需时间。 "
	},
	tutorial_unit_killed2 = {
		de = "Wenn <shakeletters>alle</shakeletters> Eurer Einheiten besiegt sind, verliert Ihr <color=bad_red>ein Leben</color> und alle Truppen werden sofort wiedererweckt. Die verbleibenden Leben werden hier angezeigt und der Balken markiert die gesamten Lebenspunkte Eurer Truppe.",
		en = "Если <shakeletters>все</shakeletters> ваши юниты будут повержены, вы <color=bad_red>потеряете одну жизнь</color>, а весь отряд мгновенно возродится. Здесь показано число оставшихся жизней, а полоска отображает общее здоровье вашего отряда.",
		es = "Si <shakeletters>todas</shakeletters> tus unidades mueren, <color=bad_red>pierdes una vida</color> y tu pelotón al completo reaparece de inmediato. Aquí puedes ver tus vidas restantes y la barra muestra la salud de tu pelotón.",
		fr = "Si <shakeletters>toutes</shakeletters> vos unités sont vaincues, vous <color=bad_red>perdrez une vie</color> et votre escouade sera instantanément régénérée au complet. Vos vies restantes sont indiquées ici et la jauge indique le total de points de vie (PV) de votre escouade.",
		ja = "ユニットが<shakeletters>全員</shakeletters>倒されてしまった場合は、 \n<color=bad_red>ライフを1つ失い</color>、 部隊全体が瞬時にリスポーンします。 \n残りのライフはこちらでカウントされております。 ゲージが示しているのは部隊の合計HPですぞ。 ",
		ko = "만약 <shakeletters>모든</shakeletters> 유닛이 쓰러지면, 주인님은 <color=bad_red>생명력을 잃게 되며</color> 즉시 모든 부대원들이 부활합니다. 주인님의 남은 생명은 여기에 표시됩니다. 게이지는 부대원들의 전체 체력을 의미합니다.",
		pl = "Jeśli <shakeletters>wszystkie</shakeletters> twoje jednostki zostaną pokonane, <color=bad_red>stracisz życie</color>, a twój oddział natychmiast się odrodzi. Twoje pozostałe życia widać tutaj, a pasek pokazuje łączne zdrowie twojego oddziału.",
		ptBR = "Se <shakeletters>todas</shakeletters> as suas unidades forem derrotadas, você <color=bad_red>perderá uma vida</color> e a sua equipe completa será revivida instantaneamente. As suas vidas restantes serão numeradas aqui e a barra exibe a saúde total de sua equipe.",
		zhCN = "如果<shakeletters>全军覆没</shakeletters>， 你<color=bad_red>失去1条生命</color>， 整个战队立即复活。 这里的数字是你剩余的生命数量， 横条则表示战队的总生命值。 "
	},
	tutorial_squad_killed = {
		de = "<shakeletters><color=bad_red>Katastrophe!</color></shakeletters>! All eure Truppen wurden ausgelöscht. Es ist aber noch nicht alles verloren, denn für das Leben, das Ihr nun aufgegeben habt, wurden sie augenblicklich wiedererweckt. <color=bad_red>Wenn Ihr alle Leben verliert, wird dieser Lauf beendet.</color>",
		en = "<shakeletters><color=bad_red>Катастрофа!</color></shakeletters> Ваш отряд полностью уничтожен. Но не все потеряно: ценой одной жизни он мгновенно возродился. <color=bad_red>Потеряете все жизни - забег закончится.</color>",
		es = "<shakeletters><color=bad_red>¡Qué desastre!</color></shakeletters> Tu pelotón ha muerto... Pero no todo está perdido, porque renuncias a una de tus vidas a cambio de recuperar a tu pelotón al instante. <color=bad_red>Si pierdes todas las vidas, terminará la partida.</color>",
		fr = "<shakeletters><color=bad_red>Catastrophe !</color></shakeletters> La totalité de votre escouade a été éliminée ! Mais tout n’est pas perdu, car en échange de la vie que vous avez sacrifiée, votre escouade a été instantanément régénérée. <color=bad_red>Prudence toutefois, car perdre toutes vos vies marquera la fin de la partie !</color>",
		ja = "<shakeletters><color=bad_red>なんてこったい</color></shakeletters>！ 部隊が全滅してしまいましたな。 ですがまだ安心ですぞ。 ライフを失う代わりに、 部隊が瞬時にリスポーンしますから。 <color=bad_red>ライフを完全に失えば、 そこで終了です</color>。 ",
		ko = "<shakeletters><color=bad_red>큰일입니다!</color></shakeletters>! 부대원 모두가 전멸했습니다. 주인님의 목숨을 대가로, 전멸한 모든 부대원들이 즉시 부활했으므로, 완전히 끝난건 아닙니다. <color=bad_red>주인님의 목숨을 전부 잃는 순간 여정도 끝이 납니다.</color>",
		pl = "<shakeletters><color=bad_red>Katastrofa!</color></shakeletters>! Cały twój oddział został wybity. Ale jeszcze nie wszystko stracone, gdyż w zamian za jedno twoje życie został wskrzeszony. <color=bad_red>Jeśli stracisz wszystkie życia, to będzie koniec tego podejścia.</color>",
		ptBR = "<shakeletters><color=bad_red>Mas que catástrofe!</color></shakeletters>! Toda a sua equipe foi varrida do mapa. Mas nem tudo foi perdido, já que, em troca da vida que você abriu mão, toda a sua equipe foi revivida instantaneamente. <color=bad_red>Perca todas as suas vidas e a sua partida acabará.</color>",
		zhCN = "<shakeletters><color=bad_red>大事不好！ </color></shakeletters>你的战队全军覆没了。 幸好希望尚存。 你付出1条生命， 换取战队立即复活。 <color=bad_red>你失去所有生命时， 本局游戏结束。 </color>"
	},
	tutorial_difficulties = {
		de = [[
Wusstet Ihr, dass sich der <shakeletters>Schwierigkeitsgrad</shakeletters> im Einstellungsmenü ändern lässt? <color=highlight>Änderungen gelten nur für neue Läufe.</color>

... <shakeletters>Nein, Meister!</shakeletters> Ich würde es niemals wagen, Eure Fähigkeiten anzuzweifeln! Ihr könnt die Schwierigkeit auch <color=bad_red>erhöhen</color>!

Ihr könnt einstellen, wie <color=highlight>schnell</color> die <color=bad_red>Sanduhr</color> sich dreht oder einen separaten Modus ausprobieren, in dem die <color=bad_red>Sanduhr</color> sich nur beim Fortschreiten im Dungeon bewegt.]],
		en = [[
Did you know you can change the <shakeletters>difficulty</shakeletters> in the settings menu? <color=highlight>Changes only apply to new runs.</color>

...<shakeletters>No, Master!</shakeletters> I would not dare suggest anything about your abilities! You can <color=bad_red>increase</color> the difficulty too!

You can also modify how <color=highlight>fast</color> the <color=bad_red>hourglass</color> turns, or try a separate game mode where the <color=bad_red>hourglass</color> only turns as you progress through the dungeon.]],
		es = [[
¿Sabías que puedes cambiar la <shakeletters>dificultad</shakeletters> en el menú de ajustes? <color=highlight>Los cambios solo se aplican en las partidas nuevas.</color>

...<shakeletters>¡No, jamás!</shakeletters> Nunca osaría insinuar nada sobre tus habilidades... De hecho, también puedes <color=bad_red>aumentar</color> la dificultad.

Además, puedes cambiar la <color=highlight>velocidad</color> a la que avanza el <color=bad_red>reloj de arena</color> o, incluso, probar otro modo de juego donde el <color=bad_red>reloj de arena</color> solo gira cuando progresas por la mazmorra.]],
		fr = [[
Saviez-vous que vous pouvez réduire la <shakeletters>difficulté</shakeletters> dans le menu des paramètres ? <color=highlight>Les changements ne s’appliquent qu’aux nouvelles parties.</color>

<shakeletters>…N-Non, Maître ! Jamais n’oserais-je insinuer quoi que ce soit sur vos capacités ! Il va de soi que vous pouvez également <color=bad_red>augmenter</color> la difficulté !

Vous pouvez également modifier la <color=highlight>vitesse</color> à laquelle le <color=bad_red>sablier</color> se retourne, ou encore essayer un mode de jeu spécial dans lequel le <color=bad_red>sablier</color> ne se retourne qu’à mesure que vous progressez dans le donjon.]],
		ja = [[
設定メニューで<shakeletters>難易度</shakeletters>を変更できるのはご存知でしょうか？ 
<color=highlight>変更した場合は、 ランをやり直さねばなりませんぞ。 </color>

……<shakeletters>いえ、 違うんです！ </shakeletters>
あなた様のお力について、 とやかく言うつもりはありません！ 
難易度を<color=bad_red>上げる</color>こともできますぞ！ 

<color=bad_red>砂時計</color>の回転<color=highlight>速度</color>を調整したり、 ダンジョンを進んだときしか
<color=bad_red>砂時計</color>が回転しない別のモードも試せます。 ]],
		ko = [[
설정 메뉴에서 <shakeletters>난이도</shakeletters>를 변경할 수 있다는 것을 알고 계십니까? <color=highlight>변경 사항은 새 게임에 적용됩니다.</color>

...<shakeletters>아닙니다, 주인님!</shakeletters> 제가 감히 무슨 말을 하겠습니까! 난이도를 <color=bad_red>높일</color> 수도 있습니다!

또한 <color=bad_red>모래시계</color>가 얼마나 <color=highlight>빠르게</color> 돌아갈지도 조정할 수 있으며, 던전을 진행할 때만 <color=bad_red>모래시계</color>가 작동하는 별도의 게임 모드를 플레이하실 수 있습니다.]],
		pl = [[
Czy wiesz, że możesz zmienić <shakeletters>poziom trudności</shakeletters> w menu ustawień? <color=highlight>Zmiany obowiązują tylko w nowych podejściach.</color>

…Nie, mój panie! Nie śmiałbym sugerować, że twoje umiejętności są niewystarczające! Poziom trudności możesz też <color=bad_red>zwiększyć</color>!

Można również zmodyfikować to, jak <color=highlight>szybko</color> obraca się <color=bad_red>klepsydra</color> lub wypróbować tryb gry, w którym <color=bad_red>klepsydra</color> obraca się tylko wtedy, gdy przechodzisz przez kolejne lochy.]],
		ptBR = [[
Você sabia que pode alterar a <shakeletters>dificuldade</shakeletters> no menu de configurações? <color=highlight>As mudanças só se aplicam a novas partidas.</color>

…<shakeletters>Não, Mestre!</shakeletters> Eu jamais insinuaria nada sobre suas habilidades! Você também pode <color=bad_red>aumentar</color> a dificuldade!

Você também poderá modificar o quão <color=highlight>rápido</color> a <color=bad_red>ampulheta</color> irá girar ou experimentar um modo de jogo separado, onde a <color=bad_red>ampulheta</color> só gira conforme você progride através da masmorra.]],
		zhCN = "你知道吗？ 在设置菜单中可以更改<shakeletters>难度</shakeletters>。 <color=highlight>更改仅适用于新一局游戏。 </color>\n\n……不不不， 主人， 我绝没有看不起你的意思！ 你也可以<color=bad_red>提高</color>难度嘛！ "
	},
	tutorial_gift_intro = {
		de = "Ihr habt Beute gefunden! Diese Gegenstände kommen in unterschiedlichen Seltenheitsgraden vor: <color=tier1>gewöhnlich</color>, <color=tier2>selten</color> und <color=tier3>legendär</color>. Sie verleihen Vorteile, die Eure Truppen auf verschiedenste Weise verstärken.",
		en = "Вы нашли добычу! Эти предметы бывают разной редкости: от <color=tier1>обычных</color> до <color=tier2>редких</color> и <color=tier3>легендарных</color>. Они дают эффекты, по-разному усиливающие ваш отряд.",
		es = "¡Has encontrado un botín! Estos objetos tienen distintas rarezas, desde <color=tier1>común</color> hasta <color=tier2>rara</color> y <color=tier3>legendaria</color>, y te ofrecen beneficios que fortalecen a tu pelotón de formas diferentes.",
		fr = "Vous avez trouvé un article de butin ! Ces objets présentent un niveau de rareté spécifique pouvant être <color=tier1>commun</color>, <color=tier2>rare</color> ou <color=tier3>légendaire</color>. Ils confèrent divers avantages permettant de renforcer votre escouade de différentes façons.",
		ja = [[
戦利品を見つけましたか！ 
このようなアイテムにはレア度が決まっていましてな……
<color=tier1>コモン</color>から<color=tier2>レア</color>、 <color=tier3>レジェンダリー</color>まであるのです。 
さまざまな形で部隊を強化できるでしょう。 ]],
		ko = "전리품을 발견하셨군요! 아이템은 <color=tier1>일반</color>에서 <color=tier2>희귀</color> 그리고 <color=tier3>전설</color>, 총 3가지의 등급을 가지고 있습니다. 아이템은 부대원들에게 여러가지 방법으로 이로운 효과를 제공합니다.",
		pl = "Znalazłeś łup! Łupy mogą być różnej rzadkości, od <color=tier1>pospolitej</color> po <color=tier2>rzadką</color> i <color=tier3>legendarną</color>. Pozwalają ci na różne sposoby wzmacniać twój oddział.",
		ptBR = "Você encontrou um saque! Estes itens vêm em raridades diferentes - desde <color=tier1>comuns</color> até <color=tier2>raros</color> e <color=tier3>lendários</color>. Eles fornecem benefícios que fortalecem a sua equipe em diversas formas.",
		zhCN = "找到一件战利品！ 物品的稀有度各有不同， 下至<color=tier1>普通</color>， \n上至<color=tier2>稀有</color>和<color=tier3>传说</color>， 能以各种形式提供增益效果， 提升战队的战斗力。 "
	},
	tutorial_gift_reroll = {
		de = "Ihr könnt Korpuskel<img=HUD:xp_icon,icon_size/> ausgeben, um die Auswahl neu zu würfeln.",
		en = "Вы можете потратить корпускулы<img=HUD:xp_icon,icon_size/>, чтобы обновить свою добычу.",
		es = "Puedes gastar corpúsculos <img=HUD:xp_icon,icon_size/> para reintentar la selección de regalo.",
		fr = "Vous pouvez utiliser des corpuscules <img=HUD:xp_icon,icon_size/> pour générer un nouveau présent.",
		ja = "内容は血球<img=HUD:xp_icon,icon_size/>を使えばリロールできます。 ",
		ko = "혈괴<img=HUD:xp_icon,icon_size/>를 사용해 아이템 목록을 갱신할 수 있습니다.",
		pl = "Możesz wydawać krople krwi <img=HUD:xp_icon,icon_size/>, by ponownie wylosować otrzymany dar.",
		ptBR = "Você pode gastar corpúsculos<img=HUD:xp_icon,icon_size/> para revigorar o seu presente.",
		zhCN = "你可以支付血细胞<img=HUD:xp_icon,icon_size/>刷新物品。 "
	},
	tutorial_gift_reject = {
		de = "Ihr könnt einen Gegenstand ablehnen, und stattdessen Korpuskel <img=HUD:xp_icon,icon_size/> erhalten.",
		en = "Вы можете отказаться от предмета и вместо него получить немного корпускул<img=HUD:xp_icon,icon_size/>.",
		es = "Puedes rechazar un objeto y obtener corpúsculos <img=HUD:xp_icon,icon_size/> en su lugar.",
		fr = "Vous pouvez également choisir de rejeter un artefact et recevoir des corpuscules<img=HUD:xp_icon,icon_size/> à la place.",
		ja = "拒否して代わりに血球<img=HUD:xp_icon,icon_size/>を受け取ることもできますぞ。 ",
		ko = "물론 아이템을 거절하고 대신 약간의 혈괴<img=HUD:xp_icon,icon_size/>를 받을수도 있습니다.",
		pl = "Możesz odrzucić przedmiot i zamiast niego otrzymać parę kropli krwi <img=HUD:xp_icon,icon_size/>.",
		ptBR = "Você pode recusar um item e receber no lugar alguns corpúsculos<img=HUD:xp_icon,icon_size/>.",
		zhCN = "也可以拒绝物品， 换取一定量的血细胞<img=HUD:xp_icon,icon_size/>。 "
	},
	tutorial_shop_intro = {
		de = "Dies ist ein Gespenster-Verkäufer. Er akzeptiert Korpuskel<img=HUD:xp_icon,icon_size/> im Austausch gegen wertvolle Gegenstände.",
		en = "Это призрачный торговец. Он принимает корпускулы<img=HUD:xp_icon,icon_size/> в обмен на ценные предметы.",
		es = "Esta es una tienda espectral. Acepta corpúsculos <img=HUD:xp_icon,icon_size/> a cambio de valiosos objetos.",
		fr = "Ceci est un marchand spectral. Il échangera vos corpuscules <img=HUD:xp_icon,icon_size/> contre de précieux artefacts.",
		ja = "そちらは亡霊の商人ですな。 血球<img=HUD:xp_icon,icon_size/>を貴重なアイテムと交換してくれるでしょう。 ",
		ko = "망령 상인입니다. 망령 상인은 혈괴<img=HUD:xp_icon,icon_size/>를 받고 유용한 아이템들을 판매합니다.",
		pl = "To widmowy kupiec. W zamian za krople krwi <img=HUD:xp_icon,icon_size/> może ci zaoferować cenne przedmioty.",
		ptBR = "Este é um vendedor espectro. Ele aceitará os corpúsculos<img=HUD:xp_icon,icon_size/> na troca de itens valiosos.",
		zhCN = "这是幽魂商人。 你可以支付血细胞<img=HUD:xp_icon,icon_size/>， 购买能派上用场的物品。 "
	},
	tutorial_shop_reroll_offer = {
		de = "Ihr könnt jederzeit das Angebot neu würfeln, aber denkt an die Kosten.",
		en = "Вы можете обновить ассортимент в любой момент, но помните, что за это придется заплатить.",
		es = "Puedes reintentar la selección de objetos cuando quieras, pero recuerda que tiene un coste.",
		fr = "Vous pouvez regénérer les objets qu’il propose autant de fois que vous le souhaitez, mais n’oubliez pas que cette opération à un coût...",
		ja = "品ぞろえはいつでもリロールできますが、 \nコストがかかりますのでご注意ください。 ",
		ko = "언제든지 상품 목록을 갱신하실 수 있지만, 비용이 든다는 사실을 명심하십시오.",
		pl = "Możesz w dowolnym momencie przelosować asortyment, ale pamiętaj, że to kosztuje.",
		ptBR = "Você poderá revigorar o que está sendo ofertado a qualquer momento, mas lembre-se de que cada revigoramento tem um preço.",
		zhCN = "你随时可以刷新商店提供的商品， 但别忘了， 刷新需要付出代价。 "
	},
	tutorial_shop_more_info = {
		de = "Einige Eigenschaften von Gegenständen erfordern möglicherweise mehr Informationen.\n\nDrückt die angezeigte Taste, um Erklärungen zu jedem Merkmal zu erhalten.",
		en = "Некоторые свойства предметов требуют дополнительных пояснений.\n\nНажмите показанную кнопку, чтобы увидеть описание каждого свойства.",
		es = "Quizá necesites más información sobre las propiedades de algunos objetos.\n\nPulsa el botón que se indica para ver explicaciones de cada rasgo.",
		fr = "Il se peut que les propriétés de certains artefacts requièrent un complément d’informations.\n\nAppuyez sur la touche indiquée pour afficher une série d’explications pour chaque trait d’artefact.",
		ja = "アイテムの特性によっては、 追加の情報が必要になることもあります。 \n\n表示されているボタンを押すと、 それぞれの特性の説明を見れますぞ。 ",
		ko = "몇몇 아이템들은 추가적인 정보를 요구합니다.\n\n화면에 나타나는 버튼을 눌러 각 아이템 속성에 대한 설명을 확인하십시오.",
		pl = "Niektóre właściwości przedmiotów mogą wymagać dodatkowych wyjaśnień.\n\nNaciśnij pokazany przycisk, by zobaczyć wyjaśnienia wszystkich cech przedmiotu.",
		ptBR = "Algumas propriedades de item poderão precisar de informações adicionais.\n\nPressione o botão exibido para ver as explicações de cada característica do item.",
		zhCN = "若要了解部分物品的属性， 可能需要查看详情信息。 \n\n按下所示按键， 查看每件物品特性的详细说明。 "
	},
	tutorial_portal = {
		de = "Dieses Portal führt tiefer in den Dungeon hinein. Es gibt kein Zurück, also vergewissert Euch, dass Ihr alles habt, was Ihr von der aktuellen Ebene benötigt, bevor Ihr weitergeht.",
		en = "Этот портал ведет глубже в подземелье. Обратного пути не будет, так что перед переходом убедитесь, что взяли с текущего этажа все необходимое.",
		es = "Este portal lleva a otra planta de la mazmorra. No puedes volver atrás, así que asegúrate de recoger todo lo que necesitas en esta antes de atravesarlo.",
		fr = "Ce portail mène à un étage inférieur du donjon. Il est impossible de faire marche arrière après l’avoir emprunté, alors assurez-vous d’avoir récupéré ce dont vous avez besoin à l’étage en cours avant de continuer.",
		ja = "こちらのポータルは、 ダンジョンの奥へと続いております。 \n後戻りはできませんので、 先に進む前に今のフロアで\nやり残したことがないか、 確かめてくださいませ。 ",
		ko = "이 포탈은 던전의 더 깊은 곳으로 이어집니다. 한번 들어가시면 되돌아올 수 없으니, 앞으로 나아가기전에 현재 층에서 모든 일을 다 완료했는지 확인해 주십시오.",
		pl = "Portal prowadzi dalej w głąb lochu. Nie będzie odwrotu, więc zanim pójdziesz dalej, upewnij się, że na tym piętrze nie ma już nic, czego potrzebujesz.",
		ptBR = "Este portal conduz para as profundezas da masmorra. Como não tem como voltar, é melhor garantir que você pegou tudo aquilo necessário do andar atual antes de continuar.",
		zhCN = "该传送门通往地城更深处， 一旦进入便无法回头。 动身之前， 请先确保你已完成当前楼层的探索。 "
	},
	tutorial_recruit_intro = {
		de = "Hier stellt Ihr Eure Horde zusammen. Gebt Dukaten <img=HUD:money_icon,icon_size/> aus, um weitere Einheiten zu rekrutieren.",
		en = "Здесь вы собираете свою орду. Тратьте дукаты <img=HUD:money_icon,icon_size/>, чтобы нанимать дополнительные отряды.",
		es = "Aquí es donde creas tu pelotón. Gasta ducados <img=HUD:money_icon,icon_size/> para reclutar más unidades.",
		fr = "C’est ici que vous donnez forme à votre horde. Utilisez vos ducats <img=HUD:money_icon,icon_size/> pour recruter de nouvelles unités !",
		ja = "この画面から、 編成を決められます。 ダカット<img=HUD:money_icon,icon_size/>を消費すれば、 ユニットを追加で雇用できますぞ。 ",
		ko = "군단을 구성하는 곳입니다. 두카트<img=HUD:money_icon,icon_size/>를 사용해 추가로 유닛을 고용하십시오.",
		pl = "Tutaj zbudujesz swoją hordę. Wydawaj dukaty <img=HUD:money_icon,icon_size/>, by rekrutować dodatkowe jednostki.",
		ptBR = "Aqui é onde você construirá a sua horda. Gaste ducados <img=HUD:money_icon,icon_size/> para recrutar unidades adicionais.",
		zhCN = "在该界面组建部队。 支付达卡金币<img=HUD:money_icon,icon_size/>招募额外的单位。 "
	},
	tutorial_recruit_show_your_squad = {
		de = "Eure aktuelle Truppe wird hier angezeigt.",
		en = "Здесь показан ваш текущий отряд.",
		es = "Aquí se muestra tu pelotón actual.",
		fr = "Votre escouade actuelle est affichée ici.",
		ja = "今の部隊はこちらになります。 ",
		ko = "현재 분대원들은 여기에 나타납니다.",
		pl = "Tutaj wyświetlony jest twój oddział.",
		ptBR = "A sua equipe atual é exibida aqui.",
		zhCN = "当前战队情况在此处显示。 "
	},
	tutorial_recruit_your_options = {
		de = "Dies ist die Auswahl, die zum Kauf bereitsteht.",
		en = "Здесь представлены доступные для покупки варианты.",
		es = "Estas son las opciones disponibles para comprar.",
		fr = "Ceci sont les options disponibles à l’achat.",
		ja = "購入するユニットは、 こちらから選べます。 ",
		ko = "현재 고용 가능한 유닛들입니다.",
		pl = "To jednostki, które możesz kupić.",
		ptBR = "Estas são as opções disponíveis para compra.",
		zhCN = "这里是可供招募的单位选项。 "
	},
	tutorial_recruit_reroll = {
		de = "Ihr könnt eure Auswahl jederzeit neu würfeln.",
		en = "Вы можете обновить варианты в любой момент.",
		es = "Puedes reintentar tu selección de opciones cuando quieras.",
		fr = "Vous pouvez regénérer vos options autant de fois que vous le souhaitez.",
		ja = "選択肢はいつでもリロールしてくださいませ。 ",
		ko = "언제든지 유닛 목록을 갱신하실 수 있습니다.",
		pl = "W dowolnym momencie możesz przelosować opcje do wyboru.",
		ptBR = "Você pode revigorar as suas opções quando quiser.",
		zhCN = "单位选项随时可以刷新。 "
	},
	tutorial_recruit_invest = {
		de = "Wenn Eure Auswahl zu wünschen übrig lässt... Könnt Ihr in die Verbesserung Eurer Rekruten investieren, wodurch Zugang zu stärkeren Einheiten freigeschaltet wird.",
		en = "Если предложенные варианты вас не впечатляют... Вы можете вложиться в улучшение пула найма, чтобы получить доступ к более сильным бойцам.",
		es = "Si no te gustan estas opciones, puedes invertir en mejorar tu selección de reclutamiento, lo cual te dará acceso a unidades más fuertes.",
		fr = "Si les options qui vous sont proposées ne vous conviennent pas, vous pouvez choisir d’investir dans l’amélioration de votre population de recrutement, ce qui vous donnera accès à des unités plus puissantes.",
		ja = "出てくる選択肢がお気に召さなければ…… 投資してラインナップを改善することで、 さらに強いユニットを選べるようになります。 ",
		ko = "만약 유닛 목록이 마음에 들지 않으시다면... 투자를 통해 고용 유닛 풀을 개선하실 수 있습니다. 이렇게 하면 더 강한 유닛을 고용하실 수 있게 됩니다.",
		pl = "Jeśli dostępne opcje nie robią na tobie wrażenia... Możesz zainwestować w ulepszenie puli, co da ci dostęp do silniejszych jednostek.",
		ptBR = "Se você não estiver impressionado com suas opções... Você poderá investir em aprimorar a sua fila de recrutamento, concedendo a você o acesso às opções de unidades mais fortes.",
		zhCN = "如果你对结果不满意…… 投入资金、 升级招募池， 即可获取更强大的可招募单位。 "
	},
	tutorial_recruit_interest = {
		de = "Sobald Ihr mit Eurer Horde zufrieden seid, ist es Zeit weiterzuziehen. Nicht ausgegebene Dukaten <img=HUD:money_icon,icon_size/> generieren Zinsen.",
		en = "Когда вы будете довольны своей ордой, пора двигаться дальше. Непотраченные дукаты <img=HUD:money_icon,icon_size/> приносят проценты.",
		es = "Una vez que te parezca bien el pelotón que tienes, hay que seguir adelante. Los ducados <img=HUD:money_icon,icon_size/> que no gastes generarán intereses.",
		fr = "Une fois que votre horde vous satisfait, il est temps de continuer. Vos ducats non dépensés <img=HUD:money_icon,icon_size/> généreront des intérêts.",
		ja = "満足していただければ、 先に進みましょう。 使わなかったダカット<img=HUD:money_icon,icon_size/>には利益がつきますぞ。 ",
		ko = "군단 구성을 완료하셨으면 이제 출발하실 시간입니다. 사용하지 않은 두카트 <img=HUD:money_icon,icon_size/>에는 이자가 쌓입니다.",
		pl = "Gdy twoja horda będzie cię satysfakcjonować, czas przejść dalej. Niewydane dukaty <img=HUD:money_icon,icon_size/> będą generować odsetki.",
		ptBR = "Assim que você estiver satisfeito com a sua horda, é hora de seguir em frente. Os ducados <img=HUD:money_icon,icon_size/> que não forem gastos gerarão créditos.",
		zhCN = "确定部队阵容之后， 就该继续进军了。 未使用的达卡金币<img=HUD:money_icon,icon_size/>将产生利息。 "
	},
	tutorial_recruit_no_more_units = {
		de = "Immer daran denken, die Kaufoptionen können bei Bedarf aufgestockt werden.",
		en = "Помните: если захотите, вы всегда можете пополнить список доступных вариантов.",
		es = "Recuerda que puedes reabastecer las opciones de compra si quieres.",
		fr = "N’oubliez pas que vous pouvez réapprovisionner vos options d’achat si vous le désirez.",
		ja = "ご所望でしたら、 ユニットの選択肢を補充してくださいませ。 ",
		ko = "원하신다면 상품 목록을 갱신하실 수 있다는 점을 명심하십시오.",
		pl = "Pamiętaj, jeśli chcesz, możesz odnowić dostępne opcje.",
		ptBR = "Lembre-se de que você poderá reabastecer as suas opções de compra, se assim desejar.",
		zhCN = "记住， 如果你还想征兵， 可以在此补充招募选项。 "
	},
	tutorial_recruit_merge = {
		de = "Drei rekrutierte Einheiten desselben Typs fusionieren zu einer stärkeren Einheit. Die meisten Einheitentypen fusionieren bis zu einer dritten Stufe.",
		en = "Если нанять три отряда одного типа, они объединятся в более сильный. Большинство типов можно улучшить до третьего ранга.",
		es = "Si reclutas 3 unidades del mismo tipo, se combinan para crear una unidad más fuerte. La mayoría de los tipos pueden crear un tercer rango.",
		fr = "Recruter trois unités du même type les fusionne en une unité plus puissante. La plupart des types d’unités peuvent fusionner jusqu’à trois niveaux.",
		ja = "同じタイプのユニットを3体雇用すると、 さらに強力なユニットに\n進化しますぞ。 ほとんどのタイプは3段階まで進化します。 ",
		ko = "동일한 타입의 유닛 3명을 고용하면 더욱 강력한 유닛으로 진화합니다. 대부분의 유닛들은 3개의 티어로 합칠 수 있습니다.",
		pl = "Zrekrutowanie trzech jednostek tego samego typu sprawia, że łączą się one w jedną, potężniejszą jednostkę. Większość jednostek może łączyć się aż do osiągnięcia trzeciego poziomu.",
		ptBR = "Recrutar três unidades do mesmo tipo fará com que elas sejam fundidas em uma unidade mais poderosa. A maioria dos tipos de unidade são fundidas em um terceiro nível.",
		zhCN = "招募3个同类型单位， 即可融合成更强大的单位。 多数单位可升至第3级。 "
	},
	tutorial_recruit_top_tier = {
		de = "Herzlichen Glückwunsch, Ihr habt den höchsten Rang für diese Einheit erreicht. Ihr könnt weitere Einheiten dieses Typs rekrutieren, aber der Preis ist jetzt gestiegen.",
		en = "Поздравляем, этот тип бойца достиг высшего ранга. Вы можете нанимать его и дальше, но теперь цена выросла.",
		es = "¡Enhorabuena! Has alcanzado el rango más alto para esta unidad. Puedes seguir reclutando unidades, pero el precio será más alto.",
		fr = "Félicitations, vous avez atteint le niveau maximal pour cette unité. Vous pouvez continuer de recruter d’autres unités de ce type, mais sachez que leur prix a désormais augmenté.",
		ja = "おめでとうございます！ このユニットのティアが最大まで上がりましたな。 このタイプをさらに雇用するのは自由ですが、 価格は上がってしまいます。 ",
		ko = "축하 드립니다, 해당 유닛이 최고 티어에 도달했습니다. 해당 타입의 유닛을 추가로 고용할 수 있으나, 비용이 증가합니다.",
		pl = "Gratulacje, to najwyższy możliwy poziom tej jednostki. Możesz zrekrutować więcej jednostek tego typu, ale ich cena będzie teraz wyższa.",
		ptBR = "Parabéns, você atingiu o nível máximo desta unidade. Você poderá recrutar mais deste tipo, só que agora o seu preço foi aumentado.",
		zhCN = "恭喜！ 该单位已达到最高级。 今后可以继续招募该兵种， 但售价提高。 "
	},
	tutorial_recruit_set_bonus = {
		de = "Jede Einheit hat mindestens eine <color=highlight>Klassenmarke</color>. Versucht drei verschiedene Einheiten des höchsten Rangs zu erhalten, um einen bestimmten Bonus freizuschalten.\n\nZum Beispiel: <color=highlight>Bollwerk</color>, <color=highlight>Grobian</color>, und <color=highlight>Pikenier</color> sind alle Teil der <color=VANGUARD1>Vorhut</color>-Klasse. Wenn Ihr eine hochrangige Einheit von jeder von diesen besitzt, schaltet Ihr den <waveletters>Eid des Schlächters</waveletters> frei.",
		en = "У каждого бойца есть как минимум один <color=highlight>классовый тег</color>. Попробуйте собрать трех разных бойцов высшего ранга одного класса, чтобы получить бонус набора.\n\nНапример, <color=highlight>Лучник</color>, <color=highlight>Мужлан</color> и <color=highlight>Пикинер</color> относятся к классу <color=VANGUARD1>Авангард</color>. Если у вас будет боец высшего ранга каждого из них, вы откроете <waveletters>Клятву мясника</waveletters>.",
		es = "Todas las unidades tienen, al menos, una <color=highlight>etiqueta de clase</color>. Intenta obtener tres unidades del rango más alto de la misma clase y podrás desbloquear una bonificación.\n\nPor ejemplo, el <color=highlight>arquero</color>, el <color=highlight>patán</color> y el <color=highlight>piquero</color> son de clase <color=VANGUARD1>vanguardia</color>. Si tienes una unidad del rango más alto de cada una, desbloquearás el <waveletters>juramento del carnicero</waveletters>.",
		fr = "Chaque unité dispose au moins d’un <color=highlight>attribut de classe</color>. Essayez d’obtenir trois unités de niveau maximal différentes mais de la même classe pour débloquer un bonus d’ensemble.\n\nPar exemple, l’<color=highlight>Archer</color>, le <color=highlight>Sabreur</color> et le <color=highlight>Lancier</color> appartiennent tous à la classe <color=VANGUARD1>Avant-garde</color>. Si vous réussissez à obtenir une unité de niveau maximal de chacun d’entre eux, vous débloquerez le <waveletters>Serment du Boucher</waveletters>.",
		ja = [[
ユニットには、 1つ以上の<color=highlight>クラスタグ</color>が付いております。 
セットボーナスをアンロックするために、 同じクラスで
ティアを最大まで上げたユニットを3種類用意してみてください。 

例えば、 <color=highlight>防護兵</color>、 <color=highlight>暴漢</color>、 <color=highlight>槍兵</color>はどれも<color=VANGUARD1>先鋒</color>のクラスを持っています。 それぞれに最大ティアのユニットが1体いれば、 <waveletters>虐殺者の誓い</waveletters>をアンロックできますぞ。 ]],
		ko = "모든 유닛은 최소 한개의 <color=highlight>클래스 태그</color>를 갖고 있습니다. 동일 클래스 안에서 서로 다른 3개의 최고 티어 유닛을 모으면 세트 보너스 효과를 누릴 수 있습니다.\n\n예를 들어 <color=highlight>궁수</color>, <color=highlight>졸병</color>, 그리고 <color=highlight>창병</color>은 전부 <color=VANGUARD1>뱅가드</color> 클래스에 속해 있습니다. 세가지 유닛이 전부 최고 티어에 도달하면, <waveletters>도살자의 맹세</waveletters> 보너스를 획득합니다.",
		pl = "Każda jednostka ma co najmniej jeden <color=highlight>tag klasy</color>. Spróbuj zdobyć trzy różne jednostki najwyższego poziomu z tej samej klasy, by odblokować bonus za zestaw.\n\nPrzykładowo, <color=highlight>bastion</color>, <color=highlight>kmiotek</color> i <color=highlight>włócznik</color> należą do klasy <color=VANGUARD1>przednia straż</color>. Posiadanie tych jednostek na najwyższym poziomie odblokuje <waveletters>Przysięgę Rzeźnika</waveletters>.",
		ptBR = "Cada classe tem pelo menos uma <color=highlight>marcação de classe</color>. Tente conseguir três diferentes unidades de nível máximo da mesma classe para obter uma chance de desbloquear um conjunto bônus.\n\nPor exemplo, o <color=highlight>Baluarte</color>, o <color=highlight>Camponês</color> e o <color=highlight>Lanceiro</color> são todos da classe <color=VANGUARD1>Vanguarda</color>. Se você tiver uma unidade em nível máximo de cada um deles, você desbloqueará o <waveletters>Juramento do Açougueiro</waveletters>.",
		zhCN = "每种单位至少有1个<color=highlight>职业标签</color>。 集齐职业相同的3个顶级兵种， 可解锁组合加成。 比方说， <color=highlight>弓兵</color>、 <color=highlight>暴民</color>和<color=highlight>枪兵</color>同属于<color=VANGUARD1>先锋</color>职业。 如果你同时拥有上述顶级兵种， 将解锁<waveletters>屠夫之誓</waveletters>。 "
	},
	tutorial_recruit_squad_full = {
		de = "Eure Truppe ist voll. Ihr könnt einen Platz freimachen, indem ihr einen bestehenden Einheitentyp auflöst. Ihr erhaltet <waveletters>einige</waveletters> der ausgegebenen Dukaten <img=HUD:money_icon,icon_size/> zurück.",
		en = "Ваш отряд заполнен. Вы можете освободить место, распустив один из уже нанятых типов бойцов. Взамен вы получите обратно <waveletters>часть</waveletters> потраченных дукатов <img=HUD:money_icon,icon_size/>.",
		es = "Tu pelotón está lleno. Puedes desmantelar un tipo de unidad ya existente para liberar un hueco y, a cambio, recibirás <waveletters>parte</waveletters> de los ducados <img=HUD:money_icon,icon_size/> gastados.",
		fr = "Votre escouade est au complet ! Vous pouvez libérer un emplacement d’escouade en vous débarrassant d’un type d’unité existant. En échange, vous recevrez <waveletters>une partie</waveletters> des ducats <img=HUD:money_icon,icon_size/> ayant servi à les acheter.",
		ja = "部隊が満員になったようですな。 どれかのユニットタイプを解散させれば、 枠が空きますぞ。 その代わり、 ダカット<img=HUD:money_icon,icon_size/>が<waveletters>一部</waveletters>返ってくるでしょう。 ",
		ko = "분대원이 만원 상태입니다. 현재 보유중인 유닛 타입을 해체해서 빈 자리를 만들 수 있습니다. 대가로 사용한 두카트 <img=HUD:money_icon,icon_size/>의 <waveletters>일부</waveletters>를 되돌려 받게 됩니다.",
		pl = "Twój oddział jest pełny. Możesz zwolnić w nim miejsce, rozwiązując istniejącą jednostkę. Otrzymasz wtedy <waveletters>część</waveletters> wydanych na nią wcześniej dukatów <img=HUD:money_icon,icon_size/>.",
		ptBR = "A sua equipe está cheia. Você pode liberar um espaço de esquadrão ao dispensar um tipo de unidade existente. Você receberá uma <waveletters>parte</waveletters> dos ducados <img=HUD:money_icon,icon_size/> gastados de volta.",
		zhCN = "战队满员了。 你可以遣散现有单位， 为战队腾出空位。 遣散后， 用在该单位身上的<waveletters>一部分</waveletters>达卡金币<img=HUD:money_icon,icon_size/>将返还给你。 "
	},
	tutorial_recruit_squad_insufficient = {
		de = "Ihr habt die Rekrutierung mit vielen nicht ausgegebenen Dukaten <img=HUD:money_icon,icon_size/> verlassen. Das ist eine berechtigte Strategie, wenn Ihr sparen wollt, aber wisset, dass es gefährlich sein kann, nicht mächtig genug zu sein.",
		en = "Вы завершили набор, оставив много дукатов <img=HUD:money_icon,icon_size/> неиспользованными. Если хотите накопить, это разумная стратегия, но помните: недоукомплектованный отряд всегда рискует.",
		es = "Has abandonado la pantalla de reclutamiento con muchos ducados <img=HUD:money_icon,icon_size/> sin gastar. Es una estrategia válida si lo que quieres es ahorrar, pero corres el riesgo de tener un pelotón demasiado débil.",
		fr = "Vous avez terminé la phase de recrutement avec un grand nombre de ducats <img=HUD:money_icon,icon_size/> non dépensés. Une stratégie valide si vous souhaitez réaliser des économies, mais sachez qu’explorer un donjon sans force de frappe conséquente présente des risques importants !",
		ja = "まだダカット<img=HUD:money_icon,icon_size/>がたくさん残っているではありませんか。 \n貯蓄しておきたいならそれも手ですが、 \n戦力不足になる恐れがあることをお忘れなきよう。 ",
		ko = "두카트 <img=HUD:money_icon,icon_size/>를 쓰지 않은채 유닛을 많이 남겨놓으셨습니다. 절약을 하고자 하신다면 올바른 선택이지만, 전력이 약화될 위험도 있음을 명심하십시오.",
		pl = "Zakończyłeś rekrutację, wciąż mając wiele niewydanych dukatów <img=HUD:money_icon,icon_size/>. Jeśli pragniesz zebrać więcej pieniędzy, jest to rozsądna strategia, ale pamiętaj, że jest ryzyko, że twój oddział będzie za słaby.",
		ptBR = "Você saiu do recrutamento com muitos ducados <img=HUD:money_icon,icon_size/> não utilizados. É uma estratégia válida se você deseja economizar, mas saiba que existe o risco de ficar com o poder baixo.",
		zhCN = "招募结束了， 你手头还剩下不少达卡金币<img=HUD:money_icon,icon_size/>。 控制支出也是攒钱的好办法， 但别忘了， 寡不敌众。 "
	},
	tutorial_to_me = {
		de = "Wenn Ihr merkt, dass es Eurem Trupp an Disziplin mangelt und er sich zu weit entfernt, könnt Ihr ihm befehlen, sich bei Euch zu versammeln. Drückt und haltet diese Taste:",
		en = "Если вашему отряду не хватает дисциплины и он расходится слишком далеко, вы можете приказать всем собраться возле вас. Нажмите и удерживайте эту кнопку:",
		es = "Si crees que a tu pelotón le falta disciplina y se aleja demasiado, puedes reunirlo manteniendo pulsado este botón.",
		fr = "Si vous trouvez que votre escouade manque de discipline et s’éloigne trop de vous, vous pouvez lui donner l’ordre de vous rallier. Pour ce faire, maintenez cette touche appuyée :",
		ja = "部隊に統制がなくなったり、 離れすぎてしまった時は、 \nマスターのもとに集結させられます。 \nこのボタンを長押ししてくださいませ。 ",
		ko = "분대원들이 질서를 잃고 길을 헤매고 있다면, 분대원들에게 집합 명령을 내리실 수도 있습니다. 다음 버튼을 길게 누르십시오.",
		pl = "Jeśli uważasz, że twój oddział nie wykazuje się dyscypliną i wędruje za daleko, możesz rozkazać jednostkom, by się zebrały. Przytrzymaj ten przycisk:",
		ptBR = "Se você achar que a sua equipe está com a disciplina em falta e se afastam muito de sua posição, você pode ordenar para que eles se agrupem em você. Pressione e segure este botão:",
		zhCN = "如果战队军纪涣散、 一盘散沙， 你可以命令他们向你集结。 长按此键： "
	},
	tutorial_oath_acquired = {
		de = "Ihr habt Euren ersten Eid erworben! Wenn Ihr den höchsten Rang einer bestimmten Einheit erreicht, zählt sie für das Sammeln von Eiden. Dies sind die Klassenmarken, die zu diesem Eid beigetragen haben.",
		en = "Вы получили свою первую клятву! Когда определенный тип бойца достигает высшего ранга, он начинает учитываться для сбора набора клятвы. Вот классовые теги, которые внесли вклад в эту клятву.",
		es = "¡Has obtenido tu primer juramento! Cuando alcanzas el rango más alto de alguna unidad, cuenta para la colección de juramentos. Estas son las etiquetas de clase que han contribuido a este juramento.",
		fr = "Vous avez obtenu votre premier Serment ! Atteindre le niveau maximal pour un type d’unité spécifique compte pour compléter l’ensemble d’un Serment. Voici les attributs de classe qui ont contribué à ce Serment.",
		ja = "初めて誓いを手に入れましたか！ 特定のユニットタイプで\nティアを最大まで上げると、 誓いのセットにカウントされるのです。 \nこちらにあるものが、 この誓いに必要なクラスタグですな。 ",
		ko = "첫번째 맹세를 획득하셨습니다! 특정 유닛 타입에서 최고 티어에 도달하면 맹세 세트 컬렉션을 획득합니다. 이 맹세를 획득하는 데에 다음 클래스들이 기여했습니다.",
		pl = "Zdobywasz pierwszą Przysięgę! Osiągnięcie najwyższego poziomu jednostki danego typu jest krokiem do osiągnięcia bonusu za zestaw Przysięgi. Oto tagi klas, które są powiązane z tą przysięgą.",
		ptBR = "Você adquiriu o seu primeiro Juramento! Atingir o nível máximo do tipo de certa unidade contará positivamente para a coleção de conjunto de Juramento. Estas são as marcações de classes que contribuíram para este Juramento.",
		zhCN = "你已取得第一个誓言！ 将特定兵种升至顶级， 即可满足誓言组合条件。 这些是该誓言所需的职业标签。 "
	},
	tutorial_oaths_stay = {
		de = "Wusstet Ihr schon? Ihr behaltet den Eid, auch wenn Ihr die Einheiten auflöst, die zu ihm beigetragen haben.",
		en = "Знаете ли вы? Клятва остается с вами, даже если вы распустите бойцов, которые помогли ее получить. ",
		es = "¿Sabías que puedes quedarte con el juramento aunque desmanteles las unidades que han contribuido a conseguirlo?",
		fr = "Le saviez-vous ? Vous conservez le Serment même si vous vous séparez des unités ayant contribué à l’obtenir. ",
		ja = "ご存知でしょうか？ 誓いを手に入れてから、 \n必要だったユニットを解散させても、 誓いは手元に残りますぞ。 ",
		ko = "알고 계셨습니까? 맹세를 획득하는데 기여한 유닛들을 해체하더라도 맹세는 유지됩니다.",
		pl = "Ciekawostka: zachowujesz Przysięgę nawet jeśli rozwiążesz jednostkę z nią powiązaną.",
		ptBR = "Você sabia? Você mantém o Juramento, mesmo que você dispense as unidades que contribuíram para a sua aquisição. ",
		zhCN = "你知道吗？ 获得誓言后， 即使你遣散誓言对应的单位， 效果依然存在。 "
	},
	tutorial_more_info = {
		de = "Denkt daran, dass Ihr jederzeit eine Fülle von Informationen einsehen könnt, indem Ihr diese Taste drückt:",
		en = "Помните, что в любой момент можно открыть подробную информацию, нажав эту кнопку:",
		es = "Recuerda que puedes ver más información cuando quieras pulsando este botón:",
		fr = "N’oubliez pas que vous pouvez consulter une véritable mine d’informations à tout moment en appuyant sur cette touche :",
		ja = "このボタンを押せば、 いつでも豊富な情報を見れますぞ。 ",
		ko = "다음 버튼을 눌러 언제든지 다양한 정보들을 확인하실 수 있음을 잊지 마십시오.",
		pl = "Pamiętaj, że w dowolnym momencie możesz zasięgnąć do skarbnicy informacji, naciskając ten przycisk:",
		ptBR = "Lembre-se de que você pode inspecionar uma riqueza de informações a qualquer momento ao pressionar este botão:",
		zhCN = "别忘了， 你随时可以按下此键， 查看详情信息： "
	},
	tutorial_more_info_context = {
		de = "Die Informationen ändern sich je nach Kontext. Beim Beurteilen eines Gegenstands oder von potenziellen Rekruten erklärt dieser Bildschirm die relevanten Werte und Eigenschaften.",
		en = "Содержимое меняется в зависимости от контекста. Когда вы изучаете предмет или возможного новобранца, этот экран покажет нужные характеристики и свойства.",
		es = "La información cambia según el contexto. Al evaluar un objeto o una unidad que puedes reclutar, esta pantalla explicará sus estadísticas y características más relevantes.",
		fr = "Les informations changent en fonction du contexte. Lors de l’évaluation d’un artefact ou d’un futur recrutement, cet écran affichera les statistiques et caractéristiques pertinentes.",
		ja = "情報は状況によって変わります。 \nアイテムや新たなユニットを評価する際は、 \nこの画面で関連するステータスや特徴の説明が見られるのです。 ",
		ko = "정보는 상황에 따라 달라집니다. 아이템이나 잠재적 모집 유닛을 평가할 때 이 화면에서 관련된 능력치와 특성을 확인할 수 있습니다.",
		pl = "Informacje zmieniają się w zależności od kontekstu. Gdy będziesz się przyglądać przedmiotowi lub potencjalnemu rekrutowi, wyświetlone zostaną jego atrybuty i cechy.",
		ptBR = "A informação muda conforme o contexto. Quando avaliar um item ou possível recruta, esta tela explicará os atributos e características relevantes.",
		zhCN = "详情信息会根据情况而改变。 查看物品或可招募单位时， 此界面将展示与之相关的属性和特性说明。 "
	},
	tutorial_more_info_squad = {
		de = "Ihr könnt diese Taste drücken, um die aktuellen Werte aller Eurer Einheiten einzusehen.",
		en = "Нажмите эту кнопку, чтобы посмотреть текущие характеристики всех ваших бойцов.",
		es = "Puedes pulsar este botón para inspeccionar las estadísticas actuales de todas tus unidades.",
		fr = "Appuyez sur ce bouton pour consulter les statistiques actuelles de toutes vos unités.",
		ja = "このボタンを押すと、 \n全ユニットの現在のステータスを確認できますぞ。 ",
		ko = "이 버튼을 누르면 모든 유닛의 현재 능력치를 확인할 수 있습니다.",
		pl = "Naciśnij ten przycisk, aby sprawdzić bieżące atrybuty wszystkich swoich jednostek.",
		ptBR = "Você poderá pressionar este botão para ver os atributos atuais de todas as suas unidades.",
		zhCN = "你可以按下此键， 查看你所有单位的当前属性。 "
	},
	tutorial_reminder_rally = {
		de = "Denkt daran, dass Ihr die Fähigkeit habt, eigene Einheiten um Euch zu sammeln. Das ist oft ein sehr hilfreiches taktisches Werkzeug.\n\nDrücken und halten:",
		en = "Помните, что вы можете собрать своих бойцов возле себя. Это часто бывает очень сильным тактическим приемом.\n\nНажмите и удерживайте:",
		es = "Recuerda que puedes reunir a tus unidades. Esto puede ser una elección estratégica importante.\n\nPulsa y mantén:",
		fr = "N’oubliez pas que vous avez la capacité de rallier vos unités à vous ! Cela peut souvent se révéler un outil tactique très puissant...\n\nPour ce faire, maintenez :",
		ja = [[
あなた様は、 ユニットを自分のもとに集結させるアビリティをお持ちです。 
これは戦略的な行動として、 汎用性が高いですぞ。 

このボタンを長押ししてくださいませ。 ]],
		ko = "주인님께선 병력을 주변으로 집결시킬 수 있는 능력을 갖추고 계심을 명심하십시오. 그 능력은 아주 강력한 전술로 작용하기도 합니다.\n\n버튼을 길게 눌러보십시오.",
		pl = "Pamiętaj, że możesz przywołać do siebie swoje jednostki. Umiejętność ta jest bardzo strategicznie użyteczna.\n\nPrzytrzymaj:",
		ptBR = "Lembre-se de que você tem a habilidade de agrupar as suas unidades em você. Muitas vezes, isso é considerado é uma ferramenta tática muito poderosa.\n\nPressione e segure:",
		zhCN = "别忘了， 你可以把全体单位集结到身边。 这一能力具有很高的战术价值。 \n\n长按： "
	},
	tutorial_reminder_ability = {
		de = "Meister – denkt daran, Eure Spezialfähigkeit zu benutzen.\n\nDrückt:",
		en = "Мастер, не забывайте использовать свою особую способность.\n\nНажмите:",
		es = "Recuerda usar tu habilidad especial.\n\nPulsa:",
		fr = "Maître, n’oubliez pas d’utiliser votre capacité spéciale !\n\nPour ce faire, appuyez sur :",
		ja = "マスター、 特殊アビリティを使うのをお忘れなきよう。 \n\nこちらを押すのですぞ。 ",
		ko = "버튼을 길게 눌러 특수 능력을 발동할 수 있습니다, 주인님.\n\n버튼을 눌러보십시오.",
		pl = "Mój panie - pamiętaj, by używać swojej specjalnej umiejętności.\n\nNaciśnij:",
		ptBR = "Mestre - lembre-se de usar sua habilidade especial.\n\nPressione:",
		zhCN = "主人， 记得使用特殊能力。 \n\n按下： "
	},
	more_info_heading = {
		de = "Mehr Infos:",
		en = "Подробнее:",
		es = "Más información:",
		fr = "Plus d’infos :",
		ja = "詳細情報： ",
		ko = "상세 정보:",
		pl = "Więcej informacji:",
		ptBR = "Mais informação:",
		zhCN = "详情信息： "
	},
	squad_composition = {
		de = "Truppenzusammensetzung",
		en = "Состав отряда",
		es = "Composición del pelotón",
		fr = "Composition de l’escouade",
		ja = "部隊構成",
		ko = "분대 구성",
		pl = "Skład oddziału",
		ptBR = "Composição da equipe",
		zhCN = "战队阵容"
	},
	stats = {
		de = "Statistiken",
		en = "Характеристики",
		es = "Estadísticas",
		fr = "Stats",
		ja = "ステータス",
		ko = "스탯",
		pl = "Atrybuty",
		ptBR = "Estatísticas",
		zhCN = "属性"
	},
	unique_stats = {
		de = "Einzigartige Statistiken",
		en = "Уникальные характеристики",
		es = "Estadísticas únicas",
		fr = "Stats spéciales",
		ja = "固有ステータス",
		ko = "특수 스탯",
		pl = "Unikatowe atrybuty",
		ptBR = "Estatísticas únicas",
		zhCN = "特殊属性"
	},
	set_bonus_for = {
		de = "Set-Bonus für:",
		en = "Бонус набора для:",
		es = "Establecer bonificación para",
		fr = "Bonus d’ensemble pour :",
		ja = "セットボーナスに必要： ",
		ko = "세트 보너스:",
		pl = "Bonus za zestaw dla:",
		ptBR = "Bônus de conjunto por:",
		zhCN = "组合加成： "
	},
	oath_acquired = {
		de = "Eid angenommen",
		en = "Клятва получена",
		es = "Juramento adquirido",
		fr = "Serment acquis",
		ja = "誓い入手",
		ko = "획득한 맹세",
		pl = "Zdobyto Przysięgę",
		ptBR = "Juramento adquirido",
		zhCN = "已获得誓言"
	},
	change_shop_mode_to = {
		de = "Laden-Modus ändern:",
		en = "Сменить режим магазина на:",
		es = "Cambiar modo de tienda a",
		fr = "Modifier le mode d’achat en :",
		ja = "ショップモードを変更： ",
		ko = "상점 모드 변경",
		pl = "Zmień tryb sklepu na:",
		ptBR = "Alterar modo de compra para:",
		zhCN = "更改商店模式为： "
	},
	squad_upgrade_squad = {
		de = "Trupp",
		en = "Отряд",
		es = "Pelotón",
		fr = "Escouade",
		ja = "部隊",
		ko = "분대",
		pl = "Oddział",
		ptBR = "Equipe",
		zhCN = "战队"
	},
	squad_upgrade_reroll_options = {
		de = "Auswahl neu würfeln",
		en = "Обновить варианты",
		es = "Reintentar",
		fr = "Options de regénération",
		ja = "選択肢リロール",
		ko = "갱신 옵션",
		pl = "Opcje przelosowania",
		ptBR = "Opções de revigoramento",
		zhCN = "刷新招募选项"
	},
	squad_upgrade_reroll_description = {
		de = "Würfele eine neue Auswahl. Die Chance, dass eine bestimmte Einheit erscheint, wird durch den Rekrutierungsrang bestimmt.",
		en = "Обновить список вариантов. Шанс появления определенного бойца зависит от вашего ранга найма.",
		es = "Prueba a ver más opciones. La probabilidad de que aparezca una unidad específica se basa en tu rango de reclutamiento.",
		fr = "Propose un nouvel ensemble d’unités. La probabilité d’apparition d’un certain type d’unité est déterminé par votre niveau de recrutement.",
		ja = "新しい選択肢に入れ替わります。 特定のユニットが出現する確率は、 雇用ランクによって決まります。 ",
		ko = "새로운 선택지로 갱신합니다. 특정 유닛 타입이 등장할 확률은 주인님님의 고용 랭크에 따라 결정됩니다.",
		pl = "Możliwość wylosowania nowych opcji. Szansa na pojawienie się danej jednostki określona jest przez twój poziom rekrutacji.",
		ptBR = "Obtenha um novo conjunto de opções. A chance para uma unidade aparecer é determinada pelo seu ranque de recrutamento.",
		zhCN = "刷新招募选项。 特定单位的出现几率， 取决于你招募池的等级。 "
	},
	squad_upgrade_upgrade_rank = {
		de = "Rekrutierungsrang erhöhen",
		en = "Повысить ранг найма",
		es = "Mejorar rango de reclutamiento",
		fr = "Améliorer le niveau de recrutement",
		ja = "雇用ランクアップグレード",
		ko = "고용 랭크 업그레이드",
		pl = "Zwiększ poziom rekrutacji",
		ptBR = "Aprimorar ranque de recrutamento",
		zhCN = "升级招募"
	},
	squad_upgrade_upgrade_rank_description = {
		de = "Wenn du den Rekrutierungsrang erhöhst, erhöht sich die Chance, seltene Einheitentypen zu finden.",
		en = "Повышение ранга найма увеличивает шанс появления редких типов бойцов.",
		es = "Al mejorar tu rango de reclutamiento, aumenta la probabilidad de encontrar tipos de unidades raros.",
		fr = "Améliorer le niveau de recrutement augmente la probabilité de vous voir proposer des types d’unités plus rares.",
		ja = "雇用ランクをアップグレードすると、 珍しいユニットタイプを見つける確率が上がります。 ",
		ko = "고용 랭크 업그레이드는 희귀 유닛 타입이 등장할 확률을 올려줍니다.",
		pl = "Zwiększenie poziomu rekrutacji zwiększa szansę na otrzymanie rzadkich jednostek.",
		ptBR = "Aprimorar o ranque de recrutamento aumenta a chance de encontrar tipos de unidades raras.",
		zhCN = "升级招募， 可提升稀有兵种的出现率。 "
	},
	squad_upgrade_rarities = {
		de = "SELTENHEITEN",
		en = "РЕДКОСТЬ",
		es = "RAREZAS",
		fr = "RARETÉS",
		ja = "レア度",
		ko = "희귀도",
		pl = "RZADKOŚĆ",
		ptBR = "RARIDADES",
		zhCN = "稀有度"
	},
	squad_upgrade_rarity1 = {
		de = "Gemeiner",
		en = "Простолюдин",
		es = "Plebeyo",
		fr = "Roturier",
		ja = "庶民",
		ko = "일반",
		pl = "Pospólstwo",
		ptBR = "Plebeu",
		zhCN = "普通"
	},
	squad_upgrade_rarity2 = {
		de = "Profi",
		en = "Профессионал",
		es = "Profesional",
		fr = "Professionnel",
		ja = "本職",
		ko = "프로",
		pl = "Profesjonalista",
		ptBR = "Profissional",
		zhCN = "专家"
	},
	squad_upgrade_rarity3 = {
		de = "Elite",
		en = "Элита",
		es = "Élite",
		fr = "Élite",
		ja = "精鋭",
		ko = "엘리트",
		pl = "Elita",
		ptBR = "Elite",
		zhCN = "精英"
	},
	squad_upgrade_reset_squad_confirm = {
		de = "Bist du sicher, dass du diesen Trupp zurücksetzen willst?",
		en = "Вы уверены, что хотите сбросить этот отряд?",
		es = "¿Seguro que quieres restaurar este pelotón?",
		fr = "Voulez-vous vraiment réinitialiser cette escouade ?",
		ja = "本当にこの部隊をリセットしますか？ ",
		ko = "해당 분대를 해체하시겠습니까?",
		pl = "Czy na pewno chcesz zresetować ten oddział?",
		ptBR = "Você tem certeza de que deseja redefinir esta equipe?",
		zhCN = "确定要重置战队吗？ "
	},
	squad_upgrade_reset_squad_title = {
		de = "Truppe zurücksetzen",
		en = "Сбросить отряд",
		es = "Restablecer pelotón",
		fr = "Réinitialiser l’escouade",
		ja = "部隊リセット",
		ko = "분대 해체",
		pl = "Zresetuj oddział",
		ptBR = "Redefinir equipe",
		zhCN = "重置战队"
	},
	squad_upgrade_reset_squad_explanation = {
		de = "Alle Einheiten des Trupps werden entfernt und ein Teil ihrer Anschaffungskosten wird zurückerstattet.",
		en = "Все бойцы этого отряда будут удалены, а часть потраченной на них стоимости вернется вам.",
		es = "Se eliminarán todas las unidades del pelotón y se devolverá una parte de su precio de compra.",
		fr = "Toutes les unités de l’escouade seront supprimées et une partie de leur coût d’achat vous sera restituée.",
		ja = "部隊の全ユニットが削除され、 購入コストの一部が返還されます。 ",
		ko = "분대의 모든 유닛이 제거되며 고용 비용의 일부를 되돌려 받습니다.",
		pl = "Z tego oddziału zostaną usunięte wszystkie jednostki. Zwrócony zostanie ci część kosztu ich nabycia.",
		ptBR = "Todas as unidades na equipe serão removidas e um fragmento de seu custo de compra será devolvido.",
		zhCN = "战队中的所有单位都将被移除， 且部分购买费用将被返还。 "
	},
	squad_upgrade_reset_squad_amount = {
		de = "Zurückerstatteter Betrag:",
		en = "Сумма возврата:",
		es = "Cantidad devuelta:",
		fr = "Montant restitué :",
		ja = "返還される量： ",
		ko = "되돌려 받는 금액:",
		pl = "Zwracana kwota:",
		ptBR = "Quantidade a ser devolvida:",
		zhCN = "返还金额： "
	},
	squad_upgrade_banish_title = {
		de = "Einheit verbannen",
		en = "Изгнать бойца",
		es = "Desterrar unidad",
		fr = "Bannir l’unité",
		ja = "ユニットを追放",
		ko = "유닛 추방",
		pl = "Przegnaj jednostkę",
		ptBR = "Banir unidade",
		zhCN = "放逐单位"
	},
	squad_upgrade_banish_explanation = {
		de = "Dieser Einheitentyp wird für den Rest dieses Laufs nicht mehr erscheinen.\n\nBereits rekrutierte Trupp-Einheiten bleiben bestehen, bis du sie zurücksetzt.",
		en = "Этот тип бойцов больше не появится до конца забега.\n\nУже нанятые бойцы останутся, пока вы не сбросите отряд.",
		es = "Este tipo de unidad no volverá a aparecer durante el resto de la partida.\n\nLas unidades del pelotón existentes no cambiarán hasta que las restaures.",
		fr = "Ce type d’unité n’apparaîtra plus pendant le reste de la partie.\n\nLes unités d’escouade existantes resteront jusqu’à ce que vous les réinitialisiez.",
		ja = "残りのランでこのユニットタイプが出現しなくなります。 \n\n既存の部隊ユニットはリセットされるまで残ります。 ",
		ko = "해당 유닛 타입은 이번 플레이에서 더이상 등장하지 않습니다.\n\n기존 분대 유닛은 분대를 해체하기 전까지 유지됩니다.",
		pl = "Jednostki tego typu nie będą się już pojawiać do końca tego podejścia.\n\nJednostki w oddziale pozostaną w nim póki ich nie zresetujesz.",
		ptBR = "Este tipo de unidade não aparecerá novamente pelo restante da partida.\n\nAs unidades da equipe existentes permanecerão até que você as redefina.",
		zhCN = "该单位类型在本局游戏中将不再出现。 \n\n除非重置战队， 否则战队内现有的单位不会受到影响。 "
	},
	squad_upgrade_banish_squad_confirm = {
		de = "Bist du sicher, dass du diesen Einheitentyp verbannen möchtest?",
		en = "Вы уверены, что хотите изгнать этот тип бойцов?",
		es = "¿Seguro que quieres desterrar este tipo de unidad?",
		fr = "Voulez-vous vraiment bannir ce type d’unité ?",
		ja = "本当にこのユニットタイプを追放しますか？ ",
		ko = "해당 유닛 타입을 추방하시겠습니까?",
		pl = "Czy na pewno chcesz przegnać ten typ jednostki?",
		ptBR = "Tem certeza de que deseja banir este tipo de unidade?",
		zhCN = "确定要放逐该单位类型吗？ "
	},
	squad_upgrade_banish_squad_yes = {
		de = "Ja, verbannen",
		en = "Да, изгнать",
		es = "Sí, desterrar",
		fr = "Oui, bannir",
		ja = "はい",
		ko = "네, 추방합니다.",
		pl = "Tak, przegnaj",
		ptBR = "Sim, banir",
		zhCN = "确定放逐"
	},
	squad_upgrade_shop_tier = {
		de = "Rang",
		en = "Ранг",
		es = "Rango",
		fr = "Niveau",
		ja = "ティア",
		ko = "티어",
		pl = "Poziom",
		ptBR = "Nível",
		zhCN = "等级"
	},
	top_tier_units_in_set = {
		de = "Zum Freischalten benötigte Einheiten der höchsten Stufe:",
		en = "Для открытия нужны бойцы высшего ранга:",
		es = "Unidades de mayor rango necesarias para desbloquear:",
		fr = "Unités de rang supérieur requises pour déverrouiller :",
		ja = "アンロックに必要な最大ティアのユニット： ",
		ko = "잠금 해제에 필요한 최고 티어 유닛:",
		pl = "Jednostki najwyższego poziomu wymagane do odblokowania:",
		ptBR = "Unidades de nível superior necessárias para desbloquear:",
		zhCN = "解锁所需的顶级单位： "
	},
	to_me = {
		de = "Zu mir!",
		en = "Ко мне!",
		es = "¡A mí!",
		fr = "À moi !",
		ja = "集まれ！ ",
		ko = "내 주변으로 집합!",
		pl = "Do mnie!",
		ptBR = "Venham até a mim!",
		zhCN = "全体集结！ "
	},
	ability_ready = {
		de = "Fähigkeit bereit!",
		en = "Способность готова!",
		es = "¡Habilidad lista!",
		fr = "Compétence prête !",
		ja = "アビリティ準備完了！ ",
		ko = "스킬 준비 완료!",
		pl = "Umiejętność jest gotowa!",
		ptBR = "Habilidade está pronta!",
		zhCN = "能力准备就绪！ "
	},
	ability_not_ready = {
		de = "Fähigkeit nicht bereit!",
		en = "Способность не готова!",
		es = "La habilidad no está lista",
		fr = "Compétence en charge !",
		ja = "アビリティはまだ使えない！ ",
		ko = "스킬 충전 중!",
		pl = "Umiejętność nie jest gotowa!",
		ptBR = "Habilidade não está pronta!",
		zhCN = "能力未准备好！ "
	},
	fear_removed = {
		de = "Furcht entfernt!",
		en = "Страх снят!",
		es = "¡Miedo eliminado!",
		fr = "Peur dissipée !",
		ja = "恐怖が解除された！ ",
		ko = "공포 해제!",
		pl = "Usunięto strach!",
		ptBR = "Medo removido!",
		zhCN = "恐惧状态已解除！ "
	},
	bad_stacks_reduced = {
		de = "Negative Stapel reduziert!",
		en = "Отрицательные эффекты ослаблены!",
		es = "¡Acumulaciones negativas reducidas!",
		fr = "Malus réduits !",
		ja = "ネガティブなスタックが減った！ ",
		ko = "부정적인 스택이 감소했습니다!",
		pl = "Zmniejszono ilość negatywnych efektów!",
		ptBR = "Acúmulos negativos reduzidos!",
		zhCN = "负面状态层数减少！ "
	},
	stack_invulnerability = {
		de = "Unverwundbar",
		en = "Неуязвимость",
		es = "Invulnerabilidad",
		fr = "Invulnérable",
		ja = "無敵",
		ko = "취약",
		pl = "Niewrażliwość",
		ptBR = "Invulnerável",
		zhCN = "无敌"
	},
	stack_rooted = {
		de = "Verwurzelt",
		en = "Обездвиживание",
		es = "Arraigo",
		fr = "Immobilisé",
		ja = "拘束",
		ko = "속박",
		pl = "Zakorzenienie",
		ptBR = "Enraizado",
		zhCN = "定身"
	},
	stack_frenzy = {
		de = "Raserei",
		en = "Ярость",
		es = "Frenesí",
		fr = "Frénésie",
		ja = "狂乱",
		ko = "광란",
		pl = "Szał",
		ptBR = "Frenesi",
		zhCN = "狂乱"
	},
	stack_burn = {
		de = "Verbrannt",
		en = "Горение",
		es = "Quemadura",
		fr = "Brûlé",
		ja = "火傷",
		ko = "화상",
		pl = "Oparzenie",
		ptBR = "Queimado",
		zhCN = "烧伤"
	},
	stack_fear = {
		de = "Furcht",
		en = "Страх",
		es = "Miedo",
		fr = "Apeuré",
		ja = "恐怖",
		ko = "공포",
		pl = "Strach",
		ptBR = "Amedrontado",
		zhCN = "恐惧"
	},
	stack_brittle = {
		de = "Brüchig",
		en = "Хрупкость",
		es = "Fragilidad",
		fr = "Fragilisé",
		ja = "脆弱",
		ko = "불안정",
		pl = "Osłabienie",
		ptBR = "Fragilizado",
		zhCN = "脆弱"
	},
	stack_feeble = {
		de = "Schwäche",
		en = "Слабость",
		es = "Debilidad",
		fr = "Affaibli",
		ja = "非力",
		ko = "취약",
		pl = "Bezsilność",
		ptBR = "Fracote",
		zhCN = "虚弱"
	},
	stack_disarmed = {
		de = "Entwaffnet",
		en = "Разоружение",
		es = "Desarme",
		fr = "Désarmé",
		ja = "武装解除",
		ko = "무장해제",
		pl = "Rozbrojenie",
		ptBR = "Desarmado",
		zhCN = "缴械"
	},
	stack_power = {
		de = "Macht",
		en = "Мощь",
		es = "Poder",
		fr = "Renforcé",
		ja = "力",
		ko = "힘",
		pl = "Potęga",
		ptBR = "Energizado",
		zhCN = "力量"
	},
	stack_shielded = {
		de = "Gepanzert",
		en = "Защита",
		es = "Escudo",
		fr = "Protégé",
		ja = "防護",
		ko = "보호막",
		pl = "Tarcza",
		ptBR = "Blindado",
		zhCN = "防护"
	},
	stack_inspired = {
		de = "Inspiriert",
		en = "Воодушевление",
		es = "Inspiración",
		fr = "Inspiré",
		ja = "鼓舞",
		ko = "고무",
		pl = "Inspiracja",
		ptBR = "Inspirado",
		zhCN = "鼓舞"
	},
	stack_cloaked = {
		de = "Getarnt",
		en = "Маскировка",
		es = "Velo",
		fr = "Camouflé",
		ja = "隠密",
		ko = "은신",
		pl = "Osłona",
		ptBR = "Encoberto",
		zhCN = "隐蔽"
	},
	stack_incisive = {
		de = "Präzise",
		en = "Точность",
		es = "Incisión",
		fr = "Incisif",
		ja = "鋭敏",
		ko = "예리",
		pl = "Celność",
		ptBR = "Incisivo",
		zhCN = "洞察"
	},
	stack_rampage = {
		de = "Wüten",
		en = "Неистовство",
		es = "Desenfreno",
		fr = "Folie furieuse",
		ja = "暴走",
		ko = "광폭",
		pl = "Szał",
		ptBR = "Fúria",
		zhCN = "狂暴"
	},
	stack_instakill = {
		de = "Sofortiger Tod",
		en = "Мгновенная смерть",
		es = "Muerte instantánea",
		fr = "Mort instantanée",
		ja = "即殺",
		ko = "즉사",
		pl = "Natychmiastowa śmierć",
		ptBR = "Morte instantânea",
		zhCN = "秒杀"
	},
	stack_revenance = {
		de = "Wiedergänger",
		en = "Возвращение",
		es = "Resurgimiento",
		fr = "Zèle",
		ja = "復活",
		ko = "망령",
		pl = "Oddanie",
		ptBR = "Ressurgimento",
		zhCN = "不眠"
	},
	stack_slumber = {
		de = "Schlummer",
		en = "Дрёма",
		es = "Somnolencia",
		fr = "Torpeur",
		ja = "微睡み",
		ko = "수면",
		pl = "Letarg",
		ptBR = "Sonolência",
		zhCN = "沉眠"
	},
	stack_rot = {
		de = "Fäulnis",
		en = "Гниение",
		es = "Podredumbre",
		fr = "Putréfaction",
		ja = "腐敗",
		ko = "부패",
		pl = "Rozkład",
		ptBR = "Putrefação",
		zhCN = "腐烂"
	},
	stack_plague = {
		de = "Seuche",
		en = "Чума",
		es = "Plaga",
		fr = "Peste",
		ja = "疫病",
		ko = "전염병",
		pl = "Zaraza",
		ptBR = "Peste",
		zhCN = "瘟疫"
	},
	stack_performance = {
		de = "Performance",
		en = "Выступление",
		es = "Rendimiento",
		fr = "Performance",
		ja = "演奏",
		ko = "퍼포먼스",
		pl = "Występ",
		ptBR = "Performance",
		zhCN = "演出"
	},
	stack_chilled = {
		de = "Verkühlt",
		en = "Озноб",
		es = "Enfriamiento",
		fr = "Engourdi",
		ja = "冷気",
		ko = "냉기",
		pl = "Wychłodzenie",
		ptBR = "Refrigerado",
		zhCN = "幽冷"
	},
	stack_frozen = {
		de = "Erfroren",
		en = "Заморозка",
		es = "Congelación",
		fr = "Gelé",
		ja = "凍結",
		ko = "빙결",
		pl = "Zamarznięcie",
		ptBR = "Congelado",
		zhCN = "霜冻"
	},
	unit_stats_prompt = {
		de = "Einheitenwerte:",
		en = "Характеристики юнита:",
		es = "Estadísticas de unidades:",
		fr = "Stats d’unité :",
		ja = "ユニットのステータス： ",
		ko = "유닛 능력치:",
		pl = "Atrybuty jednostki:",
		ptBR = "Atributos da unidade:",
		zhCN = "单位属性： "
	},
	stats_base = {
		de = "Basis",
		en = "Базовые",
		es = "Base",
		fr = "De base",
		ja = "基礎",
		ko = "기본 능력치",
		pl = "Bazowe",
		ptBR = "Base",
		zhCN = "基础值"
	},
	stats_current = {
		de = "Aktuell",
		en = "Текущие",
		es = "Actual",
		fr = "Actuel",
		ja = "現在",
		ko = "현재 능력치",
		pl = "Aktualne",
		ptBR = "Atual",
		zhCN = "当前值"
	},
	stat_name_enemy_damage_multiplier = {
		de = "Gegnerischer Schadensmultiplikator",
		en = "Множитель урона врагов",
		es = "Multiplicador de daño enemigo",
		fr = "Multiplicateur de dégâts des ennemis",
		ja = "敵のダメージ倍率",
		ko = "적 대미지 배율",
		pl = "Mnożnik obrażeń wroga",
		ptBR = "Multiplicador de dano inimigo",
		zhCN = "敌方伤害加成"
	},
	stat_name_enemy_max_health_multiplier = {
		de = "Gegnerischer max. Gesundheits-Multiplikator",
		en = "Множитель макс. здоровья врагов",
		es = "Multiplicador de salud enemiga máxima",
		fr = "Multiplicateur de PV max. des ennemis",
		ja = "敵の最大HP倍率",
		ko = "적의 최대 체력 배율",
		pl = "Mnożnik maks. zdrowia wroga",
		ptBR = "Multiplicador de saúde máxima do inimigo",
		zhCN = "敌方最大生命值加成"
	},
	stat_name_enemy_armor_multiplier = {
		de = "Gegnerischer Rüstungsmultiplikator",
		en = "Множитель брони врагов",
		es = "Multiplicador de armadura enemiga",
		fr = "Multiplicateur d’armure des ennemis",
		ja = "敵のアーマー倍率",
		ko = "적 방어력 배율",
		pl = "Mnożnik pancerza wroga",
		ptBR = "Multiplicador de armadura do inimigo",
		zhCN = "敌方护甲加成"
	},
	stat_name_attack_rate_multiplier = {
		de = "Angriffsrate-Multiplikator",
		en = "Множитель скорости атаки",
		es = "Multiplicador de frecuencia de ataque",
		fr = "Multiplicateur de vitesse d’attaque",
		ja = "攻撃速度倍率",
		ko = "공격속도 배율",
		pl = "Mnożnik prędkości ataku",
		ptBR = "Multiplicador de frequência de ataque",
		zhCN = "攻击速度加成"
	},
	stat_description_attack_rate_multiplier = {
		de = "Reduziert die Zeit zwischen Angriffen und anderen Aktionen.",
		en = "Сокращает время между атаками и другими действиями.",
		es = "Reduce el tiempo que pasa entre ataques y otras acciones.",
		fr = "Raccourcit le délai séparant les attaques des autres actions.",
		ja = "攻撃などの行動を行う間隔が減少する。 ",
		ko = "공격 및 다른 행동 간에 걸리는 시간이 감소합니다.",
		pl = "Skraca czas między atakami i innymi akcjami.",
		ptBR = "Reduz o tempo utilizado entre os ataques e outras ações.",
		zhCN = "缩短攻击和其他操作的间隔时间。 "
	},
	stat_name_upgrade_group_attack_rate_multiplier = {
		de = "Angriffsrate-Multiplikator",
		en = "Множитель скорости атаки",
		es = "Multiplicador de frecuencia de ataque",
		fr = "Multiplicateur de vitesse d’attaque",
		ja = "攻撃速度倍率",
		ko = "공격속도 배율",
		pl = "Mnożnik prędkości ataku",
		ptBR = "Multiplicador de frequência de ataque",
		zhCN = "攻击速度加成"
	},
	stat_description_upgrade_group_attack_rate_multiplier = {
		de = "Reduziert die Zeit zwischen Angriffen und anderen Aktionen für Einheiten eines bestimmten Typs.",
		en = "Сокращает время между атаками и другими действиями у юнитов определенного типа.",
		es = "Reduce el tiempo que pasa entre ataques y otras acciones de unidades de un tipo específico.",
		fr = "Raccourcit le délai séparant les attaques des autres actions pour un type d’unité spécifique.",
		ja = "特定のユニットタイプが攻撃などの行動を行う間隔が減少する。 ",
		ko = "특정 형태의 유닛이 공격 및 다른 행동을 수행하는 데에 걸리는 시간이 감소합니다.",
		pl = "Skraca czas między atakami i innymi akcjami określonego typu jednostek.",
		ptBR = "Reduz o tempo gasto entre ataques, além de outras ações para as unidades de um tipo específico.",
		zhCN = "缩短特定类型单位的攻击和其他操作的间隔时间。 "
	},
	stat_name_tag_attack_rate_multiplier = {
		de = "Angriffsrate-Multiplikator",
		en = "Множитель скорости атаки",
		es = "Multiplicador de frecuencia de ataque",
		fr = "Multiplicateur de vitesse d’attaque",
		ja = "攻撃速度倍率",
		ko = "공격속도 배율",
		pl = "Mnożnik prędkości ataku",
		ptBR = "Multiplicador de frequência de ataque",
		zhCN = "攻击速度加成"
	},
	stat_description_tag_attack_rate_multiplier = {
		de = "Reduziert die Zeit zwischen Angriffen und anderen Aktionen für Einheiten mit einer bestimmten Klassenmarke.",
		en = "Сокращает время между атаками и другими действиями у юнитов с указанным тегом.",
		es = "Reduce el tiempo que pasa entre ataques y otras acciones para unidades con una etiqueta específica.",
		fr = "Raccourcit le délai séparant les attaques des autres actions pour les unités ayant un attribut spécifique.",
		ja = "特定タグを持つユニットが攻撃などの行動を行う間隔が減少する。 ",
		ko = "특정 태그를 가진 유닛의 공격 및 다른 행동에 걸리는 시간이 감소합니다.",
		pl = "Skraca czas pomiędzy atakami i innymi akcjami jednostek z określonym tagiem",
		ptBR = "Reduz o tempo utilizado entre os ataques, além de outras ações para as unidades de uma marcação definida.",
		zhCN = "缩短特定标签单位的攻击和其他操作的间隔时间。 "
	},
	stat_name_raw_damage_bonus = {
		de = "Schaden",
		en = "Урон",
		es = "Daño",
		fr = "Dégâts",
		ja = "ダメージ",
		ko = "대미지",
		pl = "Obrażenia",
		ptBR = "Dano",
		zhCN = "伤害"
	},
	stat_description_raw_damage_bonus = {
		de = "Fügt den Angriffen einer Einheit einen festen Wert an zusätzlichem Schaden zu. Dieser Schaden wird durch Schadensmultiplikatoren beeinflusst.",
		en = "Добавляет фиксированный урон к атакам юнита. На этот урон влияют множители урона.",
		es = "Añade una cantidad determinada de daño a los ataques de las unidades. Esta cantidad se ve afectada por los multiplicadores de daño.",
		fr = "Ajoute une quantité de dégâts fixe aux attaques des unités. Cette valeur est affectée par les multiplicateurs de dégâts.",
		ja = "ユニットの攻撃に固定ダメージを追加する。 このダメージはダメージ倍率の影響を受ける。 ",
		ko = "유닛의 공격에 고정 대미지를 추가합니다. 이 대미지는 대미지 증가에 영향을 받습니다.",
		pl = "Dodaje określoną wartość obrażeń do ataków jednostki. Na obrażenia te wpływają mnożniki obrażeń.",
		ptBR = "Adiciona dano fixo aos ataques da unidade. Este dano é afetado pelos multiplicadores de dano.",
		zhCN = "在单位攻击基础上增加的固定伤害。 该数值受伤害加成影响。 "
	},
	stat_name_damage_multiplier = {
		de = "Schadensmultiplikator",
		en = "Множитель урона",
		es = "Multiplicador de daño",
		fr = "Multiplicateur de dégâts",
		ja = "ダメージ倍率",
		ko = "대미지 배율",
		pl = "Mnożnik obrażeń",
		ptBR = "Multiplicador de dano",
		zhCN = "伤害加成"
	},
	stat_description_damage_multiplier = {
		de = "Erhöht den verursachten Schaden, beeinflusst Basisschaden und die festen Schadensboni.",
		en = "Повышает наносимый урон, влияя на базовый урон и фиксированные прибавки к урону.",
		es = "Aumenta el daño infligido. Afecta tanto al daño base como a los aumentos de daño.",
		fr = "Augmente les dégâts infligés, affectant les dégâts de base et les augmentations de dégâts fixes.",
		ja = "与ダメージを増加する。 これは基礎ダメージとダメージの固定増加分に影響する。 ",
		ko = "적에게 주는 대미지가 증가하며, 기본 대미지 및 고정 대미지 증가에도 영향을 줍니다.",
		pl = "Zwiększa zadawane obrażenia, wpływając na obrażenia bazowe oraz ich dodaną wartość.",
		ptBR = "Aumenta o dano causado, afetando o dano base e aumentando o dano fixo.",
		zhCN = "提高造成的伤害。 影响基础伤害和固定伤害加值。 "
	},
	stat_name_tag_damage_multiplier = {
		de = "Schadensmultiplikator",
		en = "Множитель урона",
		es = "Multiplicador de daño",
		fr = "Multiplicateur de dégâts",
		ja = "ダメージ倍率",
		ko = "대미지 배율",
		pl = "Mnożnik obrażeń",
		ptBR = "Multiplicador de dano",
		zhCN = "伤害加成"
	},
	stat_description_tag_damage_multiplier = {
		de = "Erhöht den verursachten Schaden für alle Einheiten mit einer bestimmten Markierung. Dies wirkt sich auf den Basisschaden und die festen Schadensboni aus.",
		en = "Повышает наносимый урон всех юнитов с указанным тегом. Влияет на базовый урон и фиксированные прибавки к урону.",
		es = "Aumenta el daño infligido por todas las unidades de una etiqueta específica. Afecta tanto al daño base como a los aumentos de daño.",
		fr = "Augmente les dégâts infligés pour toutes les unités d’un attribut spécifique, affectant les dégâts de base et les augmentations de dégâts fixes.",
		ja = "特定タグを持つユニット全員の与ダメージを増加する。 これは基礎ダメージとダメージの固定増加分に影響する。 ",
		ko = "특정 태그를 지닌 모든 유닛에게 주는 대미지가 증가합니다. 기본 대미지 및 고정 대미지 증가에 영향을 줍니다.",
		pl = "Zwiększa zadawane przez wszystkie jednostki z danym tagiem obrażenia. Wpływa na bazowe obrażenia i ich dodaną wartość.",
		ptBR = "Aumenta o dano causado para todas as unidades de tal marcação. Isso afeta o dano base e aumenta o dano fixo.",
		zhCN = "提高特定标签单位造成的伤害。 影响基础伤害和固定伤害加值。 "
	},
	stat_name_upgrade_group_damage_multiplier = {
		de = "Schadensmultiplikator",
		en = "Множитель урона",
		es = "Multiplicador de daño",
		fr = "Multiplicateur de dégâts",
		ja = "ダメージ倍率",
		ko = "대미지 배율",
		pl = "Mnożnik obrażeń",
		ptBR = "Multiplicador de dano",
		zhCN = "伤害加成"
	},
	stat_description_upgrade_group_damage_multiplier = {
		de = "Erhöht den verursachten Schaden für alle Einheiten eines bestimmten Typs. Beeinflusst Basisschaden und feste Schadensboni.",
		en = "Повышает наносимый урон всех юнитов определенного типа. Влияет на базовый урон и фиксированные прибавки к урону.",
		es = "Aumenta el daño infligido por todas las unidades de un tipo específico. Afecta tanto al daño base como a los aumentos de daño.",
		fr = "Augmente les dégâts infligés par toutes les unités d’un type spécifique. Affecte les dégâts de base et les bonus fixes aux dégâts.",
		ja = "特定のユニットタイプの与ダメージを増加する。 これは基礎ダメージとダメージの固定増加分に影響する。 ",
		ko = "특정 유형의 유닛이 입히는 대미지가 증가합니다. 기본 피해 및 고정 피해 증가에 영향을 줍니다.",
		pl = "Zwiększa obrażenia zadawane przez wszystkie jednostki określonego typu. Wpływa na obrażenia bazowe i stałe bonusy do obrażeń.",
		ptBR = "Aumenta o dano causado para todas as unidades de um tipo específico. Isto afeta o dano base, aumentando o dano fixo.",
		zhCN = "提高特定类型单位造成的伤害。 影响基础伤害与固定伤害加成。 "
	},
	stat_name_unit_cost_multiplier = {
		de = "Einheitskosten-Multiplikator",
		en = "Множитель стоимости юнита",
		es = "Multiplicador de coste de unidad",
		fr = "Multiplicateur de coût d’unité",
		ja = "ユニットコスト倍率",
		ko = "유닛 비용 배율",
		pl = "Mnożnik kosztu jednostki",
		ptBR = "Multiplicador de custo de unidade",
		zhCN = "单位费用加成"
	},
	stat_description_unit_cost_multiplier = {
		de = "Multipliziert die Dukatenkosten <img=HUD:money_icon,icon_size/> zur Rekrutierung von Einheiten.",
		en = "Умножает стоимость найма юнитов в дукатах <img=HUD:money_icon,icon_size/>.",
		es = "Multiplica el coste de ducados <img=HUD:money_icon,icon_size/> necesarios para reclutar unidades.",
		fr = "Multiplie le coût en ducats <img=HUD:money_icon,icon_size/> de recrutement des unités.",
		ja = "ユニットの雇用に必要なダカット<img=HUD:money_icon,icon_size/>のコストを増加する。 ",
		ko = "유닛을 모집하는 데 필요한 두카트<img=HUD:money_icon,icon_size/> 가 증가합니다.",
		pl = "Mnoży koszt rekrutacji jednostek w dukatach <img=HUD:money_icon,icon_size/>.",
		ptBR = "Multiplica o custo em ducados <img=HUD:money_icon,icon_size/> para recrutar as unidades.",
		zhCN = "成倍增加招募单位所需的达卡金币<img=HUD:money_icon,icon_size/>数量。 "
	},
	stat_name_tag_unit_cost_multiplier = {
		de = "Einheitskosten-Multiplikator",
		en = "Множитель стоимости юнита",
		es = "Multiplicador de coste de unidad",
		fr = "Multiplicateur de coût d’unité",
		ja = "ユニットコスト倍率",
		ko = "유닛 비용 배율",
		pl = "Mnożnik kosztu jednostki",
		ptBR = "Multiplicador de custo de unidade",
		zhCN = "单位费用加成"
	},
	stat_description_tag_unit_cost_multiplier = {
		de = "Multipliziert die Dukatenkosten <img=HUD:money_icon,icon_size/> zur Rekrutierung von Einheiten mit einer bestimmten Marke.",
		en = "Умножает стоимость найма юнитов с указанным тегом в дукатах <img=HUD:money_icon,icon_size/>.",
		es = "Multiplica el coste de ducados <img=HUD:money_icon,icon_size/> necesarios para reclutar unidades de una etiqueta específica.",
		fr = "Multiplie le coût en ducats <img=HUD:money_icon,icon_size/> de recrutement des unités ayant un attribut spécifique.",
		ja = "特定タグを持つユニットの雇用に必要なダカット<img=HUD:money_icon,icon_size/>のコストを増加する。 ",
		ko = "특정 태그가 있는 유닛을 모집하는 데 필요한 두카트<img=HUD:money_icon,icon_size/> 가 증가합니다.",
		pl = "Mnoży koszt rekrutacji jednostek z danym tagiem w dukatach <img=HUD:money_icon,icon_size/>.",
		ptBR = "Multiplica o custo em ducados <img=HUD:money_icon,icon_size/> para recrutar unidades de marcação específica.",
		zhCN = "成倍增加招募特定标签单位所需的达卡金币<img=HUD:money_icon,icon_size/>数量。 "
	},
	stat_name_unit_cost_add = {
		de = "Einheitskosten",
		en = "Стоимость юнита",
		es = "Coste de unidad",
		fr = "Coût d’unité",
		ja = "ユニットコスト",
		ko = "유닛 비용",
		pl = "Koszt jednostki",
		ptBR = "Custo da unidade",
		zhCN = "单位费用"
	},
	stat_description_unit_cost_add = {
		de = "Fester Änderungswert der Dukatenkosten <img=HUD:money_icon,icon_size/> für die Rekrutierung von Einheiten.",
		en = "Фиксированно изменяет стоимость найма юнитов в дукатах <img=HUD:money_icon,icon_size/>.",
		es = "Cambia una cantidad determinada de ducados <img=HUD:money_icon,icon_size/> necesarios para reclutar unidades.",
		fr = "Modification fixe du coût en ducats <img=HUD:money_icon,icon_size/> de recrutement des unités.",
		ja = "ユニットの雇用に必要なダカット<img=HUD:money_icon,icon_size/>のコストを一定量変更する。 ",
		ko = "분대 유닛의 고용에 필요한 두카트 <img=HUD:money_icon,icon_size/>가 고정 수치로 변경됩니다.",
		pl = "Stała zmiana kosztu rekrutacji jednostek w dukatach <img=HUD:money_icon,icon_size/>.",
		ptBR = "Mudança fixa no custo de ducado <img=HUD:money_icon,icon_size/> para recrutar as unidades.",
		zhCN = "在招募单位所需的达卡金币<img=HUD:money_icon,icon_size/>数量基础上增加的固定量。 "
	},
	stat_name_tag_unit_cost_add = {
		de = "Einheitskosten",
		en = "Стоимость юнита",
		es = "Coste de unidad",
		fr = "Coût d’unité",
		ja = "ユニットコスト",
		ko = "유닛 비용",
		pl = "Koszt jednostki",
		ptBR = "Custo da unidade",
		zhCN = "单位费用"
	},
	stat_description_tag_unit_cost_add = {
		de = "Fester Änderungswert der Dukatenkosten <img=HUD:money_icon,icon_size/> zur Rekrutierung von Einheiten mit einer bestimmten Marke.",
		en = "Фиксированно изменяет стоимость найма юнитов с указанным тегом в дукатах <img=HUD:money_icon,icon_size/>.",
		es = "Cambia una cantidad determinada de ducados <img=HUD:money_icon,icon_size/> necesarios para reclutar unidades de una etiqueta específica.",
		fr = "Modification fixe du coût en ducats <img=HUD:money_icon,icon_size/> de recrutement des unités ayant un attribut spécifique.",
		ja = "特定タグを持つユニットの雇用に必要なダカット<img=HUD:money_icon,icon_size/>のコストを一定量変更する。 ",
		ko = "특정 태그를 가진 유닛을 모집하는 데 필요한 두카트<img=HUD:money_icon,icon_size/> 가 고정 수치로 변경됩니다.",
		pl = "Stała zmiana liczby dukatów <img=HUD:money_icon,icon_size/> wymaganej, by zrekrutować jednostki z określonym tagiem.",
		ptBR = "Alteração fixa no custo em ducados <img=HUD:money_icon,icon_size/> para recrutar unidades com uma marcação específica.",
		zhCN = "在招募特定标签单位所需的达卡金币<img=HUD:money_icon,icon_size/>数量基础上增加的固定量。 "
	},
	stat_name_upgrade_group_unit_cost_add = {
		de = "Einheitskosten",
		en = "Стоимость юнита",
		es = "Coste de unidad",
		fr = "Coût d’unité",
		ja = "ユニットコスト",
		ko = "유닛 비용",
		pl = "Koszt jednostki",
		ptBR = "Custo da unidade",
		zhCN = "单位费用"
	},
	stat_description_upgrade_group_unit_cost_add = {
		de = "Fester Änderungswert der Rekrutierungskosten <img=HUD:money_icon,icon_size/> für bestimmte Einheitentypen.",
		en = "Фиксированно изменяет стоимость найма юнитов определенного типа в дукатах <img=HUD:money_icon,icon_size/>.",
		es = "Cambia una cantidad determinada de ducados <img=HUD:money_icon,icon_size/> necesarios para reclutar unidades de un tipo específico.",
		fr = "Modification fixe du coût en ducats <img=HUD:money_icon,icon_size/> de recrutement des unités d’un type spécifique.",
		ja = "特定のユニットタイプの雇用に必要なダカット<img=HUD:money_icon,icon_size/>のコストを一定量変更する。 ",
		ko = "특정 유형의 유닛을 모집하는 데 필요한 두카트(<img=HUD:money_icon,icon_size/>)가 고정 수치로 변경됩니다.",
		pl = "Stała zmiana liczby dukatów (<img=HUD:money_icon,icon_size/>) potrzebnych, by rekrutować jednostki określonego typu.",
		ptBR = "Alteração fixa no custo de ducados <img=HUD:money_icon,icon_size/> para recrutar as unidades de um tipo específico.",
		zhCN = "在招募特定类型单位所需的达卡金币<img=HUD:money_icon,icon_size/>数量基础上增加的固定量。 "
	},
	stat_name_respawn_rate_multiplier = {
		de = "Wiedererweckungsrate-Multiplikator",
		en = "Множитель скорости возрождения",
		es = "Multiplicador de frecuencia de reaparición",
		fr = "Multiplicateur de vitesse de réapparition",
		ja = "リスポーン速度倍率",
		ko = "부활 속도 배율",
		pl = "Mnożnik prędkości odradzania się",
		ptBR = "Multiplicador de taxa de renascimento",
		zhCN = "复活频率加成"
	},
	stat_description_respawn_rate_multiplier = {
		de = "Multiplikator der Wiedererweckungsgeschwindigkeit von Truppeneinheiten. Je höher der Wert, desto schneller werden Einheiten wiedererweckt.",
		en = "Множитель скорости возрождения бойцов отряда. Чем выше значение, тем быстрее юниты будут возрождаться.",
		es = "Afecta a la velocidad a la que reaparecen las unidades del pelotón. Cuanto mayor sea el valor, más rápido reaparecerán.",
		fr = "Multiplicateur de vitesse de réapparition des unités de l’escouade. Plus la valeur est élevée, plus les unités réapparaîtront rapidement.",
		ja = "部隊ユニットのリスポーン速度倍率。 値が高いほど、 ユニットがリスポーンするのが早くなる。 ",
		ko = "분대 유닛의 부활 속도 배율입니다. 값이 높을수록 부활 타이머가 더 빠르게 줄어듭니다.",
		pl = "Mnożnik prędkości odradzania się jednostek oddziału. Im wyższa wartość, tym szybciej jednostki będą się odradzać.",
		ptBR = "Multiplicador para a velocidade de renascimento das unidades da equipe. Quanto maior o valor, mais rápida as unidades renascerão.",
		zhCN = "战队单位的复活频率加成。 数值越高， 单位复活越快。 "
	},
	stat_name_tag_respawn_rate_multiplier = {
		de = "Wiedererweckungsrate-Multiplikator",
		en = "Множитель скорости возрождения",
		es = "Multiplicador de frecuencia de reaparición",
		fr = "Multiplicateur de vitesse de réapparition",
		ja = "リスポーン速度倍率",
		ko = "부활 속도 배율",
		pl = "Mnożnik prędkości odradzania się",
		ptBR = "Multiplicador de taxa de renascimento",
		zhCN = "复活频率加成"
	},
	stat_description_tag_respawn_rate_multiplier = {
		de = "Multiplikator der Wiedererweckungsgeschwindigkeit von Truppeneinheiten mit einer bestimmten Marke. Je höher der Wert, desto schneller werden Einheiten wiedererweckt.",
		en = "Множитель скорости возрождения бойцов отряда с указанным тегом. Чем выше значение, тем быстрее юниты будут возрождаться.",
		es = "Afecta a la velocidad a la que reaparecen las unidades del pelotón de una etiqueta específica. Cuanto mayor sea el valor, más rápido reaparecerán.",
		fr = "Multiplicateur de vitesse de réapparition des unités de l’escouade ayant un attribut spécifique. Plus la valeur est élevée, plus les unités réapparaîtront rapidement.",
		ja = "特定タグを持つ部隊ユニットのリスポーン速度倍率。 値が高いほど、 ユニットがリスポーンするのが早くなる。 ",
		ko = "특정 태그를 지닌 분대 유닛의 부활 속도 배율입니다. 값이 클수록 유닛이 더 빨리 부활합니다.",
		pl = "Mnożnik prędkości odradzania się jednostek z danym tagiem. Im wyższa wartość, tym szybciej jednostki będą się odradzać.",
		ptBR = "Multiplicador para a velocidade de renascimento das unidades da equipe de marcação específica. Quanto maior o valor, mais rápida as unidades renascerão.",
		zhCN = "打上特定标签的战队单位的复活频率加成。 数值越高， 单位复活越快。 "
	},
	stat_name_respawn_time_add = {
		de = "Wiedererweckungs-Zeit",
		en = "Время возрождения",
		es = "Tiempo de reaparición",
		fr = "Temps de réapparition",
		ja = "リスポーン時間",
		ko = "부활 시간",
		pl = "Czas odradzania się",
		ptBR = "Tempo de renascimento",
		zhCN = "复活时间"
	},
	stat_description_respawn_time_add = {
		de = "Fester Änderungswert der Zeit, die benötigt wird, um Truppeneinheiten wiederzuerwecken. Die Wiedererweckungszeit kann nie niedriger als 0,5 Sekunden sein.",
		en = "Фиксированно изменяет время, необходимое для возрождения бойцов отряда. Время возрождения не может быть меньше 0,5 секунды.",
		es = "Reduce una cantidad determinada del tiempo que tardan en reaparecer las unidades del pelotón. Nunca puede ser inferior a 0,5 segundos.",
		fr = "Changement de temps fixe nécessaire à la réapparition d’unités de l’escouade. Le temps de réapparition ne peut en aucun cas être inférieur à 0,5 secondes.",
		ja = "部隊ユニットのリスポーン速度を一定量変更する。 リスポーン時間が0.5秒を下回ることはない。 ",
		ko = "분대 유닛이 부활하는데 걸리는 시간이 일정량 변화합니다. 부활 시간은 0.5초 미만으로는 감소하지 않습니다.",
		pl = "Skrócenie czasu potrzebnego, by jednostki się odrodziły. Czas odradzania się nie może być krótszy niż 0,5 sek.",
		ptBR = "Alteração fixa no tempo necessário para o renascimento das unidades da equipe. O tempo de renascimento nunca poderá ser inferior a 0.5 segundo.",
		zhCN = "单位复活所需时间的固定改变量。 复活时间不能低于0.5秒。 "
	},
	stat_name_max_health_raw = {
		de = "Leben",
		en = "Здоровье",
		es = "Salud",
		fr = "PV",
		ja = "HP",
		ko = "체력",
		pl = "Zdrowie",
		ptBR = "Saúde",
		zhCN = "生命值"
	},
	stat_description_max_health_raw = {
		de = "Erhöht max. Leben von Trupps um einen festen Wert. Beeinflusst durch den Multiplikator für max. Leben.",
		en = "Повышает максимальное здоровье бойцов отряда на фиксированную величину. Подвержено влиянию множителя максимального здоровья.",
		es = "Añade una cantidad determinada a la salud máxima de las unidades del pelotón. Esta cantidad se ve afectada por el multiplicador de salud máxima.",
		fr = "Augmente les PV max. des unités de l’escouade d’un montant fixe. Affecté par le multiplicateur de PV max.",
		ja = "部隊ユニットの最大HPが一定量増加する。 これは最大HP倍率の影響を受ける。 ",
		ko = "분대 유닛의 최대 체력이 일정량 증가합니다. 최대 체력 증가에 영향을 줍니다.",
		pl = "Zwiększa maks. zdrowie jednostek w oddziale o określoną wartość. Wpływa na nie mnożnik maks. zdrowia.",
		ptBR = "Aumenta a saúde máxima das unidades da equipe em uma quantidade fixa. É afetado pelo multiplicador de saúde máxima.",
		zhCN = "按固定量提高战队单位的最大生命值。 受最大生命值加成影响。 "
	},
	stat_name_max_health_multiplier = {
		de = "Max. Lebensmultiplikator",
		en = "Множитель макс. здоровья",
		es = "Multiplicador de salud máxima",
		fr = "Multiplicateur de PV max.",
		ja = "最大HP倍率",
		ko = "최대 체력 배율",
		pl = "Mnożnik maks. zdrowia",
		ptBR = "Multiplicador de saúde máxima",
		zhCN = "最大生命值加成"
	},
	stat_description_max_health_multiplier = {
		de = "Erhöht max. Leben von Trupps durch Multiplikation von Basisleben mit allen festen Lebensboni.",
		en = "Повышает максимальное здоровье бойцов отряда, умножая базовое здоровье и фиксированные прибавки к здоровью.",
		es = "Aumenta la salud máxima de las unidades del pelotón. Afecta tanto a la salud base como a los aumentos de salud.",
		fr = "Augmente les PV max. des unités de l’escouade, multipliant les PV de base et les ajouts de PV fixes.",
		ja = "部隊ユニットの最大HPが、 基礎HPとHPの固定増加分を足した値と掛けて増加する。 ",
		ko = "분대 유닛의 최대 체력이 증가하며, 증가량은 기본 체력 및 고정 체력 증가폭을 곱해서 적용됩니다.",
		pl = "Zwiększa maks. zdrowie jednostek w oddziale, mnożąc bazowe zdrowie i dodaną wartość.",
		ptBR = "Aumenta a saúde máxima das unidades da equipe, multiplicando a saúde base mais as adições de saúde fixas.",
		zhCN = "提高战队单位的最大生命值。 计算方法是成倍增加基础生命值和固定生命加值。 "
	},
	stat_name_crit_chance_raw = {
		de = "Krit. Chance <img=damage_icon:icon_crit,icon_size/> (fester Wert)",
		en = "Шанс крита <img=damage_icon:icon_crit,icon_size/> (фикс.)",
		es = "Probabilidad de crítico <img=damage_icon:icon_crit,icon_size/> (cantidad fija)",
		fr = "Probabilité de coup critique <img=damage_icon:icon_crit,icon_size/> (fixe)",
		ja = "クリティカル率<img=damage_icon:icon_crit,icon_size/>（固定）",
		ko = "치명 확률 <img=damage_icon:icon_crit,icon_size/> (고정)",
		pl = "Szansa na cios kryt. <img=damage_icon:icon_crit,icon_size/> (stała)",
		ptBR = "Chance crítica <img=damage_icon:icon_crit,icon_size/> (fixa)",
		zhCN = "暴击率 <img=damage_icon:icon_crit,icon_size/>（固定值）"
	},
	stat_description_crit_chance_raw = {
		de = "Erhöht die Chance auf Kritische Treffer. Beeinflusst durch Krit. Chance-Skalierung.",
		en = "Повышает шанс нанести критический удар. Подвержено влиянию множителя шанса крита.",
		es = "Aumenta la probabilidad de lanzar golpes críticos. Esta cantidad se ve afectada por el aumento de probabilidad de crítico.",
		fr = "Augmente la probabilité de porter des coups critiques. Affecté par l’augmentation proportionnelle de probabilité de coup critique.",
		ja = "クリティカル率が増加する。 これはクリティカル率調整の影響を受ける。 ",
		ko = "치명타 확률이 증가합니다. 치명 확률 증가에 영향을 받습니다.",
		pl = "Zwiększa szansę zadania ciosu krytycznego. Wpływa na nią skalowanie się szansy na cios kryt.",
		ptBR = "Aumenta a chance de acertar os golpes críticos. É afetado pela escala de chance crítica.",
		zhCN = "提高暴击率。 受暴击率增幅影响。 "
	},
	stat_name_crit_chance_multiplier = {
		de = "Krit. Chance <img=damage_icon:icon_crit,icon_size/> (skalierend)",
		en = "Множитель шанса крита <img=damage_icon:icon_crit,icon_size/>",
		es = "Aumento de probabilidad de crítico <img=damage_icon:icon_crit,icon_size/>",
		fr = "Augmentation proportionnelle de la probabilité de coup critique <img=damage_icon:icon_crit,icon_size/>",
		ja = "クリティカル率<img=damage_icon:icon_crit,icon_size/>調整",
		ko = "치명 확률 <img=damage_icon:icon_crit,icon_size/> 증감치 조정",
		pl = "Skalowanie się szansy na cios kryt. <img=damage_icon:icon_crit,icon_size/>",
		ptBR = "Escala de chance crítica <img=damage_icon:icon_crit,icon_size/>",
		zhCN = "暴击率 <img=damage_icon:icon_crit,icon_size/> 增幅"
	},
	stat_description_crit_chance_multiplier = {
		de = "Erhöht die Krit. Chance einer Einheit, indem der Basiswert und alle festen Boni multipliziert werden.",
		en = "Повышает итоговый шанс крита юнита, умножая его базовый шанс крита и все фиксированные бонусы.",
		es = "Aumenta la probabilidad de crítico total de una unidad multiplicando su probabilidad base y sus bonificaciones determinadas.",
		fr = "Augmente la probabilité totale d’une unité de porter un coup critique en multipliant la probabilité de base par les bonus fixes.",
		ja = "ユニットの合計クリティカル率が、 ユニットの基礎クリティカル率と固定増加分を足した値と掛けて増加する。 ",
		ko = "유닛의 기본 치명 확률과 고정 보너스를 곱하여 전체 치명 확률이 증가합니다.",
		pl = "Zwiększa całkowitą szansę na cios krytyczny jednostki, mnożąc bazową szansę przez wszelkie stałe bonusy.",
		ptBR = "Aumenta a chance crítica total da unidade multiplicando a chance base por qualquer bônus fixo.",
		zhCN = "提高单位的总暴击率。 计算方法是成倍增加基础暴击率与暴击率固定值。 "
	},
	stat_name_tag_crit_chance_multiplier = {
		de = "Krit. Chance <img=damage_icon:icon_crit,icon_size/> (skalierend)",
		en = "Множитель шанса крита <img=damage_icon:icon_crit,icon_size/>",
		es = "Aumento de probabilidad de crítico <img=damage_icon:icon_crit,icon_size/>",
		fr = "Augmentation proportionnelle de la probabilité de coup critique <img=damage_icon:icon_crit,icon_size/>",
		ja = "クリティカル率<img=damage_icon:icon_crit,icon_size/>調整",
		ko = "치명 확률 <img=damage_icon:icon_crit,icon_size/> 증감치 조정",
		pl = "Skalowanie się szansy na cios kryt. <img=damage_icon:icon_crit,icon_size/>",
		ptBR = "Escala de chance crítica <img=damage_icon:icon_crit,icon_size/>",
		zhCN = "暴击率 <img=damage_icon:icon_crit,icon_size/> 增幅"
	},
	stat_description_tag_crit_chance_multiplier = {
		de = "Erhöht die Krit. Chance einer Einheit, indem der Basiswert und alle festen Boni multipliziert werden.",
		en = "Повышает итоговый шанс крита юнита, умножая его базовый шанс крита и все фиксированные бонусы.",
		es = "Aumenta la probabilidad de crítico total de una unidad multiplicando su probabilidad base y sus bonificaciones determinadas.",
		fr = "Augmente la probabilité totale d’une unité de porter un coup critique en multipliant la probabilité de base par les bonus fixes.",
		ja = "ユニットの合計クリティカル率が、 ユニットの基礎クリティカル率と固定増加分を足した値と掛けて増加する。 ",
		ko = "유닛의 기본 치명 확률과 고정 보너스를 곱하여 전체 치명 확률이 증가합니다.",
		pl = "Zwiększa całkowitą szansę na cios krytyczny jednostki, mnożąc bazową szansę przez wszelkie stałe bonusy.",
		ptBR = "Aumenta a chance crítica total da unidade multiplicando a chance base por qualquer bônus fixo.",
		zhCN = "提高单位的总暴击率。 计算方法是成倍增加基础暴击率与暴击率固定值。 "
	},
	stat_name_crit_damage_multiplier = {
		de = "Krit. Schaden <img=damage_icon:icon_crit,icon_size/> Multiplikator",
		en = "Множитель крит. урона <img=damage_icon:icon_crit,icon_size/>",
		es = "Multiplicador de daño crítico <img=damage_icon:icon_crit,icon_size/>",
		fr = "Multiplicateur de dégâts de coup critique <img=damage_icon:icon_crit,icon_size/>",
		ja = "クリティカルダメージ<img=damage_icon:icon_crit,icon_size/>倍率",
		ko = "치명 대미지 <img=damage_icon:icon_crit,icon_size/> 배율",
		pl = "Mnożnik obrażeń kryt. <img=damage_icon:icon_crit,icon_size/>",
		ptBR = "Multiplicador de dano crítico <img=damage_icon:icon_crit,icon_size/>",
		zhCN = "暴击伤害 <img=damage_icon:icon_crit,icon_size/> 加成"
	},
	stat_description_crit_damage_multiplier = {
		de = "Erhöht den Schaden von Krit. Treffern. Multipliziert den Basiswert des Krit. Schaden-Multiplikators.",
		en = "Повышает урон критических ударов, умножая базовый множитель критического урона юнита.",
		es = "Aumenta el daño de los golpes críticos. Afecta tanto al daño crítico base como a los aumentos de daño.",
		fr = "Augmente les dégâts des coups critiques, multipliant le multiplicateur de dégâts des coups critiques de base de l’unité.",
		ja = "クリティカルダメージが、 ユニットの基礎クリティカルダメージ倍率と掛けて増加する。 ",
		ko = "유닛의 기본 치명타 대미지 배율을 곱한 만큼 치명타의 대미지가 증가합니다.",
		pl = "Zwiększa obrażenia zadawane ciosami krytycznymi, mnożąc bazowy mnożnik obrażeń krytycznych jednostki.",
		ptBR = "Aumenta o dano dos acertos críticos, multiplicando pelo multiplicador de dano crítico base da unidade.",
		zhCN = "提高暴击伤害。 成倍增加单位的基础暴击伤害。 "
	},
	stat_name_xp_multiplier = {
		de = "Korpuskel <img=HUD:xp_icon,icon_size/> Multiplikator",
		en = "Множитель кровяных крупиц <img=HUD:xp_icon,icon_size/>",
		es = "Multiplicador de corpúsculos <img=HUD:xp_icon,icon_size/>",
		fr = "Multiplicateur de corpuscules <img=HUD:xp_icon,icon_size/>",
		ja = "血球<img=HUD:xp_icon,icon_size/>倍率",
		ko = "혈괴 <img=HUD:xp_icon,icon_size/> 드랍 확률 배율",
		pl = "Mnożnik kropel krwi <img=HUD:xp_icon,icon_size/>",
		ptBR = "Multiplicador de corpúsculo <img=HUD:xp_icon,icon_size/>",
		zhCN = "血细胞 <img=HUD:xp_icon,icon_size/> 加成"
	},
	stat_description_xp_multiplier = {
		de = "Erhöht die Rate, mit denen Korpuskel (für den Kauf und Neuwürfeln von Gegenständen) fallen gelassen werden.",
		en = "Повышает шанс выпадения кровяных крупиц (используются для покупки и обновления предметов).",
		es = "Aumenta la frecuencia de aparición de corpúsculos (utilizados para comprar y reintentar objetos).",
		fr = "Augmente le taux d’apparition de corpuscules (utilisés pour acheter et regénérer les artefacts).",
		ja = "血球（アイテムの購入とリロールに使える）のドロップ率が上がる。 ",
		ko = "혈괴 (아이템 구입 및 목록 갱신에 사용) 드랍 확률이 증가합니다.",
		pl = "Zwiększa otrzymywaną liczbę kropel krwi (używanych do nabywania przedmiotów i przelosowywania ich).",
		ptBR = "Aumenta a chance de encontrar corpúsculos (utilizados para a compra e revigoramento de itens).",
		zhCN = "提高血细胞的掉落率（用于购买、 刷新物品）。 "
	},
	stat_name_xp_on_death = {
		de = "Beim Tod verbündeter Einheiten werden Korpuskel <img=HUD:xp_icon,icon_size/> fallen gelassen",
		en = "Падение кровяной крупицы <img=HUD:xp_icon,icon_size/> при смерти союзника",
		es = "Aparición de corpúsculos <img=HUD:xp_icon,icon_size/> al morir un aliado",
		fr = "Apparition de corpuscules <img=HUD:xp_icon,icon_size/> à la mort d’un allié",
		ja = "味方の死亡時、 血球<img=HUD:xp_icon,icon_size/>のドロップ",
		ko = "아군 사망 시 혈괴 <img=HUD:xp_icon,icon_size/> 드랍",
		pl = "Otrzymywanie kropel krwi <img=HUD:xp_icon,icon_size/> po śmierci sojuszników",
		ptBR = "Encontrar corpúsculo <img=HUD:xp_icon,icon_size/> na morte de aliado",
		zhCN = "友方死亡时掉落血细胞 <img=HUD:xp_icon,icon_size/>"
	},
	stat_description_xp_on_death = {
		de = "Verbündete Einheiten lassen beim Tod Korpuskel fallen",
		en = "Союзные юниты оставляют кровяные крупицы после смерти",
		es = "Las unidades aliadas sueltan corpúsculos al morir.",
		fr = "Les unités alliées abandonnent des corpuscules une fois éliminées.",
		ja = "味方ユニットが死亡時、 血球をドロップする。 ",
		ko = "아군 유닛이 사망 시 혈괴를 드랍합니다.",
		pl = "Sojusznicy dają krople krwi, gdy umrą",
		ptBR = "Unidades aliadas deixarão corpúsculos ao morrerem",
		zhCN = "友方单位死亡时， 掉落血细胞。 "
	},
	stat_name_money_multiplier = {
		de = "Dukaten <img=HUD:money_icon,icon_size/> Beute-Multiplikator",
		en = "Множитель выпадения дукатов <img=HUD:money_icon,icon_size/>",
		es = "Multiplicador de ducados <img=HUD:money_icon,icon_size/>",
		fr = "Multiplicateur d’apparition de ducats <img=HUD:money_icon,icon_size/>",
		ja = "ダカット<img=HUD:money_icon,icon_size/>ドロップ倍率",
		ko = "두카트 <img=HUD:money_icon,icon_size/> 드랍 확률 배율",
		pl = "Mnożnik otrzymywania dukatów <img=HUD:money_icon,icon_size/>",
		ptBR = "Multiplicador de Ducados <img=HUD:money_icon,icon_size/> encontrados",
		zhCN = "达卡金币 <img=HUD:money_icon,icon_size/> 掉落加成"
	},
	stat_description_money_multiplier = {
		de = "Erhöht die Rate, mit denen Dukaten (für den Kauf und Neuwürfeln von Einheiten) fallen gelassen werden.",
		en = "Повышает шанс выпадения дукатов (используются для покупки и обновления бойцов отряда).",
		es = "Aumenta la frecuencia de aparición de ducados (utilizados para comprar y reintentar miembros del pelotón).",
		fr = "Augmente le taux d’apparition des ducats (utilisés pour acheter et regénérer les membres d’escouade).",
		ja = "ダカット（部隊員の購入とリロールに使える）のドロップ率が上がる。 ",
		ko = "두카트 (분대원 고용 및 목록 갱신에 사용) 드랍 확률이 증가합니다.",
		pl = "Zwiększa liczbę otrzymywanych dukatów (używanych do nabywania jednostek i przelosowywania ich).",
		ptBR = "Aumenta a frequência em que os ducados são encontrados (utilizados para a compra e revigoramento de membros da equipe).",
		zhCN = "提高达卡金币的掉落率（用于购买、 刷新战队成员）。 "
	},
	stat_name_money_on_death = {
		de = "Beim Tod verbündeter Einheiten werden Dukaten <img=HUD:money_icon,icon_size/> fallen gelassen",
		en = "Падение дуката <img=HUD:money_icon,icon_size/> при смерти союзника",
		es = "Aparición de ducados <img=HUD:money_icon,icon_size/> al morir un aliado",
		fr = "Apparition de ducats <img=HUD:money_icon,icon_size/> à la mort d’un allié",
		ja = "味方の死亡時、 ダカット<img=HUD:money_icon,icon_size/>ドロップ",
		ko = "아군이 사망 시 두카트 <img=HUD:money_icon,icon_size/> 드랍",
		pl = "Otrzymywanie dukatów <img=HUD:money_icon,icon_size/> po śmierci sojuszników",
		ptBR = "Ducados <img=HUD:money_icon,icon_size/> deixados em morte aliada",
		zhCN = "友方死亡时掉落达卡金币 <img=HUD:money_icon,icon_size/>"
	},
	stat_description_money_on_death = {
		de = "Verbündete Einheiten lassen beim Tod Dukaten fallen",
		en = "Союзные юниты оставляют дукаты после смерти",
		es = "Las unidades aliadas sueltan ducados al morir.",
		fr = "Les unités alliées abandonnent des ducats une fois éliminées.",
		ja = "味方ユニットが死亡時、 ダカットをドロップする。 ",
		ko = "아군 유닛이 사망시 두카트를 드랍합니다.",
		pl = "Sojusznicy dają dukaty, gdy umrą",
		ptBR = "As unidades aliadas deixam ducados ao morrerem",
		zhCN = "友方单位死亡时， 掉落达卡金币。 "
	},
	stat_name_threat_rate_multiplier = {
		de = "Bedrohungsraten-Multiplikator",
		en = "Множитель роста угрозы",
		es = "Multiplicador de amenaza",
		fr = "Multiplicateur de dangerosité",
		ja = "脅威速度倍率",
		ko = "위험도 배율",
		pl = "Mnożnik poziomu zagrożenia",
		ptBR = "Multiplicador da taxa de ameaça",
		zhCN = "威胁值速度加成"
	},
	stat_description_threat_rate_multiplier = {
		de = "Erhöht die Rate, mit der die Bedrohung des Dungeons steigt.",
		en = "Повышает скорость роста угрозы в подземелье.",
		es = "Aumenta la velocidad a la que aumenta el nivel de amenaza de la mazmorra.",
		fr = "Augmente la vitesse avec laquelle la dangerosité du donjon augmente.",
		ja = "ダンジョンの脅威の上昇速度が増加する。 ",
		ko = "던전의 위험도가 더 빠르게 증가합니다.",
		pl = "Zwiększa to, jak szybko wzrasta poziom zagrożenia.",
		ptBR = "Aumenta a taxa em que a ameaça da masmorra é aumentada.",
		zhCN = "提高地城威胁值的上涨速度。 "
	},
	stat_name_armor = {
		de = "Rüstung",
		en = "Броня",
		es = "Armadura",
		fr = "Armure",
		ja = "アーマー",
		ko = "방어력",
		pl = "Pancerz",
		ptBR = "Armadura",
		zhCN = "护甲"
	},
	stat_description_armor = {
		de = "Rüstung verringert Schaden abhängig von der Treffergröße. 25 Rüstung reduzieren 20 Schaden um 20 %, aber 10 Schaden um 33,3 %. Mit steigender Rüstung nimmt die Wirkung ab: 50 Rüstung reduzieren 20 Schaden um 33,3 % und 10 Schaden um 50 %.",
		en = "Броня снижает входящий урон по нарастающим порогам. Первые 500 брони уменьшают урон вдвое, следующие 1000 уменьшают его еще вдвое и так далее.",
		es = "La armadura reduce el daño según el tamaño del golpe. 25 de armadura reducen 20 de daño en un 20 %, pero reducen 10 de daño en un 33,3 %. El efecto disminuye a medida que aumenta la armadura: 50 de armadura reducen 20 de daño en un 33,3 % y 10 de daño en un 50 %.",
		fr = "L’armure réduit les dégâts en fonction de la taille du coup. 25 points d’armure réduisent 20 points de dégâts de 20 %, mais réduisent 10 points de dégâts de 33,3 %. L’effet diminue avec l’augmentation de l’armure : 50 points d’armure réduisent 20 points de dégâts de 33,3 % et 10 points de dégâts de 50 %.",
		ja = "アーマーはダメージ量に応じて被ダメージを軽減する。 25アーマーで20ダメージは20%軽減されるが、 10ダメージは33.3%軽減される。 アーマーが増えるにつれて効果は減衰する。 50アーマーでは20ダメージは33.3%軽減され、 10ダメージは50%軽減される。 ",
		ko = "방어력은 피해량에 따라 피해를 감소시킵니다. 방어력 25는 피해량 20을 20% 감소시키지만, 피해량 10은 33.3% 감소시킵니다. 방어력이 증가할수록 효과는 감소합니다: 방어력 50은 피해량 20을 33.3% 감소시키고, 피해량 10은 50% 감소시킵니다.",
		pl = "Pancerz zmniejsza obrażenia w zależności od siły trafienia. 25 punktów pancerza zmniejsza 20 obrażeń o 20%, ale 10 obrażeń o 33,3%. Wraz ze wzrostem pancerza efekt maleje: 50 punktów pancerza zmniejsza 20 obrażeń o 33,3% oraz 10 obrażeń o 50%.",
		ptBR = "A armadura reduz o dano com base no tamanho do golpe. 25 de armadura reduzem 20 de dano em 20%, mas reduzem 10 de dano em 33,3%. O efeito diminui conforme a armadura aumenta: 50 de armadura reduzem 20 de dano em 33,3% e 10 de dano em 50%.",
		zhCN = "护甲根据伤害数值来减少伤害。 25点护甲可使20点伤害降低20%， 但可使10点伤害降低33.3%。 随着护甲增加， 其效果会递减： 50点护甲可使20点伤害降低33.3%， 并使10点伤害降低50%。 "
	},
	stat_name_raw_armor = {
		de = "Rüstung",
		en = "Броня",
		es = "Armadura",
		fr = "Armure",
		ja = "アーマー",
		ko = "방어력",
		pl = "Pancerz",
		ptBR = "Armadura",
		zhCN = "护甲"
	},
	stat_description_raw_armor = {
		de = "Erhöhung von Rüstung um einen festen Wert. Rüstung reduziert erlittenen Schaden. Beeinflusst durch Rüstungsmultiplikator.",
		en = "Фиксированная прибавка к броне. Броня снижает входящий урон. Подвержено влиянию множителя брони.",
		es = "Añade una cantidad determinada de armadura, que reduce el daño sufrido. Esta cantidad se ve afectada por el multiplicador de armadura.",
		fr = "Augmentation fixe de l’armure. L’armure réduit les dégâts subis. Affecté par le multiplicateur d’armure.",
		ja = "アーマーが一定量増加する。 アーマーは被ダメージを減少する。 これはアーマー倍率の影響を受ける。 ",
		ko = "방어력이 일정치 증가합니다. 방어력은 받는 대미지를 줄여줍니다. 방어력 배율에 영향을 받습니다.",
		pl = "Dodaje określoną wartość pancerza. Pancerz zmniejsza otrzymywane obrażenia. Wpływa na niego mnożnik pancerza.",
		ptBR = "Aumento fixo na armadura. A armadura reduz o dano iminente. É afetada pelo multiplicador de armadura.",
		zhCN = "固定护甲加值。 护甲能减免所受伤害。 受护甲加成影响。 "
	},
	stat_name_tag_raw_armor = {
		de = "Rüstung",
		en = "Броня",
		es = "Armadura",
		fr = "Armure",
		ja = "アーマー",
		ko = "방어력",
		pl = "Pancerz",
		ptBR = "Armadura",
		zhCN = "护甲"
	},
	stat_description_tag_raw_armor = {
		de = "Erhöhung von Rüstung um einen festen Wert. Rüstung reduziert erlittenen Schaden. Beeinflusst durch Rüstungsmultiplikator.",
		en = "Фиксированная прибавка к броне. Броня снижает входящий урон. Подвержено влиянию множителя брони.",
		es = "Añade una cantidad determinada de armadura, que reduce el daño sufrido. Esta cantidad se ve afectada por el multiplicador de armadura.",
		fr = "Augmentation fixe de l’armure. L’armure réduit les dégâts subis. Affecté par le multiplicateur d’armure.",
		ja = "アーマーが一定量増加する。 アーマーは被ダメージを減少する。 これはアーマー倍率の影響を受ける。 ",
		ko = "방어력이 일정치 증가합니다. 방어력은 받는 대미지를 줄여줍니다. 방어력 배율에 영향을 받습니다.",
		pl = "Dodaje określoną wartość pancerza. Pancerz zmniejsza otrzymywane obrażenia. Wpływa na niego mnożnik pancerza.",
		ptBR = "Aumento fixo na armadura. A armadura reduz o dano iminente. É afetada pelo multiplicador de armadura.",
		zhCN = "固定护甲加值。 护甲能减免所受伤害。 受护甲加成影响。 "
	},
	stat_name_armor_multiplier = {
		de = "Rüstungsmultiplikator",
		en = "Множитель брони",
		es = "Multiplicador de armadura",
		fr = "Multiplicateur d’armure",
		ja = "アーマー倍率",
		ko = "방어력 배율",
		pl = "Mnożnik pancerza",
		ptBR = "Multiplicador de armadura",
		zhCN = "护甲加成"
	},
	stat_description_armor_multiplier = {
		de = "%-Erhöhung des Rüstungsbasiswerts und festen Rüstungserhöhungen.",
		en = "% прибавка к базовой броне и фиксированным бонусам к броне.",
		es = "Aumenta un porcentaje de la armadura base y también de los aumentos de armadura.",
		fr = "Augmentation (en %) de la valeur d’armure de base et augmentations fixes de l’armure.",
		ja = "基礎アーマーとアーマーの固定増加分を一定パーセント増加する。 ",
		ko = "기본 방어력이 % 증가하며, 일정수치만큼 증가합니다.",
		pl = "% więcej bazowej i dodanej wartości pancerza.",
		ptBR = "% que aumenta a armadura base e o aumento fixo da armadura.",
		zhCN = "按百分比提高基础护甲和固定护甲加值。 "
	},
	stat_name_tag_armor_multiplier = {
		de = "Rüstungsmultiplikator",
		en = "Множитель брони",
		es = "Multiplicador de armadura",
		fr = "Multiplicateur d’armure",
		ja = "アーマー倍率",
		ko = "방어력 배율",
		pl = "Mnożnik pancerza",
		ptBR = "Multiplicador de armadura",
		zhCN = "护甲加成"
	},
	stat_description_tag_armor_multiplier = {
		de = "%-Erhöhung des Rüstungsbasiswerts und feste Rüstungserhöhung für Einheiten mit einer bestimmten Marke.",
		en = "% прибавка к базовой броне и фиксированным бонусам к броне у юнитов с указанным тегом.",
		es = "Aumenta un porcentaje de la armadura base y también de los aumentos de armadura para unidades de una etiqueta específica.",
		fr = "Augmentation (en %) de la valeur d’armure de base et augmentations fixes des valeurs d’armure pour les unités ayant un attribut spécifique.",
		ja = "特定タグを持つユニットの基礎アーマーとアーマーの固定増加分を一定パーセント増加する。 ",
		ko = "특정 태그를 가진 유닛의 기본 방어력 및 방어력 증가량이 % 고정적으로 증가합니다.",
		pl = "% więcej bazowej i dodanej wartości pancerza dla jednostek z określonym tagiem.",
		ptBR = "% de aumento à armadura base e os aumentos fixos na armadura para as unidades de uma marcação específica.",
		zhCN = "按百分比提高特定标签单位的基础护甲和固定护甲加值。 "
	},
	stat_name_upgrade_group_armor_multiplier = {
		de = "Rüstungsmultiplikator",
		en = "Множитель брони",
		es = "Multiplicador de armadura",
		fr = "Multiplicateur d’armure",
		ja = "アーマー倍率",
		ko = "방어력 배율",
		pl = "Mnożnik pancerza",
		ptBR = "Multiplicador de armadura",
		zhCN = "护甲加成"
	},
	stat_description_upgrade_group_armor_multiplier = {
		de = "%-Erhöhung des Rüstungsbasiswerts und feste Rüstungserhöhung für bestimmte Einheitentypen.",
		en = "% прибавка к базовой броне и фиксированным бонусам к броне у юнитов определенного типа.",
		es = "Aumenta un porcentaje de la armadura base y también de los aumentos de armadura para unidades de un tipo específico.",
		fr = "Augmentation (en %) de la valeur d’armure de base et augmentations fixes des valeurs d’armure pour les unités d’un type spécifique.",
		ja = "特定のユニットタイプの基礎アーマーとアーマーの固定増加分を一定パーセント増加する。 ",
		ko = "특정 유형의 유닛의 기본 방어력이 % 고정적으로 증가합니다.",
		pl = "% więcej bazowej i dodanej wartości pancerza dla określonego typu jednostek.",
		ptBR = "% de aumento à armadura base e os aumentos fixos na armadura para tipos de unidades específicas.",
		zhCN = "按百分比提高特定类型单位的基础护甲和固定护甲加值。 "
	},
	stat_name_armor_pierce = {
		de = "Panzerbruch",
		en = "Пробивание брони",
		es = "Perforación de armadura",
		fr = "Perce-armures",
		ja = "アーマー貫通",
		ko = "방어 관통",
		pl = "Przeszycie pancerza",
		ptBR = "Perfuração de armadura",
		zhCN = "破甲"
	},
	stat_description_armor_pierce = {
		de = "%-Reduktion des Rüstungswerts eines anvisierten Gegners.",
		en = "% снижения значения брони у цели.",
		es = "Se reduce un porcentaje de la armadura del enemigo objetivo.",
		fr = "Réduction (en %) de la valeur d’armure des unités ennemies cibles.",
		ja = "対象の敵のアーマー値を一定パーセント減少する。 ",
		ko = "타겟으로 설정한 적의 방어력이 % 감소합니다.",
		pl = "% zmniejszenia wartości pancerza wrogiego celu.",
		ptBR = "% que reduz o valor da armadura do inimigo-alvo.",
		zhCN = "目标敌方护甲值下降的百分比。 "
	},
	stat_name_armor_to_thorns = {
		de = "Dornenrüstung",
		en = "Колючая броня",
		es = "Armadura de espinas",
		fr = "Armure à épines",
		ja = "トゲアーマー",
		ko = "가시 갑옷",
		pl = "Pancerz pokryty kolcami",
		ptBR = "Armadura espinhosa",
		zhCN = "荆棘护甲"
	},
	stat_description_armor_to_thorns = {
		de = "% des Rüstungswerts einer Einheit, der zu <color=highlight>Dornen</color> <img=stack_icons:thorns,icon_size/>-Schaden hinzugefügt wird.",
		en = "% от значения брони юнита добавляется к урону от <color=highlight>Шипов</color> <img=stack_icons:thorns,icon_size/>",
		es = "Un porcentaje de la armadura de la unidad se añade al daño por <color=highlight>espinas</color> <img=stack_icons:thorns,icon_size/>.",
		fr = "Un % de la valeur d’armure de l’unité est ajouté aux dégâts des <color=highlight>Épines</color> <img=stack_icons:thorns,icon_size/>.",
		ja = "ユニットのアーマー値の割合が<color=highlight>トゲ</color> <img=stack_icons:thorns,icon_size/>ダメージに追加される。 ",
		ko = "유닛 방어력의 %가 <color=highlight>가시</color> <img=stack_icons:thorns,icon_size/> 대미지에 추가됩니다.",
		pl = "% wartości pancerza jednostki zostaje dodane do obrażeń z <color=highlight>kolców</color> <img=stack_icons:thorns,icon_size/>.",
		ptBR = "% do valor da armadura da unidade é adicionado ao dano dos <color=highlight>Espinhos</color> <img=stack_icons:thorns,icon_size/>",
		zhCN = "单位护甲值换算至<color=highlight>荆棘</color> <img=stack_icons:thorns,icon_size/> 伤害的百分比。 "
	},
	stat_name_thorns_multiplier = {
		de = "Dornen Schadensmultiplikator",
		en = "Множитель урона от шипов",
		es = "Multiplicador de daño de espinas",
		fr = "Multiplicateur de dégâts des épines",
		ja = "トゲダメージ倍率",
		ko = "가시 대미지 배율",
		pl = "Mnożnik obrażeń z kolców",
		ptBR = "Multiplicador de dano dos espinhos",
		zhCN = "荆棘伤害加成"
	},
	stat_description_thorns_multiplier = {
		de = "Erhöht den von <color=highlight>Dornen</color> <img=stack_icons:thorns,icon_size/>, verursachten Schaden, inklusive jedes <color=highlight>Dornen</color> Basisschadens.",
		en = "Повышает урон от <color=highlight>Шипов</color> <img=stack_icons:thorns,icon_size/>, включая любые прибавки к базовому урону <color=highlight>Шипов</color>.",
		es = "Aumenta el daño infligido por las <color=highlight>espinas</color> <img=stack_icons:thorns,icon_size/>, incluyendo cualquier aumento del daño base de las <color=highlight>espinas</color>.",
		fr = "Augmente les dégâts infligés par les <color=highlight>Épines</color> <img=stack_icons:thorns,icon_size/>, incluant toute augmentation aux dégâts de base des <color=highlight>Épines</color>.",
		ja = "<color=highlight>トゲ</color> <img=stack_icons:thorns,icon_size/>で与えるダメージが増加する。 これには<color=highlight>トゲ</color>の基礎ダメージへの追加分も含まれる。 ",
		ko = "<color=highlight>가시</color> <img=stack_icons:thorns,icon_size/>에 의한 대미지가 증가합니다. 또한 <color=highlight>가시</color>의 기본 대미지 또한 증가합니다.",
		pl = "Zwiększa obrażenia zadawane przez <color=highlight>kolce</color> <img=stack_icons:thorns,icon_size/>, w tym również wszystkie dodatki do bazowych obrażeń od <color=highlight>kolców</color>.",
		ptBR = "Aumenta o dano causado pelos <color=highlight>Espinhos</color> <img=stack_icons:thorns,icon_size/>, incluindo qualquer aumento para o dano base dos <color=highlight>Espinhos</color>.",
		zhCN = "提高<color=highlight>荆棘</color> <img=stack_icons:thorns,icon_size/> 造成的伤害， 包括所有对 <color=highlight>荆棘</color> 基础伤害的加值。 "
	},
	stat_name_dodge_bypass = {
		de = "Ausweichen <img=damage_icon:icon_dodge,icon_size/> Umgehung",
		en = "Игнор уклонения <img=damage_icon:icon_dodge,icon_size/>",
		es = "Ignorar esquiva <img=damage_icon:icon_dodge,icon_size/>",
		fr = "Anti-esquive <img=damage_icon:icon_dodge,icon_size/>",
		ja = "回避<img=damage_icon:icon_dodge,icon_size/>無視",
		ko = "회피 <img=damage_icon:icon_dodge,icon_size/> 무력화",
		pl = "Anulowanie uniku <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Ignorar a esquiva <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "无视闪避 <img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_description_dodge_bypass = {
		de = "% Chance gegnerisches Ausweichen zu ignorieren.",
		en = "% шанс проигнорировать уклонение врага.",
		es = "Hay una probabilidad de cancelar la esquiva del enemigo.",
		fr = "% de probabilité de faire échouer l’esquive ennemie.",
		ja = "敵の回避を無効にする確率。 ",
		ko = "% 확률로 적의 회피를 무력화합니다.",
		pl = "% szans na anulowanie uniku wroga.",
		ptBR = "% de chance de cancelar a esquiva inimiga.",
		zhCN = "无视敌方闪避的几率。 "
	},
	stat_name_dodge_raw = {
		de = "Ausweichen <img=damage_icon:icon_dodge,icon_size/> (fester Wert)",
		en = "Уклонение <img=damage_icon:icon_dodge,icon_size/> (фикс.)",
		es = "Esquiva <img=damage_icon:icon_dodge,icon_size/> (cantidad fija)",
		fr = "Esquive <img=damage_icon:icon_dodge,icon_size/> (fixe)",
		ja = "回避率<img=damage_icon:icon_dodge,icon_size/>（固定）",
		ko = "회피 <img=damage_icon:icon_dodge,icon_size/> (고정)",
		pl = "Unik <img=damage_icon:icon_dodge,icon_size/> (stały)",
		ptBR = "Esquiva <img=damage_icon:icon_dodge,icon_size/> (fixa)",
		zhCN = "闪避率 <img=damage_icon:icon_dodge,icon_size/>（固定值）"
	},
	stat_description_dodge_raw = {
		de = "Fügt Ausweich-Chance einen festen Wert hinzu.",
		en = "Добавляет фиксированную прибавку к шансу уклонения. Подвержено влиянию множителя шанса уклонения.",
		es = "Añade una cantidad determinada a la probabilidad de esquivar golpes.",
		fr = "Ajoute une augmentation fixe à la probabilité d’esquive.",
		ja = "回避率に固定ダメージを追加する。 ",
		ko = "회피 확률이 일정량 증가합니다.",
		pl = "Dodaje określoną wartość do szansy na unik.",
		ptBR = "Adiciona um aumento fixo de chance de esquiva.",
		zhCN = "提高固定闪避率加值。 "
	},
	stat_name_evasion = {
		de = "Ausweichwert <img=damage_icon:icon_dodge,icon_size/>",
		en = "Уклонение <img=damage_icon:icon_dodge,icon_size/>",
		es = "Evasión <img=damage_icon:icon_dodge,icon_size/>",
		fr = "Évasion <img=damage_icon:icon_dodge,icon_size/>",
		ja = "回避性能<img=damage_icon:icon_dodge,icon_size/>",
		ko = "회피 성능 <img=damage_icon:icon_dodge,icon_size/>",
		pl = "Ewazja <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Evasão <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "闪避值 <img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_description_evasion = {
		de = "Verändert die Ausweichchance einer Einheit, indem Basis-Ausweichen und feste Boni erhöht werden. Stärker bei Einheiten mit hoher Ausweichchance. Der Effekt nimmt mit steigendem Ausweichwert ab.",
		en = "Изменяет шанс уклонения юнита, повышая его базовое уклонение и фиксированные бонусы. Сильнее действует на юнитов с высоким уклонением. Эффект уменьшается по мере роста уклонения.",
		es = "Modifica la probabilidad de esquiva de una unidad aumentando su esquiva base más las bonificaciones fijas. Es más potente en unidades con alta esquiva. Los efectos disminuyen al aumentar la Evasión.",
		fr = "Modifie la probabilité d’esquive d’une unité en augmentant son esquive de base ainsi que les bonus fixes. Plus puissant sur les unités avec une forte esquive. Les effets diminuent à mesure que l’Évasion augmente.",
		ja = "ユニットの回避率を変化させ、 基礎回避率と固定ボーナスを加算した値を増加させる。 高い回避率を持つユニットほど効果が高い。 回避性能が上がるほど効果は減少する。 ",
		ko = "유닛의 회피 확률을 조정하여 기본 회피율과 고정 보너스를 증가시킵니다. 높은 회피율의 유닛에게 더 강력합니다. 회피 성능이 증가할수록 효과는 감소합니다.",
		pl = "Modyfikuje szansę uniku jednostki, zwiększając jej bazowy unik oraz premie stałe. Silniejsze u jednostek z wysokim unikiem. Efekty maleją wraz ze wzrostem Ewazji.",
		ptBR = "Modifica a chance de esquiva de uma unidade aumentando sua esquiva base mais bônus fixos. Mais forte em unidades com alta esquiva. Os efeitos diminuem com o aumento da Evasão.",
		zhCN = "调整单位的闪避率， 提高其基础闪避率与固定加成后的数值。 对高闪避单位效果更强。 随着闪避值提高， 效果会递减。 "
	},
	stat_name_tag_evasion = {
		de = "Ausweichen <img=damage_icon:icon_dodge,icon_size/> (skalierend)",
		en = "Уклонение <img=damage_icon:icon_dodge,icon_size/>",
		es = "Aumento de esquiva <img=damage_icon:icon_dodge,icon_size/>",
		fr = "Augmentation proportionnelle de l’esquive <img=damage_icon:icon_dodge,icon_size/>",
		ja = "回避率<img=damage_icon:icon_dodge,icon_size/>調整",
		ko = "회피 <img=damage_icon:icon_dodge,icon_size/> 증감치 조정",
		pl = "Skalowanie uniku <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Escala de esquiva <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "闪避率 <img=damage_icon:icon_dodge,icon_size/> 增幅"
	},
	stat_description_tag_evasion = {
		de = "Verändert die Ausweichchance einer Einheit, indem Basis-Ausweichen und feste Boni erhöht werden. Stärker bei Einheiten mit hoher Ausweichchance. Der Effekt nimmt mit steigendem Ausweichwert ab.",
		en = "Изменяет шанс уклонения юнита, повышая его базовое уклонение и фиксированные бонусы. Сильнее действует на юнитов с высоким уклонением. Эффект уменьшается по мере роста уклонения.",
		es = "Modifica la probabilidad de esquiva de una unidad aumentando su esquiva base más las bonificaciones fijas. Es más potente en unidades con alta esquiva. Los efectos disminuyen al aumentar la Evasión.",
		fr = "Modifie la probabilité d’esquive d’une unité en augmentant son esquive de base ainsi que les bonus fixes. Plus puissant sur les unités avec une forte esquive. Les effets diminuent à mesure que l’Évasion augmente.",
		ja = "ユニットの回避率を変化させ、 基礎回避率と固定ボーナスを加算した値を増加させる。 高い回避率を持つユニットほど効果が高い。 回避性能が上がるほど効果は減少する。 ",
		ko = "유닛의 회피 확률을 조정하여 기본 회피율과 고정 보너스를 증가시킵니다. 높은 회피율의 유닛에게 더 강력합니다. 회피 성능이 증가할수록 효과는 감소합니다.",
		pl = "Modyfikuje szansę uniku jednostki, zwiększając jej bazowy unik oraz premie stałe. Silniejsze u jednostek z wysokim unikiem. Efekty maleją wraz ze wzrostem Ewazji.",
		ptBR = "Modifica a chance de esquiva de uma unidade aumentando sua esquiva base mais bônus fixos. Mais forte em unidades com alta esquiva. Os efeitos diminuem com o aumento da Evasão.",
		zhCN = "调整单位的闪避率， 提高其基础闪避率与固定加成后的数值。 对高闪避单位效果更强。 随着闪避值提高， 效果会递减。 "
	},
	stat_name_gain_health_on_dodge = {
		de = "Erhält beim Ausweichen <img=damage_icon:icon_dodge,icon_size/> Leben",
		en = "Восстановление здоровья при уклонении <img=damage_icon:icon_dodge,icon_size/>",
		es = "Obtener salud al esquivar <img=damage_icon:icon_dodge,icon_size/>",
		fr = "Confère des PV lors d’une esquive <img=damage_icon:icon_dodge,icon_size/>",
		ja = "回避<img=damage_icon:icon_dodge,icon_size/>時のHP獲得",
		ko = "회피 <img=damage_icon:icon_dodge,icon_size/>시 체력 회복",
		pl = "Zdobycie zdrowia przy uniku <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Ganho de saúde na esquiva <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "闪避时恢复生命值 <img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_description_gain_health_on_dodge = {
		de = "Wenn eine Einheit einem Angriff ausweicht, erhält sie % ihres max. Lebens zurück.",
		en = "Каждый раз, когда юнит уклоняется от атаки, он восстанавливает % от своего максимального здоровья.",
		es = "Cuando una unidad esquiva un ataque, recupera un porcentaje de su salud máxima.",
		fr = "Lorsqu’une unité esquive une attaque, elle récupère un % de son maximum de PV.",
		ja = "ユニットが攻撃を回避すると、 いつでもそのユニットの最大HPの一定パーセントを回復する。 ",
		ko = "유닛이 공격을 회피할 때마다, 최대 체력의 %를 회복합니다.",
		pl = "Gdy jednostka uniknie ataku, odzyska % swojego maksymalnego zdrowia.",
		ptBR = "Sempre que uma unidade se esquivar de um ataque, ela irá recuperar % de sua saúde máxima.",
		zhCN = "单位每次闪避攻击时， 恢复其最大生命值的一定比例。 "
	},
	stat_name_stack_length_multiplier = {
		de = "Multiplikator-Dauer",
		en = "Множитель длительности",
		es = "Multiplicador de duración",
		fr = "Multiplicateur de durée",
		ja = "持続時間倍率",
		ko = "지속시간 배율",
		pl = "Mnożnik czasu trwania",
		ptBR = "Multiplicador de duração",
		zhCN = "持续时间加成"
	},
	stat_description_stack_length_multiplier = {
		de = "Erhöht die Dauer eines bestimmten Stapels.",
		en = "Увеличивает длительность указанного эффекта.",
		es = "Aumenta la duración de una acumulación específica.",
		fr = "Augmente la durée d’un cumul spécifique.",
		ja = "特定スタックの持続時間が延びる。 ",
		ko = "특정 스택의 유지시간이 증가합니다.",
		pl = "Wydłuża czas trwania danego efektu.",
		ptBR = "Aumenta a duração de um acúmulo específico.",
		zhCN = "延长特定叠加状态的持续时间。 "
	},
	stat_name_good_stack_length_multiplier = {
		de = "Gute Stapel-Dauer-Multiplikator",
		en = "Множитель длительности положительных эффектов",
		es = "Multiplicador de duración de acumulaciones positivas",
		fr = "Multiplicateur de durée des effets positifs",
		ja = "良性スタック持続時間倍率",
		ko = "버프 지속 시간 배율",
		pl = "Mnożnik czasu trwania pozytywnych efektów",
		ptBR = "Multiplicador da duração de efeitos positivos",
		zhCN = "正面状态持续时间加成"
	},
	stat_description_good_stack_length_multiplier = {
		de = "Verlängert die Dauer aller positiven Stapel bei verbündeten Einheiten.",
		en = "Увеличивает длительность всех положительных эффектов, наложенных на союзных юнитов.",
		es = "Aumenta la duración de todas las acumulaciones positivas aplicadas a unidades aliadas.",
		fr = "Augmente la durée de tous les effets positifs appliqués aux unités alliées.",
		ja = "味方ユニットに付与されるすべての良性スタックの持続時間が延びる。 ",
		ko = "아군 유닛에게 적용되는 모든 버프의 지속 시간을 증가시킵니다.",
		pl = "Wydłuża czas trwania wszystkich pozytywnych efektów zadanych jednostkom sojuszniczym.",
		ptBR = "Aumenta a duração de todos os efeitos positivos aplicados às unidades aliadas.",
		zhCN = "延长施加于友方单位的所有正面状态的持续时间。 "
	},
	stat_name_bad_stack_length_multiplier = {
		de = "Schlechte Stapel-Dauer-Multiplikator",
		en = "Множитель длительности отрицательных эффектов",
		es = "Multiplicador de duración de acumulaciones negativas",
		fr = "Multiplicateur de durée des effets négatifs",
		ja = "悪性スタック持続時間倍率",
		ko = "디버프 지속 시간 배율",
		pl = "Mnożnik czasu trwania negatywnych efektów",
		ptBR = "Multiplicador da duração de efeitos negativos",
		zhCN = "负面状态持续时间加成"
	},
	stat_description_bad_stack_length_multiplier = {
		de = "Verlängert die Dauer aller negativen Stapel bei verbündeten Einheiten.",
		en = "Увеличивает длительность всех отрицательных эффектов, наложенных на союзных юнитов.",
		es = "Aumenta la duración de todas las acumulaciones negativas aplicadas a unidades aliadas.",
		fr = "Augmente la durée de tous les effets négatifs appliqués aux unités alliées.",
		ja = "味方ユニットに付与されるすべての悪性スタックの持続時間が延びる。 ",
		ko = "아군 유닛에게 적용되는 모든 디버프의 지속 시간을 증가시킵니다.",
		pl = "Wydłuża czas trwania wszystkich negatywnych efektów zadanych jednostkom sojuszniczym.",
		ptBR = "Aumenta a duração de todos os efeitos negativos aplicados às unidades aliadas.",
		zhCN = "延长施加于友方单位的所有负面状态的持续时间。 "
	},
	stat_name_enemy_good_stack_length_multiplier = {
		de = "Gegnerische gute Stapel-Dauer-Multiplikator",
		en = "Множитель длительности положительных эффектов врагов",
		es = "Multiplicador de duración de acumulaciones positivas de enemigos",
		fr = "Multiplicateur de durée des effets positifs (ennemis)",
		ja = "敵の良性スタック持続時間倍率",
		ko = "적 유닛 버프 지속 시간 배율",
		pl = "Mnożnik czasu trwania pozytywnych efektów (wrogowie)",
		ptBR = "Multiplicador da duração de efeitos positivos em inimigos",
		zhCN = "敌方正面状态持续时间加成"
	},
	stat_description_enemy_good_stack_length_multiplier = {
		de = "Verlängert die Dauer aller positiven Stapel bei gegnerischen Einheiten.",
		en = "Увеличивает длительность всех положительных эффектов, наложенных на вражеских юнитов.",
		es = "Aumenta la duración de todas las acumulaciones positivas aplicadas a unidades enemigas.",
		fr = "Augmente la durée de tous les effets positifs appliqués aux unités ennemies.",
		ja = "敵ユニットに付与されるすべての良性スタックの持続時間が延びる。 ",
		ko = "적 유닛에게 적용되는 모든 버프의 지속 시간을 증가시킵니다.",
		pl = "Wydłuża czas trwania wszystkich pozytywnych efektów zadanych jednostkom wroga.",
		ptBR = "Aumenta a duração de todos os efeitos positivos aplicados às unidades inimigas.",
		zhCN = "延长施加于敌方单位的所有正面状态的持续时间。 "
	},
	stat_name_enemy_bad_stack_length_multiplier = {
		de = "Gegnerische schlechte Stapel-Dauer-Multiplikator",
		en = "Множитель длительности отрицательных эффектов врагов",
		es = "Multiplicador de duración de acumulaciones negativas de enemigos",
		fr = "Multiplicateur de durée des effets négatifs (ennemis)",
		ja = "敵の悪性スタック持続時間倍率",
		ko = "적 유닛 디버프 지속 시간 배율",
		pl = "Mnożnik czasu trwania negatywnych efektów (wrogowie)",
		ptBR = "Multiplicador da duração de efeitos negativos em inimigos",
		zhCN = "敌方负面状态持续时间加成"
	},
	stat_description_enemy_bad_stack_length_multiplier = {
		de = "Verlängert die Dauer aller negativen Stapel bei gegnerischen Einheiten.",
		en = "Увеличивает длительность всех отрицательных эффектов, наложенных на вражеских юнитов.",
		es = "Aumenta la duración de todas las acumulaciones negativas aplicadas a unidades enemigas.",
		fr = "Augmente la durée de tous les effets négatifs appliqués aux unités ennemies.",
		ja = "敵ユニットに付与されるすべての悪性スタックの持続時間が延びる。 ",
		ko = "적 유닛에게 적용되는 모든 디버프의 지속 시간을 증가시킵니다.",
		pl = "Wydłuża czas trwania wszystkich negatywnych efektów (wrogowie)",
		ptBR = "Aumenta a duração de todos os efeitos negativos aplicados às unidades inimigas.",
		zhCN = "延长施加于敌方单位的所有负面状态的持续时间。 "
	},
	stat_name_specific_good_stack_length_multiplier = {
		de = "Multiplikator-Dauer",
		en = "Множитель длительности",
		es = "Multiplicador de duración",
		fr = "Multiplicateur de durée",
		ja = "持続時間倍率",
		ko = "지속시간 배율",
		pl = "Mnożnik czasu trwania",
		ptBR = "Multiplicador de duração",
		zhCN = "持续时间加成"
	},
	stat_description_specific_good_stack_length_multiplier = {
		de = "Erhöht die Dauer eines bestimmten Stapels.",
		en = "Увеличивает длительность указанного эффекта.",
		es = "Aumenta la duración de una acumulación específica.",
		fr = "Augmente la durée d’un cumul spécifique.",
		ja = "特定スタックの持続時間が延びる。 ",
		ko = "특정 스택의 유지시간이 증가합니다.",
		pl = "Wydłuża czas trwania danego efektu.",
		ptBR = "Aumenta a duração de um acúmulo específico.",
		zhCN = "延长特定叠加状态的持续时间。 "
	},
	stat_name_specific_bad_stack_length_multiplier = {
		de = "Multiplikator-Dauer",
		en = "Множитель длительности",
		es = "Multiplicador de duración",
		fr = "Multiplicateur de durée",
		ja = "持続時間倍率",
		ko = "지속시간 배율",
		pl = "Mnożnik czasu trwania",
		ptBR = "Multiplicador de duração",
		zhCN = "持续时间加成"
	},
	stat_description_specific_bad_stack_length_multiplier = {
		de = "Erhöht die Dauer eines bestimmten Stapels.",
		en = "Увеличивает длительность указанного эффекта.",
		es = "Aumenta la duración de una acumulación específica.",
		fr = "Augmente la durée d’un cumul spécifique.",
		ja = "特定スタックの持続時間が延びる。 ",
		ko = "특정 스택의 유지시간이 증가합니다.",
		pl = "Wydłuża czas trwania danego efektu.",
		ptBR = "Aumenta a duração de um acúmulo específico.",
		zhCN = "延长特定叠加状态的持续时间。 "
	},
	stat_name_enemy_specific_good_stack_length_multiplier = {
		de = "Gegnerische Multiplikator-Dauer",
		en = "Множитель длительности у врагов",
		es = "Multiplicador de duración enemiga",
		fr = "Multiplicateur de durée (ennemis)",
		ja = "敵の持続時間倍率",
		ko = "적 지속시간 배율",
		pl = "Mnożnik czasu trwania (u wroga)",
		ptBR = "Multiplicador de duração do inimigo",
		zhCN = "敌方持续时间加成"
	},
	stat_description_enemy_specific_good_stack_length_multiplier = {
		de = "Erhöht die Dauer eines bestimmten Stapels, der Gegnern zugefügt wird.",
		en = "Увеличивает длительность указанного эффекта, наложенного на врагов.",
		es = "Aumenta la duración de una acumulación específica aplicada a enemigos.",
		fr = "Augmente la durée d’un cumul spécifique appliqué aux ennemis.",
		ja = "敵に付与された特定スタックの持続時間が延びる。 ",
		ko = "적에게 적용된 특정 스택의 유지 시간이 증가합니다.",
		pl = "Wydłuża czas trwania danego efektu zadanego wrogowi.",
		ptBR = "Aumenta a duração de um acúmulo específico aplicado aos inimigos.",
		zhCN = "延长施加于敌方单位的特定叠加状态的持续时间。 "
	},
	stat_name_enemy_specific_bad_stack_length_multiplier = {
		de = "Gegnerische Multiplikator-Dauer",
		en = "Множитель длительности у врагов",
		es = "Multiplicador de duración enemiga",
		fr = "Multiplicateur de durée (ennemis)",
		ja = "敵の持続時間倍率",
		ko = "적 지속시간 배율",
		pl = "Mnożnik czasu trwania (u wroga)",
		ptBR = "Multiplicador de duração do inimigo",
		zhCN = "敌方持续时间加成"
	},
	stat_description_enemy_specific_bad_stack_length_multiplier = {
		de = "Erhöht die Dauer eines bestimmten Stapels, der Gegnern zugefügt wird.",
		en = "Увеличивает длительность указанного эффекта, наложенного на врагов.",
		es = "Aumenta la duración de una acumulación específica aplicada a enemigos.",
		fr = "Augmente la durée d’un cumul spécifique appliqué aux ennemis.",
		ja = "敵に付与された特定スタックの持続時間が延びる。 ",
		ko = "적에게 적용된 특정 스택의 유지 시간이 증가합니다.",
		pl = "Wydłuża czas trwania danego efektu zadanego wrogowi.",
		ptBR = "Aumenta a duração de um acúmulo específico aplicado a um inimigo.",
		zhCN = "延长施加于敌方单位的特定叠加状态的持续时间。 "
	},
	stat_name_gain_stack_on_respawn = {
		de = "Erhalte einen Stapel bei Wiedererweckung",
		en = "Получение эффекта при возрождении",
		es = "Obtener acumulación al reaparecer",
		fr = "Cumul conféré lors de la réapparition",
		ja = "リスポーン時のスタック増加",
		ko = "부활 시 스택 획득",
		pl = "Otrzymanie pkt efektu przy odrodzeniu",
		ptBR = "Ganho de acúmulo no renascimento",
		zhCN = "复活时获得叠加状态"
	},
	stat_description_gain_stack_on_respawn = {
		de = "Einheiten werden mit einer Anzahl an Stapeln eines bestimmten Typs wiedererweckt. Gilt nicht für Rekrutierung und zwischen Dungeon-Ebenen.",
		en = "Юниты возрождаются с указанным количеством эффектов заданного типа. Не применяется к найму и появлению между этажами подземелья.",
		es = "Las unidades se regeneran con una cantidad de acumulaciones de un tipo determinado. No aplica al reclutamiento ni a la reaparición entre plantas de la mazmorra.",
		fr = "Les unités réapparaissent avec un nombre de cumuls d’un type spécifique. Ne s’applique pas lors du recrutement ni de l’apparition des unités entre chaque niveau du donjon.",
		ja = "特定タイプのスタックを一定数持った状態でユニットがリスポーンする。 これは雇用とダンジョンフロア間のスポーンには適用されない。 ",
		ko = "유닛들이 일정량의 특정 타입 스택을 가지고 부활합니다. 던전 층간에서 고용 및 부활 시에는 적용되지 않습니다.",
		pl = "Jednostki odradzają się z kilkoma pkt konkretnego efektu. Nie dotyczy to rekrutacji i pojawiania się między piętrami lochu.",
		ptBR = "As unidades renascem com um número de acúmulos de um certo tipo. Não é aplicado ao recrutamento e o renascimento entre os andares da masmorra.",
		zhCN = "单位复活时， 自带特定类型、 一定层数的叠加状态。 不适用于地城楼层內的兵种招募与生产。 "
	},
	stat_name_gain_stack_on_dodge = {
		de = "Erhalte einen Stapel beim Ausweichen",
		en = "Получение эффекта при уклонении",
		es = "Obtener acumulación al esquivar",
		fr = "Cumul conféré lors d’une esquive",
		ja = "回避時のスタック獲得",
		ko = "회피 시 스택 획득",
		pl = "Otrzymanie pkt efektu przy uniku",
		ptBR = "Ganho de acúmulo na esquiva",
		zhCN = "闪避时获得叠加状态"
	},
	stat_description_gain_stack_on_dodge = {
		de = "Erhalte beim Ausweichen eines Angriffs <img=damage_icon:icon_dodge,icon_size/> eine Anzahl von Stapeln des Typs zu.",
		en = "При уклонении от атаки <img=damage_icon:icon_dodge,icon_size/> получает указанное количество эффектов заданного типа.",
		es = "Al esquivar un ataque <img=damage_icon:icon_dodge,icon_size/>, se obtiene una cantidad de acumulaciones de un tipo determinado.",
		fr = "Lorsqu’une unité esquive une attaque <img=damage_icon:icon_dodge,icon_size/>, elle obtient un nombre de cumuls d’un type spécifique.",
		ja = "攻撃の回避<img=damage_icon:icon_dodge,icon_size/>時、 特定タイプのスタックを一定数獲得する。 ",
		ko = "공격 <img=damage_icon:icon_dodge,icon_size/>을 회피할 경우, 일정량의 특정 타입 스택을 획득합니다.",
		pl = "Przy uniknięciu ataku <img=damage_icon:icon_dodge,icon_size/>, daje kilka pkt efektu określonego rodzaju.",
		ptBR = "Ao se esquivar de um ataque <img=damage_icon:icon_dodge,icon_size/>, ganhe um número de acúmulos de um certo tipo.",
		zhCN = "闪避攻击 <img=damage_icon:icon_dodge,icon_size/> 时， 获得特定类型、 一定层数的叠加状态。 "
	},
	stat_name_deal_stack_on_dodge = {
		de = "Verursache beim Ausweichen Stapel",
		en = "Наложение эффекта при уклонении",
		es = "Infligir acumulación al esquivar",
		fr = "Cumul infligé lors d’une esquive",
		ja = "回避時のスタック付与",
		ko = "회피 시 공격 스택",
		pl = "Zadanie pkt efektu przy uniku",
		ptBR = "Aplicação de acúmulo na esquiva",
		zhCN = "闪避时施加叠加状态"
	},
	stat_description_deal_stack_on_dodge = {
		de = "Füge beim Ausweichen eines Angriffs <img=damage_icon:icon_dodge,icon_size/> eine Anzahl von Stapeln des Typs zu.",
		en = "При уклонении от атаки <img=damage_icon:icon_dodge,icon_size/> накладывает указанное количество эффектов заданного типа.",
		es = "Al esquivar un ataque <img=damage_icon:icon_dodge,icon_size/>, se inflige una cantidad de acumulaciones de un tipo determinado.",
		fr = "Lorsqu’une unité esquive une attaque <img=damage_icon:icon_dodge,icon_size/>, elle inflige un nombre de cumuls d’un type spécifique.",
		ja = "攻撃の回避<img=damage_icon:icon_dodge,icon_size/>時、 特定タイプのスタックを一定数与える。 ",
		ko = "공격 <img=damage_icon:icon_dodge,icon_size/>을 회피할 경우, 일정량의 특정 타입 스택을 부여합니다.",
		pl = "Przy uniknięciu ataku <img=damage_icon:icon_dodge,icon_size/> zadaje kilka pkt efektu określonego rodzaju.",
		ptBR = "Ao se esquivar de um ataque <img=damage_icon:icon_dodge,icon_size/>, causa um número de acúmulos de um certo tipo.",
		zhCN = "闪避攻击 <img=damage_icon:icon_dodge,icon_size/> 时， 施加特定类型、 一定层数的叠加状态。 "
	},
	stat_name_stack_length_raw = {
		de = "Dauer",
		en = "Длительность",
		es = "Duración",
		fr = "Durée",
		ja = "持続時間",
		ko = "지속시간",
		pl = "Czas trwania",
		ptBR = "Duração",
		zhCN = "持续时间"
	},
	stat_description_stack_length_raw = {
		de = "Erhöht die Dauer eines bestimmten Stapels um einen festen Wert.",
		en = "Увеличивает длительность указанного эффекта на фиксированную величину.",
		es = "Añade una cantidad determinada de tiempo a la duración de una acumulación específica.",
		fr = "Augmente la durée d’un cumul spécifique d’une valeur fixe.",
		ja = "特定スタックの持続時間が一定量延びる。 ",
		ko = "특정 스택의 유지 시간이 일정량 증가합니다.",
		pl = "Zwiększa czas trwania konkretnego efektu o określoną wartość.",
		ptBR = "Aumenta a duração de um acúmulo específico pela quantidade fixa.",
		zhCN = "按固定量延长特定叠加状态的持续时间。 "
	},
	stat_name_max_stacks = {
		de = "Max. Stapel",
		en = "Макс. число эффектов",
		es = "Acumulaciones máximas",
		fr = "Cumuls max.",
		ja = "最大スタック",
		ko = "최대 스택",
		pl = "Maks. liczba pkt efektu",
		ptBR = "Acúmulos máximos",
		zhCN = "最大叠加量"
	},
	stat_description_max_stacks = {
		de = "Verändert die Obergrenze eines bestimmten Stapels.",
		en = "Изменяет предел указанного эффекта.",
		es = "Cambia el límite de acumulaciones de un tipo.",
		fr = "Modifie la valeur maximale d’un cumul spécifique.",
		ja = "特定スタックの上限を変更する。 ",
		ko = "특정 스택의 상한선을 변경합니다.",
		pl = "Zwiększa maksymalną liczbę pkt konkretnego efektu.",
		ptBR = "Muda a capacidade de um acúmulo específico.",
		zhCN = "更改特定叠加状态的上限。 "
	},
	stat_name_deal_stack_on_crit = {
		de = "Verursache bei Krit. Stapel",
		en = "Наложение эффекта при крите",
		es = "Infligir acumulación con crítico",
		fr = "Cumul infligé lors d’un coup critique",
		ja = "クリティカル時のスタック付与",
		ko = "치명타 딜 스택",
		pl = "Zadanie pkt efektu przy ciosie kryt.",
		ptBR = "Aplicação de acúmulo no crítico",
		zhCN = "暴击时施加叠加状态"
	},
	stat_description_deal_stack_on_crit = {
		de = "Bei Krit. Treffer <img=damage_icon:icon_crit,icon_size/>: Füge eine Anzahl an Stapeln zur anvisierten Einheit zu.",
		en = "При критическом ударе <img=damage_icon:icon_crit,icon_size/> накладывает на цель указанное количество эффектов.",
		es = "Al lanzar un golpe crítico <img=damage_icon:icon_crit,icon_size/>, inflige una cantidad de acumulaciones a la unidad objetivo.",
		fr = "Lors d’un coup critique <img=damage_icon:icon_crit,icon_size/>, inflige un nombre de cumuls à l’unité ciblée.",
		ja = "クリティカル<img=damage_icon:icon_crit,icon_size/>時、 対象のユニットにスタックを一定数与える。 ",
		ko = "치명타 <img=damage_icon:icon_crit,icon_size/> 적중 시, 대상에게 일정량의 특정 타입 스택을 부여합니다.",
		pl = "Przy ciosie krytycznym <img=damage_icon:icon_crit,icon_size/>, zadaje kilka pkt efektu jednostce, która jest celem.",
		ptBR = "Em um acerto crítico <img=damage_icon:icon_crit,icon_size/>, causa um número de acúmulos para a unidade-alvo.",
		zhCN = "暴击 <img=damage_icon:icon_crit,icon_size/> 时， 对目标单位施加一定层数的叠加状态。 "
	},
	stat_name_enemies_deal_stack_on_crit = {
		de = "Gegner fügen bei kritischen Treffern Stapel zu",
		en = "Враги накладывают эффект при крите",
		es = "Infligir acumulación con crítico de enemigos",
		fr = "Cumul infligé lors d’un coup critique (ennemis)",
		ja = "クリティカル時の敵スタック付与",
		ko = "적이 치명타를 입히면 스택을 부여합니다",
		pl = "Wrogowie zadają punkt efektu przy trafieniu krytycznym",
		ptBR = "Os inimigos aplicam pontos de acúmulos em acertos críticos.",
		zhCN = "敌方暴击时施加叠加状态"
	},
	stat_description_enemies_deal_stack_on_crit = {
		de = "Bei kritischen Treffern <img=damage_icon:icon_crit,icon_size/> fügen Gegner der anvisierten Einheit eine bestimmte Anzahl Stapel zu.",
		en = "При критическом ударе <img=damage_icon:icon_crit,icon_size/> враги накладывают на цель указанное количество эффектов.",
		es = "Al lanzar un golpe crítico <img=damage_icon:icon_crit,icon_size/>, los enemigos infligen una cantidad de acumulaciones a la unidad objetivo.",
		fr = "Lors d’un coup critique <img=damage_icon:icon_crit,icon_size/>, les ennemis infligent un nombre de cumuls à l’unité ciblée.",
		ja = "クリティカル<img=damage_icon:icon_crit,icon_size/>時、 敵が対象のユニットにスタックを一定数与える。 ",
		ko = "치명타 <img=damage_icon:icon_crit,icon_size/> 적중 시, 적이 대상 유닛에게 일정량의 특정 타입 스택을 부여합니다.",
		pl = "Przy trafieniu krytycznym <img=damage_icon:icon_crit,icon_size/>, wrogowie zadają wybranej jednostce punkty efektu.",
		ptBR = "Em um acerto crítico <img=damage_icon:icon_crit,icon_size/>, os inimigos aplicam um número de acúmulos à unidade alvo.",
		zhCN = "暴击 <img=damage_icon:icon_crit,icon_size/> 时， 敌方对目标单位施加一定层数的叠加状态。 "
	},
	stat_name_gain_stack_on_kill = {
		de = "Erhalte bei Kill Stapel",
		en = "Получение эффекта за убийство",
		es = "Obtener acumulación al matar",
		fr = "Cumul conféré à chaque victime",
		ja = "キル時のスタック獲得",
		ko = "적 처치 시 스택 획득",
		pl = "Otrzymanie pkt efektu przy zabiciu",
		ptBR = "Ganho de acúmulo em abate",
		zhCN = "击杀时获得叠加状态"
	},
	stat_description_gain_stack_on_kill = {
		de = "Bei Kill: Eine Einheit erhält eine Anzahl an Stapeln eines bestimmten Typs.",
		en = "При убийстве юнит получает указанное количество эффектов заданного типа.",
		es = "Al matar a un enemigo, la unidad obtiene una cantidad de acumulación de un tipo determinado.",
		fr = "Lorsqu’un ennemi est éliminé, l’unité obtient un nombre de cumuls d’un type spécifique.",
		ja = "キル時、 ユニットが特定タイプのスタックを一定数獲得する。 ",
		ko = "적이 아군 처치시 특정 타입의 스택을 획득합니다.",
		pl = "Po zabiciu wroga jednostka zyskuje kilka pkt efektu danego rodzaju.",
		ptBR = "Em um abate, uma unidade ganha um número de acúmulos de um certo tipo.",
		zhCN = "击杀时， 单位获得特定类型、 一定层数的叠加状态。 "
	},
	stat_name_enemies_gain_stack_on_kill = {
		de = "Gegner erhält bei Kill Stapel",
		en = "Враг получает эффект за убийство",
		es = "El enemigo obtiene acumulación al matar",
		fr = "Cumul conféré à chaque victime (ennemis)",
		ja = "キル時の敵スタック獲得",
		ko = "적이 아군 처치시 스택을 획득합니다.",
		pl = "Wróg otrzymuje pkt efektu przy zabiciu",
		ptBR = "Ganho de acúmulo em abate do inimigo",
		zhCN = "敌方击杀时获得叠加状态"
	},
	stat_description_enemies_gain_stack_on_kill = {
		de = "Bei Kill: Eine Einheit erhält eine Anzahl an Stapeln eines bestimmten Typs.",
		en = "При убийстве юнит получает указанное количество эффектов заданного типа.",
		es = "Al matar, la unidad obtiene una cantidad de acumulación de un tipo determinado.",
		fr = "Lorsqu’elle élimine un ennemi, l’unité obtient un nombre de cumuls d’un type spécifique.",
		ja = "キル時、 ユニットが特定タイプのスタックを一定数獲得する。 ",
		ko = "적이 아군 처치시 특정 타입의 스택을 획득합니다.",
		pl = "Po zabiciu wroga jednostka zyskuje kilka pkt efektu danego rodzaju.",
		ptBR = "Em um abate, uma unidade ganha um número de acúmulos de um certo tipo.",
		zhCN = "击杀时， 单位获得特定类型、 一定层数的叠加状态。 "
	},
	stat_name_stack_tick_speed_multiplier = {
		de = "Auslösungsgeschwindigkeit Multiplikator",
		en = "Множитель скорости тиков",
		es = "Multiplicador de velocidad de actualización",
		fr = "Multiplicateur de vitesse d’actualisation",
		ja = "発動速度倍率",
		ko = "틱 속도 배율",
		pl = "Mnożnik prędkości efektu",
		ptBR = "Multiplicador de velocidade da aplicação",
		zhCN = "结算速度加成"
	},
	stat_description_stack_tick_speed_multiplier = {
		de = "Verändert, wie häufig ein bestimmter Stapel ausgelöst wird.",
		en = "Изменяет частоту срабатывания указанного эффекта.",
		es = "Aumenta la frecuencia de actualización de una acumulación específica.",
		fr = "Modifie la fréquence d’actualisation d’un cumul spécifique.",
		ja = "特定のスタックが発動する間隔を変更する。 ",
		ko = "특정 스택의 틱의 발동 빈도를 변경합니다.",
		pl = "Zmienia to, jak często zachodzi dany efekt.",
		ptBR = "Altera o quão frequente um acúmulo específico tem a sua aplicação executada.",
		zhCN = "更改特定叠加状态的结算频率。 "
	},
	stat_name_enemy_stack_tick_speed_multiplier = {
		de = "Gegnerischer Auslösungsgeschwindigkeits-Multiplikator",
		en = "Множитель скорости тиков врага",
		es = "Multiplicador de velocidad de actualización enemiga",
		fr = "Multiplicateur de vitesse d’actualisation (ennemis)",
		ja = "敵の発動速度倍率",
		ko = "적 틱 발동 속도 배율",
		pl = "Mnożnik prędkości efektu (u wroga)",
		ptBR = "Multiplicador de velocidade da aplicação do inimigo",
		zhCN = "敌方结算速度加成"
	},
	stat_description_enemy_stack_tick_speed_multiplier = {
		de = "Verändert, wie häufig ein bestimmter Stapel bei Gegnern ausgelöst wird.",
		en = "Изменяет частоту срабатывания указанного эффекта у врагов.",
		es = "Aumenta la frecuencia de actualización de una acumulación específica para los enemigos.",
		fr = "Modifie la fréquence d’actualisation d’un cumul spécifique pour les ennemis.",
		ja = "敵に付与された特定のスタックが発動する間隔を変更する。 ",
		ko = "적에게 적용되는 특정 스택의 발동 빈도를 변경합니다.",
		pl = "Zmienia to, jak często u wroga zachodzi dany efekt.",
		ptBR = "Altera o quão frequente um acúmulo específico tem a sua aplicação executada aos inimigos.",
		zhCN = "更改施加于敌方单位的特定叠加状态的结算频率。 "
	},
	stat_name_damage_multiplier_if_source_has_stack = {
		de = "Stapel Schadensmultiplikator",
		en = "Множитель урона по эффекту",
		es = "Multiplicador de acumulación de daño",
		fr = "Multiplicateur de dégâts de cumul",
		ja = "スタックダメージ倍率",
		ko = "스택 대미지 배율",
		pl = "Mnożnik obrażeń za pkt efektu",
		ptBR = "Multiplicador de dano de acúmulo",
		zhCN = "叠加状态伤害加成"
	},
	stat_description_damage_multiplier_if_source_has_stack = {
		de = "Wenn eine bestimmte, Schaden verursachende, Einheit eine beliebige Anzahl des entsprechenden Stapels hat, wird der Schaden mit dem angegebenen Wert multipliziert. Die Anzahl der Stapel spielt dabei keine Rolle.",
		en = "Если атакующий юнит имеет хотя бы один соответствующий эффект, наносимый урон умножается на указанное значение. Количество эффектов значения не имеет.",
		es = "Si una unidad que inflige daño tiene una cantidad de la acumulación relevante, el daño infligido se multiplica por la cantidad especificada. La cantidad de acumulaciones no influye.",
		fr = "Si une unité infligeant des dégâts spécifique dispose d’un nombre de cumuls appropriés, la quantité de dégâts infligés est multipliée par le montant spécifié. Le nombre de cumuls n’a pas d’importance.",
		ja = "一定ダメージを与えるユニットが該当するスタックを持っている場合、 ダメージ出力が一定量増加する。 スタックの数は問わない。 ",
		ko = "특정 대미지를 주는 유닛이 관련 스택을 하나라도 가진 경우, 최종 대미지는 해당 스택이 적용되어 반영됩니다. 스택의 수는 고려되지 않습니다.",
		pl = "Jeśli zadająca obrażenia jednostka ma jakieś punkty danego efektu, obrażenia są pomnażane. Liczba punktów efektu nie ma znaczenia.",
		ptBR = "Se uma determinada unidade que causar dano tiver qualquer número de acúmulo relevante, a saída de dano é multiplicada pela quantidade especificada. O número de acúmulos não é relevante.",
		zhCN = "如果某个造成伤害的单位有任何层数的相关叠加状态， 则最终伤害将乘以特定的加成百分数。 该数字与叠加层数无关。 "
	},
	stat_name_damage_multiplier_if_target_has_stack = {
		de = "Stapel Schadensmultiplikator",
		en = "Множитель урона по эффекту",
		es = "Multiplicador de acumulación de daño",
		fr = "Multiplicateur de dégâts de cumul",
		ja = "スタックダメージ倍率",
		ko = "스택 대미지 배율",
		pl = "Mnożnik obrażeń za pkt efektu",
		ptBR = "Multiplicador de dano de acúmulo",
		zhCN = "叠加状态伤害加成"
	},
	stat_description_damage_multiplier_if_target_has_stack = {
		de = "Wenn eine bestimmte, Schaden erleidende, Einheit eine beliebige Anzahl des entsprechenden Stapels hat, wird der Schaden mit dem angegebenen Wert multipliziert. Die Anzahl der Stapel spielt dabei keine Rolle.",
		en = "Если получающий урон юнит имеет хотя бы один соответствующий эффект, наносимый урон умножается на указанное значение. Количество эффектов значения не имеет.",
		es = "Si una unidad que sufre daño tiene una cantidad de la acumulación relevante, el daño infligido se multiplica por la cantidad especificada. La cantidad de acumulaciones no influye.",
		fr = "Si une unité subissant des dégâts spécifique dispose d’un nombre de cumuls appropriés, la quantité de dégâts infligés est multipliée par le montant spécifié. Le nombre de cumuls n’a pas d’importance.",
		ja = "一定ダメージを受けるユニットが該当するスタックを持っている場合、 ダメージ出力が一定量増加する。 スタックの数は問わない。 ",
		ko = "특정 대미지를 받는 유닛이 관련 스택을 하나라도 가진 경우, 최종 대미지는 해당 스택이 적용되어 반영됩니다. 스택의 수는 고려되지 않습니다.",
		pl = "Jeśli otrzymująca obrażenia jednostka ma jakieś punkty danego efektu, obrażenia są pomnażane. Liczba punktów efektu nie ma znaczenia.",
		ptBR = "Se uma determinada unidade que receber dano tiver qualquer número de acúmulo relevante, a saída de dano é multiplicada pela quantidade especificada. O número de acúmulos não é relevante.",
		zhCN = "如果某个受到伤害的单位有任何层数的相关叠加状态， 则最终伤害将乘以特定的加成。 该数字与叠加层数无关。 "
	},
	stat_name_upgrade_group_starting_units = {
		de = "Extra Starteinheit",
		en = "Дополнительный стартовый юнит",
		es = "Unidad inicial extra",
		fr = "Unité de départ supplémentaire",
		ja = "追加初期ユニット",
		ko = "추가 시작 유닛",
		pl = "Dodatkowa jednostka startowa",
		ptBR = "Unidade inicial adicional",
		zhCN = "额外初始单位"
	},
	stat_description_upgrade_group_starting_units = {
		de = "Mit zusätzlichen Einheiten des angegebenen Typs starten.",
		en = "Начинает забег с дополнительными юнитами указанного типа.",
		es = "Empiezas con unidades adicionales del tipo especificado.",
		fr = "Vous démarrez la partie avec des unités supplémentaires du type spécifié.",
		ja = "特定タイプのユニットが追加で初期部隊に含まれる。 ",
		ko = "게임 시작 시 지정된 유형의 유닛이 추가로 포함됩니다.",
		pl = "Rozpoczynasz z dodatkowymi jednostkami określonego typu.",
		ptBR = "Você começa com unidades adicionais do tipo especificado.",
		zhCN = "游戏开始时， 获得特定类型的单位。 "
	},
	stat_name_starting_legendaries = {
		de = "Mit <color=tier3>Legendären</color> Gegenständen starten",
		en = "Начать с <color=tier3>легендарными</color> предметами",
		es = "Objetos <color=tier3>legendarios</color> iniciales",
		fr = "Vous commencez avec des objets <color=tier3>Légendaires</color>.",
		ja = "開始時の<color=tier3>レジェンダリー</color>アイテム所持",
		ko = "<color=tier3>전설</color> 아이템으로 시작합니다",
		pl = "Zaczynasz z <color=tier3>legendarnymi</color> przedmiotami",
		ptBR = "Você começa com itens <color=tier3>Lendários</color>",
		zhCN = "游戏开始时， 获得 <color=tier3>传奇</color>物品"
	},
	stat_name_starting_money = {
		de = "Start-Dukaten <img=HUD:money_icon,icon_size/>",
		en = "Стартовые дукаты <img=HUD:money_icon,icon_size/>",
		es = "Ducados iniciales <img=HUD:money_icon,icon_size/>",
		fr = "Ducats initiaux <img=HUD:money_icon,icon_size/>",
		ja = "開始時のダカット<img=HUD:money_icon,icon_size/>",
		ko = "시작 두카트 보유량 <img=HUD:money_icon,icon_size/>",
		pl = "Dukaty na początku gry <img=HUD:money_icon,icon_size/>",
		ptBR = "Ducados <img=HUD:money_icon,icon_size/> iniciais",
		zhCN = "初始达卡金币 <img=HUD:money_icon,icon_size/>"
	},
	stat_name_starting_xp = {
		de = "Start-Korpuskel <img=HUD:xp_icon,icon_size/>",
		en = "Стартовые кровяные крупицы <img=HUD:xp_icon,icon_size/>",
		es = "Corpúsculos iniciales <img=HUD:xp_icon,icon_size/>",
		fr = "Corpuscules initiaux <img=HUD:xp_icon,icon_size/>",
		ja = "開始時の血球<img=HUD:xp_icon,icon_size/>",
		ko = "시작 시 혈괴 보유량 <img=HUD:xp_icon,icon_size/>",
		pl = "Krople krwi na początku gry <img=HUD:xp_icon,icon_size/>",
		ptBR = "Corpúsculos <img=HUD:xp_icon,icon_size/> iniciais",
		zhCN = "初始血细胞 <img=HUD:xp_icon,icon_size/>"
	},
	stat_name_additional_shrines = {
		de = "Zusätzliche <color=highlight>Schreine</color>",
		en = "Дополнительные <color=highlight>святилища</color>",
		es = "<color=highlight>Santuarios</color> adicionales",
		fr = "<color=highlight>Sanctuaires</color> supplémentaires",
		ja = "追加の<color=highlight>祠</color>",
		ko = "추가 <color=highlight>제단</color>",
		pl = "Dodatkowe <color=highlight>kapliczki</color>",
		ptBR = "<color=highlight>Santuários</color> adicionais",
		zhCN = "额外<color=highlight>神龛</color>"
	},
	stat_description_additional_shrines = {
		de = "Wie viele zusätzliche <color=highlight>Schreine</color> pro Ebene erscheinen.",
		en = "Сколько дополнительных <color=highlight>святилищ</color> появляется на каждом этаже.",
		es = "Determina cuántos <color=highlight>santuarios</color> se generan en cada planta.",
		fr = "Détermine combien de <color=highlight>sanctuaires</color> supplémentaires apparaissent à chaque étage.",
		ja = "各フロアで出現する追加の<color=highlight>祠</color>の数",
		ko = "각 층에 몇 개의 <color=highlight>제단</color>을 추가로 생성할지 설정합니다.",
		pl = "To, ile dodatkowych <color=highlight>kapliczek</color> pojawia się na każdym piętrze.",
		ptBR = "Quantos <color=highlight>santuários</color> adicionais aparecem em cada andar.",
		zhCN = "每层额外生成的<color=highlight>神龛</color>数量。 "
	},
	stat_name_aoe_targets = {
		de = "Gegnerische Einheiten, die von Flächenangriffen <img=unit_icons:tag_aoe,icon_size/> betroffen sind",
		en = "Число врагов, задеваемых атаками по площади <img=unit_icons:tag_aoe,icon_size/>",
		es = "Unidades enemigas afectadas por ataques de área de efecto <img=unit_icons:tag_aoe,icon_size/>",
		fr = "Unités ennemies affectées par les attaques de zone <img=unit_icons:tag_aoe,icon_size/>",
		ja = "範囲攻撃<img=unit_icons:tag_aoe,icon_size/>を受ける敵ユニット",
		ko = "범위 공격<img=unit_icons:tag_aoe,icon_size/>에 영향을 받은 적 유닛",
		pl = "Jednostki wroga trafiane atakami obszarowymi <img=unit_icons:tag_aoe,icon_size/>",
		ptBR = "Unidades inimigas afetadas por ataques em área <img=unit_icons:tag_aoe,icon_size/>",
		zhCN = "遭受范围攻击 <img=unit_icons:tag_aoe,icon_size/> 的敌方单位"
	},
	stat_description_aoe_targets = {
		de = "Legt fest, wie viele gegnerische Einheiten von Flächenangriffen <img=unit_icons:tag_aoe,icon_size/> betroffen sind, sortiert nach Entfernung.",
		en = "Определяет, сколько вражеских юнитов задевают атаки по площади <img=unit_icons:tag_aoe,icon_size/>, в порядке расстояния.",
		es = "Determina cuántas unidades enemigas sufren daño por ataques de área de efecto <img=unit_icons:tag_aoe,icon_size/>, ordenadas por distancia.",
		fr = "Détermine combien d’unités ennemies sont affectées par les attaques de zone <img=unit_icons:tag_aoe,icon_size/>, classées selon la distance.",
		ja = "範囲攻撃<img=unit_icons:tag_aoe,icon_size/>の影響を受ける敵ユニットの数を、 距離順に並び替えて決定する。 ",
		ko = "얼마만큼의 적들이 범위 공격 <img=unit_icons:tag_aoe,icon_size/> 에 영향을 받는지 여부를 결정합니다. 거리순으로 정렬하여 보여줍니다.",
		pl = "Określa, ile jednostek wroga jestr trafianych atakami obszarowymi <img=unit_icons:tag_aoe,icon_size/>, z sortowaniem według odległości.",
		ptBR = "Determina quantas unidades inimigas são afetadas por ataques em área <img=unit_icons:tag_aoe,icon_size/>, classificadas pela distância.",
		zhCN = "决定遭受范围攻击 <img=unit_icons:tag_aoe,icon_size/> 敌方数量， 顺序由近及远。 "
	},
	stat_name_raw_enemy_dodge = {
		de = "Gegnerisches Ausweichen <img=damage_icon:icon_dodge,icon_size/>",
		en = "Уклонение врагов <img=damage_icon:icon_dodge,icon_size/>",
		es = "Esquiva <img=damage_icon:icon_dodge,icon_size/> enemiga",
		fr = "Esquive ennemie <img=damage_icon:icon_dodge,icon_size/>",
		ja = "敵の回避率<img=damage_icon:icon_dodge,icon_size/>",
		ko = "적 회피 <img=damage_icon:icon_dodge,icon_size/>",
		pl = "Unik wroga <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Esquiva inimiga <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "敌方闪避率 <img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_description_raw_enemy_dodge = {
		de = "Fügt Gegnern festen Wert an Chance zu, Schaden vollständig auszuweichen",
		en = "Добавляет врагам фиксированный шанс полностью уклониться от урона",
		es = "Añade una probabilidad determinada de que los enemigos esquiven por completo el daño.",
		fr = "Ajoute une probabilité fixe que les ennemis esquivent totalement les dégâts.",
		ja = "敵が完全にダメージを回避する固定確率を追加する。 ",
		ko = "적의 공격 완전 회피 확률이 일정량 증가합니다",
		pl = "Dodaje wrogowi określoną wartość do szansy na kompletne uniknięcie obrażeń",
		ptBR = "Adiciona uma chance fixa para que os inimigos evitem o dano por completo",
		zhCN = "按固定量提高敌方完全回避伤害的几率。 "
	},
	stat_name_enemy_evasion = {
		de = "Gegnerischer Ausweichwert <img=damage_icon:icon_dodge,icon_size/>",
		en = "Уклонение врага <img=damage_icon:icon_dodge,icon_size/>",
		es = "Evasión enemiga <img=damage_icon:icon_dodge,icon_size/>",
		fr = "Évasion des ennemis <img=damage_icon:icon_dodge,icon_size/>",
		ja = "敵の回避性能<img=damage_icon:icon_dodge,icon_size/>",
		ko = "적 회피 성능 <img=damage_icon:icon_dodge,icon_size/>",
		pl = "Ewazja wrogów <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Evasão inimiga <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "敌方闪避值 <img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_description_enemy_evasion = {
		de = "Erhöht die gesamte Ausweichchance eines Gegners, indem sein Basis-Ausweichen und feste Boni erhöht werden.",
		en = "Изменяет шанс уклонения вражеского юнита, повышая его базовое уклонение и фиксированные бонусы. Сильнее действует на врагов с высоким уклонением. Эффект уменьшается по мере роста уклонения.",
		es = "Aumenta la probabilidad total de esquiva de un enemigo incrementando su esquiva base y las bonificaciones fijas.",
		fr = "Augmente la probabilité d’esquive totale d’un ennemi en augmentant son esquive de base ainsi que les bonus fixes.",
		ja = "敵の合計回避率を上昇させる。 基礎回避率と固定ボーナスを加算した値を高める。 ",
		ko = "적의 전체 회피 확률을 증가시키며, 기본 회피율과 고정 보너스를 높입니다.",
		pl = "Zwiększa całkowitą szansę uniku wroga, podnosząc jego bazowy unik oraz premie stałe.",
		ptBR = "Aumenta a chance total de esquiva de um inimigo aumentando sua esquiva base e bônus fixos.",
		zhCN = "提高敌人的总闪避率， 计算方式为提升其基础闪避率与固定加成后的数值。 "
	},
	stat_name_luck = {
		de = "Glück",
		en = "Удача",
		es = "Suerte",
		fr = "Chance",
		ja = "幸運",
		ko = "운",
		pl = "Szczęście",
		ptBR = "Sorte",
		zhCN = "运气"
	},
	stat_description_luck = {
		de = "Erhöht die Seltenheit von Einheiten und Gegenständen und die Rate mit der Gegenstände fallen gelassen werden.",
		en = "Повышает шанс выпадения предметов и редкость предметов и юнитов.",
		es = "Aumenta la frecuencia de aparición de objetos y la rareza de objetos y unidades.",
		fr = "Augmente la fréquence d’apparition et la rareté des artefacts et des unités.",
		ja = "アイテムとユニットのドロップ率とレア度が増加する。 ",
		ko = "아이템의 드랍률, 희귀 아이템 및 유닛의 획득률이 상승합니다.",
		pl = "Zwiększa częstotliwość otrzymywania przedmiotów oraz rzadkość przedmiotów i jednostek.",
		ptBR = "Aumenta a chance de encontrar item, além da raridade dos itens e unidades.",
		zhCN = "提高物品掉落率， 以及物品和单位的稀有度。 "
	},
	stat_name_free_rerolls = {
		de = "Gratis Neuwürfe",
		en = "Бесплатные обновления",
		es = "Reintentos gratis",
		fr = "Regénérations gratuites",
		ja = "無料リロール",
		ko = "무료 갱신",
		pl = "Darmowe przelosowania",
		ptBR = "Revigoramentos grátis",
		zhCN = "免费刷新"
	},
	stat_description_free_rerolls = {
		de = "Anzahl der gratis Neuwürfe. Gilt für Läden und Beute.",
		en = "Количество бесплатных обновлений. Применяется к магазинам и подаркам.",
		es = "El número de reintentos gratis en la tienda y los regalos.",
		fr = "Nombre de regénérations gratuites ; s’applique aux marchands et aux présents.",
		ja = "無料リロールの数。 ショップと戦利品に適用される。 ",
		ko = "아이템 목록을 무료로 갱신합니다. 상점 및 선물에 적용됩니다.",
		pl = "Liczba darmowych przelosowań do zastosowania w sklepach i do darów.",
		ptBR = "Número de revigoramentos grátis, é aplicado às lojas e presentes.",
		zhCN = "免费刷新次数， 适用于商店和战利品。 "
	},
	stat_name_invulnerability = {
		de = "Unverwundbarkeit <img=stack_icons:invulnerability,icon_size/>",
		en = "Неуязвимость <img=stack_icons:invulnerability,icon_size/>",
		es = "Invulnerabilidad <img=stack_icons:invulnerability,icon_size/>",
		fr = "Invulnérabilité <img=stack_icons:invulnerability,icon_size/>",
		ja = "無敵<img=stack_icons:invulnerability,icon_size/>",
		ko = "무적 <img=stack_icons:invulnerability,icon_size/>",
		pl = "Niewrażliwość <img=stack_icons:invulnerability,icon_size/>",
		ptBR = "Invulnerabilidade <img=stack_icons:invulnerability,icon_size/>",
		zhCN = "无敌 <img=stack_icons:invulnerability,icon_size/>"
	},
	stat_description_invulnerability = {
		de = "Es wird kein Schaden genommen, während Einheit einen Stapel <color=highlight>Unverwundbarkeit</color> hat.",
		en = "Юнит не получает урон, пока на нем есть хотя бы один эффект <color=highlight>Неуязвимости</color>.",
		es = "La unidad no sufre daño mientras tenga acumulaciones de <color=highlight>invulnerabilidad</color>.",
		fr = "L’unité ne subit pas de dégâts tant qu’elle dispose d’un nombre de cumuls d’<color=highlight>Invulnérabilité</color>.",
		ja = "<color=highlight>無敵</color>のスタックを持っている間、 ダメージを受けない。 ",
		ko = "유닛이 <color=highlight>무적</color> 스택을 하나라도 보유하고 있다면, 대미지를 전혀 받지 않습니다.",
		pl = "Gdy jednostka ma co najmniej jeden pkt efektu <color=highlight>niewrażliwość</color>, nie otrzymuje obrażeń.",
		ptBR = "Nenhum dano é recebido enquanto a unidade tiver qualquer número de acúmulos de <color=highlight>Invulnerabilidade</color>.",
		zhCN = "当单位叠加了任意层数的<color=highlight>无敌</color>状态时， 不会受到任何伤害。 "
	},
	stat_name_dodge = {
		de = "Ausweichen <img=damage_icon:icon_dodge,icon_size/>",
		en = "Уклонение <img=damage_icon:icon_dodge,icon_size/>",
		es = "Esquiva <img=damage_icon:icon_dodge,icon_size/>",
		fr = "Esquive <img=damage_icon:icon_dodge,icon_size/>",
		ja = "回避<img=damage_icon:icon_dodge,icon_size/>",
		ko = "회피 <img=damage_icon:icon_dodge,icon_size/>",
		pl = "Unik <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Esquiva <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "闪避率 <img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_description_dodge = {
		de = "Ziel erleidet keinen Schaden, wenn einem Angriff <color=highlight>ausgewichen</color> wird.",
		en = "Цель не получает урон, если атака была <color=highlight>уклонена</color>.",
		es = "El objetivo no sufre daño si un ataque se <color=highlight>esquiva</color>.",
		fr = "La cible ne subit pas de dégâts si une attaque est <color=highlight>esquivée</color>.",
		ja = "攻撃が<color=highlight>回避</color>される場合、 対象はダメージを受けない。 ",
		ko = "공격을 <color=highlight>회피</color>하면 타겟은 대미지를 전혀 받지 않습니다.",
		pl = "Jeśli cel wykona <color=highlight>unik</color>, nie otrzymuje żadnych obrażeń.",
		ptBR = "O alvo não recebe dano se um ataque for <color=highlight>esquivado</color>.",
		zhCN = "如果攻击被<color=highlight>闪避</color>， 目标不会受到伤害。 "
	},
	stat_name_destructible = {
		de = "Zerstörbar",
		en = "Разрушаемый объект",
		es = "Destruible",
		fr = "Destructible",
		ja = "破壊可能",
		ko = "파괴 가능한 물체",
		pl = "Można zniszczyć",
		ptBR = "Destrutível",
		zhCN = "可破坏物"
	},
	stat_description_destructible = {
		de = "Dinge wie Urnen, Kisten und andere Trümmer, die vom Spieler zerstört werden können, sind <color=highlight>zerstörbare Objekte</color>.",
		en = "Объекты вроде урн, ящиков и прочих обломков, которые игрок может разбить, считаются <color=highlight>разрушаемыми объектами</color>.",
		es = "Los objetos como urnas, cajas o escombros que el jugador puede romper se clasifican como <color=highlight>destruibles</color>.",
		fr = "Les objets tels que les urnes, les caisses et autres débris pouvant être brisés par le joueur sont <color=highlight>destructibles</color>.",
		ja = "壺や木箱、 その他の残骸はプレイヤーが<color=highlight>破壊可能</color>なオブジェクトとして扱われる。 ",
		ko = "항아리, 상자 및 기타 파편과 같은 물체는 플레이어가 <color=highlight>파괴 가능한 물체</color>입니다.",
		pl = "Obiekty takie jak urny, skrzynie i inne elementy, które gracz może rozwalić, to obiekty, które <color=highlight>można zniszczyć</color>.",
		ptBR = "Objetos como urnas, caixas e outros destroços que podem ser destruídos pelo jogador são chamados de <color=highlight>destrutíveis</color>.",
		zhCN = "玩家可以破坏的物体， 例如骨灰坛、 箱子等， 称为<color=highlight>可破坏物</color>。 "
	},
	stat_name_frenzy = {
		de = "Raserei <img=stack_icons:frenzy,icon_size/>",
		en = "Ярость <img=stack_icons:frenzy,icon_size/>",
		es = "Frenesí <img=stack_icons:frenzy,icon_size/>",
		fr = "Frénésie <img=stack_icons:frenzy,icon_size/>",
		ja = "狂乱<img=stack_icons:frenzy,icon_size/>",
		ko = "광란 <img=stack_icons:frenzy,icon_size/>",
		pl = "Szał <img=stack_icons:frenzy,icon_size/>",
		ptBR = "Frenesi <img=stack_icons:frenzy,icon_size/>",
		zhCN = "狂乱 <img=stack_icons:frenzy,icon_size/>"
	},
	stat_description_frenzy = {
		de = "Erhöht Angriffsrate um 10% und Bewegungsgeschwindigkeit um 5 % für jeden Stapel von <color=highlight>Raserei</color>.",
		en = "Повышает скорость атаки на 10% и скорость передвижения на 5% за каждый эффект <color=highlight>Ярости</color>.",
		es = "Aumenta en un 10 % la frecuencia de ataque y en un 5 % la velocidad de movimiento por cada acumulación de <color=highlight>frenesí</color>.",
		fr = "Augmente de 10 % la vitesse d’attaque et de 5 % la vitesse de déplacement pour chaque cumul de <color=highlight>Frénésie</color>.",
		ja = "<color=highlight>狂乱</color>のスタックごとに攻撃速度が10%、 移動速度が5%増加する。 ",
		ko = "<color=highlight>광란</color> 스택이 쌓일 때마다 공격 속도가 10% 빨라지고, 이동속도는 5% 빨라집니다.",
		pl = "Zwiększa prędkość ataku o 10%, a prędkość poruszania się o 5% za każdy punkt efektu <color=highlight>szał</color>.",
		ptBR = "Aumenta a frequência de ataque em 10% e a velocidade de movimento em 5% para cada ponto acumulado de <color=highlight>Frenesi</color>.",
		zhCN = "每叠加一层<color=highlight>狂乱</color>， 攻击速度提高10%， 移动速度提高5%。 "
	},
	stat_name_burn = {
		de = "Verbrennung <img=stack_icons:burn,icon_size/>",
		en = "Горение <img=stack_icons:burn,icon_size/>",
		es = "Quemadura <img=stack_icons:burn,icon_size/>",
		fr = "Brûlure <img=stack_icons:burn,icon_size/>",
		ja = "火傷<img=stack_icons:burn,icon_size/>",
		ko = "화상 <img=stack_icons:burn,icon_size/>",
		pl = "Oparzenie <img=stack_icons:burn,icon_size/>",
		ptBR = "Queimação <img=stack_icons:burn,icon_size/>",
		zhCN = "烧伤 <img=stack_icons:burn,icon_size/>"
	},
	stat_description_burn = {
		de = "Erleidet 5 Schaden pro Sekunde für jeden Stapel von <color=highlight>Verbrennung</color>.",
		en = "Наносит 5 урона каждую секунду за каждый эффект <color=highlight>Горения</color>.",
		es = "Sufre 5 de daño por segundo por cada acumulación de <color=highlight>quemadura</color>.",
		fr = "Subit 5 points de dégâts par seconde pour chaque cumul de <color=highlight>Brûlure</color>.",
		ja = "<color=highlight>火傷</color>のスタックごとに毎秒5ダメージを受ける。 ",
		ko = "<color=highlight>화상</color> 스택이 쌓일 때마다 초당 5의 대미지를 받습니다.",
		pl = "Otrzymuje 5 obrażeń co sekundę za każdy pkt efektu <color=highlight>oparzenie</color>.",
		ptBR = "Recebe 5 de dano a cada segundo por cada ponto acumulado de <color=highlight>Queimação</color>.",
		zhCN = "每叠加一层<color=highlight>烧伤</color>， 每秒受到5点伤害。 "
	},
	stat_name_rooted = {
		de = "Verwurzelt <img=stack_icons:rooted,icon_size/>",
		en = "Обездвиживание <img=stack_icons:rooted,icon_size/>",
		es = "Arraigo <img=stack_icons:rooted,icon_size/>",
		fr = "Immobilisé <img=stack_icons:rooted,icon_size/>",
		ja = "拘束<img=stack_icons:rooted,icon_size/>",
		ko = "속박 <img=stack_icons:rooted,icon_size/>",
		pl = "Zakorzenienie <img=stack_icons:rooted,icon_size/>",
		ptBR = "Enraizado <img=stack_icons:rooted,icon_size/>",
		zhCN = "定身 <img=stack_icons:rooted,icon_size/>"
	},
	stat_description_rooted = {
		de = "Einheit kann sich nicht bewegen, während sie Stapel von <color=highlight>Verwurzelt</color> hat.",
		en = "Юнит не может двигаться, пока на нем есть хотя бы один эффект <color=highlight>Обездвиживания</color>.",
		es = "La unidad no puede moverse mientras tiene acumulaciones de <color=highlight>arraigo</color>.",
		fr = "L’unité ne peut pas se déplacer tant qu’elle dispose d’au moins un cumul d’<color=highlight>Immobilisation</color>.",
		ja = "ユニットが<color=highlight>拘束</color>のスタックを持っている間は、 移動できない。 ",
		ko = "<color=highlight>속박</color> 스택이 하나라도 있을 경우 유닛은 움직일 수 없게 됩니다.",
		pl = "Jednostka nie jest w stanie się poruszać, jeśli ma jakieś punkty efektu <color=highlight>zakorzenienie</color>.",
		ptBR = "A unidade não consegue se mover enquanto tiver qualquer ponto acumulado de <color=highlight>Enraizado</color>.",
		zhCN = "叠加了任意层数的<color=highlight>定身</color>状态时， 单位无法移动。 "
	},
	stat_name_disarmed = {
		de = "Entwaffnet <img=stack_icons:disarmed,icon_size/>",
		en = "Разоружение <img=stack_icons:disarmed,icon_size/>",
		es = "Desarme <img=stack_icons:disarmed,icon_size/>",
		fr = "Désarmé <img=stack_icons:disarmed,icon_size/>",
		ja = "武装解除<img=stack_icons:disarmed,icon_size/>",
		ko = "무장해제 <img=stack_icons:disarmed,icon_size/>",
		pl = "Rozbrojenie <img=stack_icons:disarmed,icon_size/>",
		ptBR = "Desarmado <img=stack_icons:disarmed,icon_size/>",
		zhCN = "缴械 <img=stack_icons:disarmed,icon_size/>"
	},
	stat_description_disarmed = {
		de = "Einheit kann nicht angreifen, während sie einen Stapel von <color=highlight>Entwaffnet</color> hat.",
		en = "Юнит не может атаковать, пока на нем есть хотя бы один эффект <color=highlight>Разоружения</color>.",
		es = "La unidad no puede atacar mientras tiene acumulaciones de <color=highlight>desarme</color>.",
		fr = "L’unité ne peut pas attaquer tant qu’elle dispose d’au moins un cumul de <color=highlight>Désarmé</color>.",
		ja = "ユニットが<color=highlight>武装解除</color>のスタックを持っている間は、 攻撃できない。 ",
		ko = "<color=highlight>무장해제</color> 스택이 하나라도 있을 경우 유닛은 공격을 할 수 없습니다.",
		pl = "Jednostka nie jest w stanie walczyć, jeśli ma jakieś punkty efektu <color=highlight>rozbrojenie</color>.",
		ptBR = "A unidade não consegue atacar enquanto tiver qualquer ponto acumulado de <color=highlight>Desarmado</color>.",
		zhCN = "叠加了任何层数的<color=highlight>缴械</color>状态时， 单位无法攻击。 "
	},
	stat_name_brittle = {
		de = "Brüchig <img=stack_icons:brittle,icon_size/>",
		en = "Хрупкость <img=stack_icons:brittle,icon_size/>",
		es = "Fragilidad <img=stack_icons:brittle,icon_size/>",
		fr = "Fragilisé <img=stack_icons:brittle,icon_size/>",
		ja = "脆弱<img=stack_icons:brittle,icon_size/>",
		ko = "불안정 <img=stack_icons:brittle,icon_size/>",
		pl = "Osłabienie <img=stack_icons:brittle,icon_size/>",
		ptBR = "Frágil <img=stack_icons:brittle,icon_size/>",
		zhCN = "脆弱 <img=stack_icons:brittle,icon_size/>"
	},
	stat_description_brittle = {
		de = "Einheit verliert 20% Rüstung für jeden Stapel von <color=highlight>Brüchig</color>.",
		en = "Юнит теряет 20% брони за каждый эффект <color=highlight>Хрупкости</color>.",
		es = "La unidad pierde un 20 % de armadura por cada acumulación de <color=highlight>fragilidad</color>.",
		fr = "L’unité perd 20 % d’armure pour chaque cumul de <color=highlight>Fragilité</color>.",
		ja = "<color=highlight>脆弱</color>のスタックごとにアーマーを20%失う。 ",
		ko = "<color=highlight>불안정</color> 스택 1개당 방어력이 20% 감소합니다.",
		pl = "Jednostka traci 20% pancerza za każdy punkt efektu <color=highlight>osłabienie</color>.",
		ptBR = "A unidade perde 20% de armadura por cada ponto acumulado de <color=highlight>Frágil</color>.",
		zhCN = "每叠加一层<color=highlight>脆弱</color>， 单位失去20%护甲。 "
	},
	stat_name_power = {
		de = "Macht <img=stack_icons:power,icon_size/>",
		en = "Мощь <img=stack_icons:power,icon_size/>",
		es = "Poder <img=stack_icons:power,icon_size/>",
		fr = "Renforcé <img=stack_icons:power,icon_size/>",
		ja = "力<img=stack_icons:power,icon_size/>",
		ko = "힘 <img=stack_icons:power,icon_size/>",
		pl = "Potęga <img=stack_icons:power,icon_size/>",
		ptBR = "Força <img=stack_icons:power,icon_size/>",
		zhCN = "力量 <img=stack_icons:power,icon_size/>"
	},
	stat_description_power = {
		de = "Einheit erhält 10% Schaden für jeden Stapel <color=highlight>Macht</color>.",
		en = "Юнит получает 10% урона за каждый эффект <color=highlight>Мощи</color>.",
		es = "La unidad obtiene un 10 % de daño por cada acumulación de <color=highlight>poder</color>.",
		fr = "L’unité obtient 10 % de dégâts supplémentaires pour chaque cumul de <color=highlight>Renforcé</color>.",
		ja = "<color=highlight>力</color>のスタックごとに、 与えるダメージが10%増加する。 ",
		ko = "<color=highlight>힘</color> 스택 1개당 공격력이 10% 증가합니다.",
		pl = "Jednostka zyskuje 10% do zadawanych obrażeń za każdy punkt efektu <color=highlight>potęga</color>.",
		ptBR = "A unidade ganha 10% de dano para cada ponto acumulado de <color=highlight>Força</color>.",
		zhCN = "每叠加一层<color=highlight>力量</color>， 单位提高10%伤害。 "
	},
	stat_name_feeble = {
		de = "Schwäche <img=stack_icons:feeble,icon_size/>",
		en = "Слабость <img=stack_icons:feeble,icon_size/>",
		es = "Debilidad <img=stack_icons:feeble,icon_size/>",
		fr = "Affaibli <img=stack_icons:feeble,icon_size/>",
		ja = "非力<img=stack_icons:feeble,icon_size/>",
		ko = "취약 <img=stack_icons:feeble,icon_size/>",
		pl = "Bezsilność <img=stack_icons:feeble,icon_size/>",
		ptBR = "Fracote <img=stack_icons:feeble,icon_size/>",
		zhCN = "虚弱 <img=stack_icons:feeble,icon_size/>"
	},
	stat_description_feeble = {
		de = "Einheit verursacht 10 % weniger Schaden pro Stapel von <color=highlight>Schwäche</color>.",
		en = "Юнит наносит на 10% меньше урона за каждый эффект <color=highlight>Слабости</color>.",
		es = "La unidad inflige un 10 % menos de daño por cada acumulación de <color=highlight>debilidad</color>.",
		fr = "L’unité inflige 10 % de dégâts en moins par cumul d’<color=highlight>Affaibli</color>.",
		ja = "<color=highlight>非力</color>のスタックごとに、 与えるダメージが10%減少する。 ",
		ko = "<color=highlight>취약</color> 스택 1개당 공격력이 10% 감소합니다.",
		pl = "Jednostka zadaje o 10% mniej obrażeń za każdy punkt efektu <color=highlight>bezsilność</color>.",
		ptBR = "A unidade causa 10% de dano a menos por cada ponto acumulado de <color=highlight>Fracote</color>.",
		zhCN = "每叠加一层<color=highlight>虚弱</color>， 单位降低10%伤害。 "
	},
	stat_name_shielded = {
		de = "Gepanzert <img=stack_icons:shielded,icon_size/>",
		en = "Защита <img=stack_icons:shielded,icon_size/>",
		es = "Escudo <img=stack_icons:shielded,icon_size/>",
		fr = "Protégé <img=stack_icons:shielded,icon_size/>",
		ja = "防護<img=stack_icons:shielded,icon_size/>",
		ko = "보호막 <img=stack_icons:shielded,icon_size/>",
		pl = "Tarcza <img=stack_icons:shielded,icon_size/>",
		ptBR = "Blindado <img=stack_icons:shielded,icon_size/>",
		zhCN = "防护 <img=stack_icons:shielded,icon_size/>"
	},
	stat_description_shielded = {
		de = "Einheit erhält 10% Rüstung für jeden Stapel <color=highlight>Gepanzert</color>.",
		en = "Юнит получает 10% брони за каждый эффект <color=highlight>Защиты</color>.",
		es = "La unidad obtiene un 10 % de armadura por cada acumulación de <color=highlight>escudo</color>.",
		fr = "L’unité obtient 10 % d’armure supplémentaire pour chaque cumul de <color=highlight>Protégé</color>.",
		ja = "<color=highlight>防護</color>のスタックごとにアーマーを10%獲得する。 ",
		ko = "<color=highlight>보호막</color> 스택 1개당 방어력이 10% 증가합니다.",
		pl = "Jednostka zyskuje 10% pancerza za każdy punkt efektu <color=highlight>tarcza</color>.",
		ptBR = "A unidade ganha 10% de armadura para cada ponto acumulado de <color=highlight>Blindado</color>.",
		zhCN = "每叠加一层<color=highlight>防护</color>， 单位获得10%护甲。 "
	},
	stat_name_cloaked = {
		de = "Getarnt <img=stack_icons:cloaked,icon_size/>",
		en = "Маскировка <img=stack_icons:cloaked,icon_size/>",
		es = "Velo <img=stack_icons:cloaked,icon_size/>",
		fr = "Camouflé <img=stack_icons:cloaked,icon_size/>",
		ja = "隠密<img=stack_icons:cloaked,icon_size/>",
		ko = "은신 <img=stack_icons:cloaked,icon_size/>",
		pl = "Osłona <img=stack_icons:cloaked,icon_size/>",
		ptBR = "Encoberto <img=stack_icons:cloaked,icon_size/>",
		zhCN = "隐蔽 <img=stack_icons:cloaked,icon_size/>"
	},
	stat_description_cloaked = {
		de = "Einheit erhält 1 % erhöhte Chance auf <color=highlight>Ausweichen</color> <img=damage_icon:icon_dodge,icon_size/> für jeden Stapel <color=highlight>Getarnt</color>.",
		en = "Юнит получает фиксированный 1% шанса <color=highlight>уклонения</color> <img=damage_icon:icon_dodge,icon_size/> за каждый эффект <color=highlight>Маскировки</color>.",
		es = "La unidad obtiene un 1 % fijo de probabilidad de <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> por cada acumulación de <color=highlight>velo</color>.",
		fr = "L’unité obtient 1 % de probabilité d’<color=highlight>esquive</color> <img=damage_icon:icon_dodge,icon_size/> fixe pour chaque cumul de <color=highlight>Camouflage</color>.",
		ja = "<color=highlight>隠密</color>のスタックごとに<color=highlight>回避率</color> <img=damage_icon:icon_dodge,icon_size/>が1%固定で増加する。 ",
		ko = "<color=highlight>은신</color> 스택 1개당 <color=highlight>회피</color> <img=damage_icon:icon_dodge,icon_size/> 확률이 1% 증가합니다.",
		pl = "Jednostka zyskuje stały 1% szansy na <color=highlight>unik</color> <img=damage_icon:icon_dodge,icon_size/> za każdy punkt efektu <color=highlight>osłona</color>.",
		ptBR = "A unidade ganha um aumento de 1% de chance de <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> para cada ponto acumulado de <color=highlight>Encoberto</color>.",
		zhCN = "每叠加一层<color=highlight>隐蔽</color>， 单位提高1%<color=highlight>闪避</color> <img=damage_icon:icon_dodge,icon_size/> 率。 "
	},
	stat_name_brigand_enabled = {
		de = "Einheitenschaden wird um 1 % pro 10 Dukaten <img=HUD:money_icon,icon_size/> im Besitz erhöht. Einheitengesundheit wird um 1 % pro 10 Korpuskel <img=HUD:xp_icon,icon_size/> im Besitz erhöht.",
		en = "Урон юнитов увеличивается на 1% за каждые 10 имеющихся у вас дукатов <img=HUD:money_icon,icon_size/>. Здоровье юнитов увеличивается на 1% за каждые 10 имеющихся у вас кровяных крупиц <img=HUD:xp_icon,icon_size/>.",
		es = "El daño de la unidad aumenta en un 1 % por cada 10 ducados <img=HUD:money_icon,icon_size/> que tengas. La salud de la unidad aumenta en un 1 % por cada 10 corpúsculos <img=HUD:xp_icon,icon_size/> que tengas.",
		fr = "Les dégâts des unités sont multipliés de 1 % pour chaque palier de 10 ducats <img=HUD:money_icon,icon_size/> possédés. Les PV des unités sont multipliés de 1 % pour chaque palier de 10 corpuscules <img=HUD:xp_icon,icon_size/> possédés.",
		ja = "ユニットのダメージは、 所持しているダカット<img=HUD:money_icon,icon_size/>10枚ごとに1%増加する。 ユニットのHPは、 所持している血球<img=HUD:xp_icon,icon_size/>10個ごとに1%増加する。 ",
		ko = "보유한 두카트 <img=HUD:money_icon,icon_size/> 10개마다 유닛 피해가 1% 증가합니다. 보유한 혈괴 <img=HUD:xp_icon,icon_size/> 10개마다 유닛 체력이 1% 증가합니다.",
		pl = "Obrażenia jednostek są pomnożone o 1% za każde 10 posiadanych dukatów <img=HUD:money_icon,icon_size/>. Zdrowie jednostek jest pomnożone o 1% za każde 10 posiadanych kropli krwi <img=HUD:xp_icon,icon_size/>.",
		ptBR = "O dano da unidade é multiplicado em 1% para cada 10 ducados <img=HUD:money_icon,icon_size/> em posse. A vida da unidade é multiplicada em 1% para cada 10 corpúsculos <img=HUD:xp_icon,icon_size/> em posse.",
		zhCN = "每拥有10个达卡金币 <img=HUD:money_icon,icon_size/>， 单位提高1%伤害。 每拥有10个血细胞 <img=HUD:xp_icon,icon_size/>， 单位生命值提高1%。 "
	},
	stat_name_rite_dodge_bypass = {
		de = "25 % Chance, gegnerisches Ausweichen <img=damage_icon:icon_dodge,icon_size/> zu umgehen",
		en = "25% шанс проигнорировать уклонение врага <img=damage_icon:icon_dodge,icon_size/>",
		es = "Hay un 25 % de probabilidad de ignorar la esquiva del enemigo <img=damage_icon:icon_dodge,icon_size/>.",
		fr = "25 % de probabilité d’ignorer l’esquive ennemie <img=damage_icon:icon_dodge,icon_size/>",
		ja = "敵の回避<img=damage_icon:icon_dodge,icon_size/>を25%の確率で無視",
		ko = "25% 확률로 적의 회피 <img=damage_icon:icon_dodge,icon_size/>를 무력화합니다.",
		pl = "25% szans na zignorowanie uniku wroga <img=damage_icon:icon_dodge,icon_size/>",
		ptBR = "Tem 25% de chance de ignorar a esquiva <img=damage_icon:icon_dodge,icon_size/> do inimigo",
		zhCN = "25%几率无视敌方的闪避<img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_name_arcane_add_one_more_stack = {
		de = "<color=highlight>Arkane</color> <img=unit_icons:tag_arcane,icon_size/> Einheiten fügen einen zusätzlichen Stapel zu.",
		en = "Юниты <color=highlight>Тайной магии</color> <img=unit_icons:tag_arcane,icon_size/> накладывают на один эффект больше.",
		es = "Las unidades de <color=highlight>arcano</color> <img=unit_icons:tag_arcane,icon_size/> infligen una acumulación adicional.",
		fr = "Les unités de type <color=highlight>Arcane</color> <img=unit_icons:tag_arcane,icon_size/> appliquent un cumul supplémentaire.",
		ja = "<color=highlight>神秘</color> <img=unit_icons:tag_arcane,icon_size/>ユニットの与えるスタックが1増加する。 ",
		ko = "<color=highlight>아케인</color> <img=unit_icons:tag_arcane,icon_size/> 유닛은 스택을 1개 추가로 부여합니다.",
		pl = "Jednostki <color=highlight>tajemne</color> <img=unit_icons:tag_arcane,icon_size/> zadają 1 dodatkowy punkt efektu.",
		ptBR = "As unidades <color=highlight>Arcanas</color> <img=unit_icons:tag_arcane,icon_size/> aplicam um ponto de acúmulo adicional.",
		zhCN = "<color=highlight>秘法</color> <img=unit_icons:tag_arcane,icon_size/> 单位额外施加1层叠加状态。 "
	},
	stat_name_beast_spawn_habitat = {
		de = "Bei Kill: <color=highlight>Bestien</color> <img=unit_icons:tag_beast,icon_size/>-Einheiten erzeugen <color=BEAST1>Habitat</color>.",
		en = "При убийстве юниты <color=highlight>Зверя</color> <img=unit_icons:tag_beast,icon_size/> создают <color=BEAST1>Среду обитания</color>.",
		es = "Al matar, las unidades <color=highlight>bestias</color> <img=unit_icons:tag_beast,icon_size/> generan <color=BEAST1>hábitat</color>.",
		fr = "Lors d’une élimination, les unités de type <color=highlight>Bête</color> <img=unit_icons:tag_beast,icon_size/> font apparaître un <color=BEAST1>Habitat</color>.",
		ja = "キル時、 <color=highlight>獣</color> <img=unit_icons:tag_beast,icon_size/>ユニットが<color=BEAST1>生息地</color>を出現させる。 ",
		ko = "적 처치 시l, <color=highlight>비스트</color> <img=unit_icons:tag_beast,icon_size/> 유닛이 <color=BEAST1>서식지</color>를 생성합니다.",
		pl = "Gdy jednostka typu <color=highlight>bestia</color> <img=unit_icons:tag_beast,icon_size/> ginie, tworzy ona <color=BEAST1>siedlisko</color>.",
		ptBR = "Ao abater, as unidades do tipo <color=highlight>Besta</color> <img=unit_icons:tag_beast,icon_size/> geram <color=BEAST1>Habitat</color>.",
		zhCN = "击杀时， <color=highlight>猛兽</color> <img=unit_icons:tag_beast,icon_size/> 单位会创造一片<color=BEAST1>栖息地</color>。 "
	},
	stat_name_slayer_reaper = {
		de = "Bei jedem dritten Kill: <color=highlight>Tyrannen</color> <img=unit_icons:tag_slayer,icon_size/>-Einheiten beschwören einen <shakeletters><color=highlight>Geist</color></shakeletters>.",
		en = "За каждое третье убийство юниты <color=highlight>Палача</color> <img=unit_icons:tag_slayer,icon_size/> создают <shakeletters><color=highlight>Призрака</color></shakeletters>.",
		es = "Con cada tercer asesinato, las unidades <color=highlight>asesinas</color> <img=unit_icons:tag_slayer,icon_size/> generan 1 <shakeletters><color=highlight>espectro</color></shakeletters>.",
		fr = "Tous les trois ennemis tués, les unités de type <color=highlight>Exécuteur</color> <img=unit_icons:tag_slayer,icon_size/> invoquent un <shakeletters><color=highlight>Spectre</color></shakeletters>.",
		ja = "3回目のキルごとに、 <color=highlight>惨殺者</color> <img=unit_icons:tag_slayer,icon_size/>ユニットが<shakeletters><color=highlight>亡霊</color></shakeletters>を1体出現させる。 ",
		ko = "적을 세 마리 처치할 때마다, <color=highlight>슬레이어</color> <img=unit_icons:tag_slayer,icon_size/> 유닛이 <shakeletters><color=highlight>망령</color></shakeletters>을 소환합니다.",
		pl = "Co trzech zabitych wrogów jednostki typu <color=highlight>zabójca</color> <img=unit_icons:tag_slayer,icon_size/> przywołują <shakeletters><color=highlight>widmo</color></shakeletters>.",
		ptBR = "A cada terceiro abate, as unidades do tipo <color=highlight>Carrasco</color> <img=unit_icons:tag_slayer,icon_size/> geram um <shakeletters><color=highlight>Espectro</color></shakeletters>.",
		zhCN = "每击杀3个敌人， <color=highlight>屠杀者</color> <img=unit_icons:tag_slayer,icon_size/>会制造一个<shakeletters><color=highlight>幽魂</color></shakeletters>。 "
	},
	stat_name_wraith_on_death = {
		de = "Beim Tod beschwören verbündete Einheiten einen <shakeletters><color=highlight>Geist</color></shakeletters>.",
		en = "При смерти союзные юниты создают <shakeletters><color=highlight>Призрака</color></shakeletters>.",
		es = "Al morir, las unidades aliadas generan 1 <shakeletters><color=highlight>espectro</color></shakeletters>.",
		fr = "Lorsqu’elles meurent, les unités alliées invoquent un <shakeletters><color=highlight>Spectre</color></shakeletters>.",
		ja = "死亡時、 味方ユニットが<shakeletters><color=highlight>亡霊</color></shakeletters>を1体召喚する。 ",
		ko = "사망 시, 아군 유닛들이 <shakeletters><color=highlight>망령</color></shakeletters>을 소환합니다.",
		pl = "Sojusznicze jednostki przywołują <shakeletters><color=highlight>widmo</color></shakeletters> gdy giną.",
		ptBR = "Ao morrer, as unidades aliadas geram um <shakeletters><color=highlight>Espectro</color></shakeletters>.",
		zhCN = "临死时， 友方单位会召唤一个<shakeletters><color=highlight>幽魂</color></shakeletters>。 "
	},
	stat_name_wraith = {
		de = "Geist",
		en = "Призрак",
		es = "Espectro",
		fr = "Spectre",
		ja = "亡霊",
		ko = "망령",
		pl = "Widmo",
		ptBR = "Espectro",
		zhCN = "幽魂"
	},
	stat_description_wraith = {
		de = "Sucht Gegner in der Nähe heim. Verursacht über 3 Angriffe Schaden in Höhe der maximalen Gesundheit der getöteten Einheit, bevor er verschwindet.",
		en = "Находит ближайших врагов и преследует их, нанося суммарный урон до величины максимального здоровья убитого юнита за 3 атаки, после чего исчезает.",
		es = "Busca a los enemigos cercanos y los persigue. Antes de disiparse, inflige hasta un total de daño igual a los PS máximos de la unidad asesinada a lo largo de 3 ataques.",
		fr = "Il traque les ennemis proches et les hante, infligeant des dégâts équivalents au max. de PV de l’unité tuée pendant 3 attaques avant de disparaître.",
		ja = "近くの敵を探し出して憑依し、 3回の攻撃にわたり、 倒したユニットの最大HPを上限とした合計ダメージを与え、 その後消滅する。 ",
		ko = "주변의 적을 추적해 빙의한 뒤, 총 3번의 공격에 걸쳐 사망한 유닛의 최대 체력만큼의 대미지를 주고 사라집니다.",
		pl = "Ściga i nawiedza pobliskich wrogów, zadając w 3 atakach obrażenia równe maksymalnemu zdrowiu zabitej jednostki, po czym znika.",
		ptBR = "Persegue e assombra os inimigos nas proximidades, causando dano total de, até a saúde máxima da unidade abatida, ao longo de 3 ataques antes de desaparecer.",
		zhCN = "幽魂会纠缠并侵扰附近的敌方单位， 在造成3次攻击后消散， 伤害总量不超过被击杀敌人的最大生命值。 "
	},
	stat_name_melee_kills_buzzsaw = {
		de = "Bei jedem 5. Kill erzeugen <color=highlight>Nahkampf</color> <img=unit_icons:tag_melee,icon_size/>-Einheiten eine <shakeletters><color=highlight>Knochen-Kreissäge</color></shakeletters>.",
		en = "За каждое 5-е убийство юниты <color=highlight>Ближнего боя</color> <img=unit_icons:tag_melee,icon_size/> создают <shakeletters><color=highlight>Костяную пилу</color></shakeletters>.",
		es = "Con cada quinto asesinato, las unidades <color=highlight>cuerpo a cuerpo</color> <img=unit_icons:tag_melee,icon_size/> generan 1 <shakeletters><color=highlight>sierra circular de hueso</color></shakeletters>.",
		fr = "Tous les cinq ennemis tués, les unités de type <color=highlight>Corps-à-corps</color> <img=unit_icons:tag_melee,icon_size/> invoquent une <shakeletters><color=highlight>Scie circulaire osseuse</color></shakeletters>.",
		ja = "5回目のキルごとに、 <color=highlight>近接</color> <img=unit_icons:tag_melee,icon_size/>ユニットが<shakeletters><color=highlight>骨の丸ノコ</color></shakeletters>を1つ出現させる。 ",
		ko = "적을 다섯 마리 처치할때마다, <color=highlight>근접 공격</color> <img=unit_icons:tag_melee,icon_size/> 유닛들이 <shakeletters><color=highlight>뼈 톱날</color></shakeletters>을 소환합니다.",
		pl = "Co 5 zabitych wrogów jednostki <color=highlight>walki wręcz</color> <img=unit_icons:tag_melee,icon_size/> przywołują <shakeletters><color=highlight>kościaną piłę</color></shakeletters>.",
		ptBR = "A cada quinto abate, as unidades <color=highlight>Corpo a Corpo</color> <img=unit_icons:tag_melee,icon_size/> geram uma <shakeletters><color=highlight>Serra de Ossos</color></shakeletters>.",
		zhCN = "每击杀5个敌人， <color=highlight>近战</color> <img=unit_icons:tag_melee,icon_size/> 单位会制造一把<shakeletters><color=highlight>骨锯</color></shakeletters>。 "
	},
	stat_name_buzzsaw = {
		de = "Knochen-Kreissäge",
		en = "Костяная пила",
		es = "Sierra circular de hueso",
		fr = "Scie circulaire osseuse",
		ja = "骨の丸ノコ",
		ko = "뼈 톱날",
		pl = "Kościana piła",
		ptBR = "Serra de Ossos",
		zhCN = "骨锯"
	},
	stat_description_buzzsaw = {
		de = "Eine sich drehende Scheibe <shakeletters>gezackter Knochenfragmente</shakeletters>. Springt umher, verursacht Nahkampf <img=unit_icons:tag_melee,icon_size/>-Schaden bei getroffenen Gegnern.",
		en = "Вращающийся диск из <shakeletters>зазубренных костяных осколков</shakeletters>. Скачет вокруг и наносит 10 ед. урона ближнего боя <img=unit_icons:tag_melee,icon_size/> задетым врагам.",
		es = "Es un disco giratorio de <shakeletters>fragmentos de hueso dentados</shakeletters>. Rebota e inflige 10 de daño cuerpo a cuerpo <img=unit_icons:tag_melee,icon_size/> a los enemigos que golpea.",
		fr = "Disque tournant composé d’<shakeletters>éclats d’os dentelés</shakeletters>. Rebondit dans une zone en infligeant 10 pts de dégâts de corps-à-corps <img=unit_icons:tag_melee,icon_size/> aux ennemis touchés.",
		ja = "<shakeletters>ギザギザの骨の欠片</shakeletters>でできた、 回転する丸ノコ。 跳ね回り、 命中した敵に近接<img=unit_icons:tag_melee,icon_size/>ダメージを10与える。 ",
		ko = "<shakeletters>삐죽삐죽한 뼛조각이 붙은</shakeletters> 원형 톱입니다. 주변에서 통통 튀면서, 부딪히는 적들에게 10 근접 <img=unit_icons:tag_melee,icon_size/> 대미지를 줍니다.",
		pl = "Wirujący dysk wykonany z <shakeletters>ostrych fragmentów kości</shakeletters>. Krąży po lokacji, zadając 10 obrażeń z walki wręcz <img=unit_icons:tag_melee,icon_size/> wrogom, których trafia.",
		ptBR = "Disco giratório de <shakeletters>fragmentos de ossos irregulares</shakeletters>. Ricocheteia ao redor, causando 10 de dano Corpo a Corpo <img=unit_icons:tag_melee,icon_size/> para os inimigos que forem atingidos.",
		zhCN = "由<shakeletters>尖锐白骨碎片</shakeletters>构成的旋转圆盘， 四处弹跳， 命中时对敌人造成10点近战 <img=unit_icons:tag_melee,icon_size/> 伤害。 "
	},
	stat_name_aoe_spawn_flaming_skull = {
		de = "Bei jedem 3. Kill erzeugen <color=highlight>Flächenangriff</color> <img=unit_icons:tag_aoe,icon_size/>-Einheiten einen <shakeletters><color=highlight>Flammenden Schädel</color></shakeletters>.",
		en = "За каждое 3-е убийство юниты <color=highlight>по площади</color> <img=unit_icons:tag_aoe,icon_size/> создают <shakeletters><color=highlight>Пылающий череп</color></shakeletters>.",
		es = "Con cada tercer asesinato, las unidades con <color=highlight>área de efecto</color> <img=unit_icons:tag_aoe,icon_size/> generan una <shakeletters><color=highlight>calavera llameante</color></shakeletters>.",
		fr = "Tous les trois ennemis tués, les unités de type <color=highlight>Zone d’effet</color> <img=unit_icons:tag_aoe,icon_size/> invoquent un <shakeletters><color=highlight>Crâne enflammé</color></shakeletters>.",
		ja = "3回目のキルごとに、 <color=highlight>範囲攻撃</color> <img=unit_icons:tag_aoe,icon_size/>ユニットが<shakeletters><color=highlight>燃え盛るドクロ</color></shakeletters>を1つ出現させる。 ",
		ko = "적을 세 마리 처치할 때마다, <color=highlight>범위 공격</color> <img=unit_icons:tag_aoe,icon_size/> 유닛이 <shakeletters><color=highlight>불타는 해골</color></shakeletters>을 소환합니다.",
		pl = "Co 3 zabitych wrogów jednostki <color=highlight>obrażeń obszarowych</color> <img=unit_icons:tag_aoe,icon_size/> przywołują <shakeletters><color=highlight>płonącą czachę</color></shakeletters>.",
		ptBR = "A cada terceiro abate, as unidades com <color=highlight>Área de Efeito</color> <img=unit_icons:tag_aoe,icon_size/> geram um <shakeletters><color=highlight>Crânio Flamejante</color></shakeletters>.",
		zhCN = "每击杀3个敌人， <color=highlight>范围攻击</color> <img=unit_icons:tag_aoe,icon_size/> 单位会制造一颗<shakeletters><color=highlight>烈焰颅骨</color></shakeletters>。 "
	},
	stat_name_flaming_skull = {
		de = "Flammender Schädel",
		en = "Пылающий череп",
		es = "Calavera llameante",
		fr = "Crâne enflammé",
		ja = "燃え盛るドクロ",
		ko = "불타는 해골",
		pl = "Płonąca czacha",
		ptBR = "Crânio Flamejante",
		zhCN = "烈焰颅骨"
	},
	stat_description_flaming_skull = {
		de = "Explosives Mörsergeschoss, das auf dem Boden aufschlägt und 10 Flächen <img=unit_icons:tag_aoe,icon_size/>-Schaden verursacht.",
		en = "Взрывной минометный снаряд, который врезается в землю и наносит 10 ед. урона по площади <img=unit_icons:tag_aoe,icon_size/>.",
		es = "Un proyectil explosivo que golpea el suelo e inflige 10 de daño de área de efecto <img=unit_icons:tag_aoe,icon_size/>.",
		fr = "Projectile explosif de type mortier qui explose à l’impact, infligeant 10 pts de dégâts de zone d’effet <img=unit_icons:tag_aoe,icon_size/>.",
		ja = "地面に当たると爆発して範囲<img=unit_icons:tag_aoe,icon_size/>ダメージを10与える、 迫撃砲弾。 ",
		ko = "지면에 떨어져 광역 대미지 <img=unit_icons:tag_aoe,icon_size/> 10을 주는 폭발성 곡사 투사체입니다.",
		pl = "Wybuchowy pocisk, który uderza w ziemię, zadając 10 pkt obrażeń obszarowych <img=unit_icons:tag_aoe,icon_size/>.",
		ptBR = "Projétil de morteiro explosivo que atinge o solo, causando 10 de dano na Área de Efeito <img=unit_icons:tag_aoe,icon_size/>.",
		zhCN = "砸向地面后爆炸的迫击炮弹， 造成10点范围 <img=unit_icons:tag_aoe,icon_size/> 伤害。 "
	},
	stat_name_arrow_rain_on_ranged_death = {
		de = "<color=highlight>Fernkampf</color> <img=unit_icons:tag_ranged,icon_size/>-Einheiten erzeugen beim Tod <shakeletters><color=highlight>Pfeilregen</color></shakeletters>. Dieser Effekt kann alle 10 Sekunden ausgelöst werden.",
		en = "При смерти юниты <color=highlight>Дальнего боя</color> <img=unit_icons:tag_ranged,icon_size/> создают <shakeletters><color=highlight>Ливень стрел</color></shakeletters>. Этот эффект может срабатывать не чаще одного раза в 10 секунд.",
		es = "Al morir, las unidades <color=highlight>a distancia</color> <img=unit_icons:tag_ranged,icon_size/> generan una <shakeletters><color=highlight>lluvia de flechas</color></shakeletters>. Este efecto se puede activar una vez cada 10 segundos.",
		fr = "Lorsqu’elles meurent, les unités de type <color=highlight>À distance</color> <img=unit_icons:tag_ranged,icon_size/> invoquent une <shakeletters><color=highlight>Pluie de flèches</color></shakeletters>. Cet effet ne peut se produire qu’une fois toutes les 10 secondes.",
		ja = "死亡時、 <color=highlight>遠隔</color> <img=unit_icons:tag_ranged,icon_size/>ユニットが<shakeletters><color=highlight>矢の雨</color></shakeletters>を発生させる。 効果は10秒に1回発生する。 ",
		ko = "사망 시, <color=highlight>원거리 공격</color> <img=unit_icons:tag_ranged,icon_size/> 유닛이 <shakeletters><color=highlight>화살비</color></shakeletters>를 소환합니다. 이 효과는 10초당 1회 발동합니다.",
		pl = "Gdy jednostki <color=highlight>dystansowe</color> <img=unit_icons:tag_ranged,icon_size/> giną, przywołują <shakeletters><color=highlight>nawałnicę strzał</color></shakeletters>. Efekt ten może się aktywować raz na 10 sekund.",
		ptBR = "Ao morrerem, as unidades <color=highlight>À Distância</color> <img=unit_icons:tag_ranged,icon_size/> geram uma <shakeletters><color=highlight>Chuva de Flechas</color></shakeletters>. Este efeito poderá ativar uma vez a cada 10 segundos.",
		zhCN = "死亡时， <color=highlight>远程</color> <img=unit_icons:tag_ranged,icon_size/>单位会发射一场<shakeletters><color=highlight>箭雨</color></shakeletters>。 该效果每10秒触发一次。 "
	},
	stat_name_arrow_rain = {
		de = "Pfeilregen",
		en = "Ливень стрел",
		es = "Lluvia de flechas",
		fr = "Pluie de flèches",
		ja = "矢の雨",
		ko = "화살비",
		pl = "Nawałnica strzał",
		ptBR = "Chuva de Flechas",
		zhCN = "箭雨"
	},
	stat_description_arrow_rain = {
		de = "Eine Pfeilsalve, die 10 Fernkampf <img=unit_icons:tag_ranged,icon_size/>-Schaden verursacht.",
		en = "Град стрел, наносящий 10 ед. урона дальнего боя <img=unit_icons:tag_ranged,icon_size/>.",
		es = "Una lluvia de flechas que inflige 10 de daño a distancia <img=unit_icons:tag_ranged,icon_size/>.",
		fr = "Une volée de flèches infligeant 10 pts de dégâts à distance <img=unit_icons:tag_ranged,icon_size/>.",
		ja = "遠隔<img=unit_icons:tag_ranged,icon_size/>ダメージを10与える、 矢の雨。 ",
		ko = "원거리 대미지 <img=unit_icons:tag_ranged,icon_size/> 10을 주는 화살비입니다.",
		pl = "Seria strzał zadających 10 pkt obrażeń dystansowych <img=unit_icons:tag_ranged,icon_size/>.",
		ptBR = "Uma série de flechas, causando 10 de dano À Distância <img=unit_icons:tag_ranged,icon_size/>.",
		zhCN = "箭如雨下， 造成10点远程 <img=unit_icons:tag_ranged,icon_size/> 伤害。 "
	},
	stat_name_summon_elementals = {
		de = "Ein zufälliges <color=highlight>Elementar</color> wird alle 20 Sekunden beschworen.",
		en = "Каждые 20 секунд призывается случайный <color=highlight>Элементаль</color>.",
		es = "Se invoca un <color=highlight>elemental</color> al azar cada 20 segundos.",
		fr = "Un <color=highlight>Élémentaire</color> aléatoire est invoqué toutes les 20 secondes.",
		ja = "20秒ごとにランダムな<color=highlight>精霊</color>が1体召喚される。 ",
		ko = "20초마다 무작위 <color=highlight>정령</color>를 소환합니다.",
		pl = "Co 20 sekund przywoływany jest losowy <color=highlight>żywiołak</color>.",
		ptBR = "Um <color=highlight>Elemental</color> aleatório é conjurado a cada 20 segundos.",
		zhCN = "每20秒随机召唤一只<color=highlight>元素生物</color>。 "
	},
	stat_name_elementals = {
		de = "Elementare",
		en = "Элементали",
		es = "Elementales",
		fr = "Élémentaires",
		ja = "精霊",
		ko = "정령",
		pl = "Żywiołaki",
		ptBR = "Elementais",
		zhCN = "元素生物"
	},
	stat_description_elementals = {
		de = "Herbeigerufene Kreaturen, die Magie <img=unit_icons:tag_magic,icon_size/>-Schaden verursachen und Stapel <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/>, <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/> oder or<color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> zufügen.",
		en = "Призванные существа, наносящие магический урон <img=unit_icons:tag_magic,icon_size/> и накладывающие <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/>, <color=cold>Озноб</color> <img=stack_icons:chilled,icon_size/> или <color=plague>Чуму</color> <img=stack_icons:plague,icon_size/>.",
		es = "Criaturas invocadas que infligen daño mágico <img=unit_icons:tag_magic,icon_size/> y acumulaciones de <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/>, <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> o <color=plague>plaga</color> <img=stack_icons:plague,icon_size/>.",
		fr = "Créatures conjurées infligeant des dégâts de Magie <img=unit_icons:tag_magic,icon_size/> ainsi que des cumuls de <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/>, <color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/>, ou <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		ja = "魔法<img=unit_icons:tag_magic,icon_size/>ダメージに加え、 <color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>、 <color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>、 <color=plague>疫病</color> <img=stack_icons:plague,icon_size/>のうちのどれかのスタックを与える生き物。 ",
		ko = "마법 <img=unit_icons:tag_magic,icon_size/> 대미지와 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/>, <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 또는 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 스택을 부여하는 소환수입니다.",
		pl = "Przyzywane istoty zadające magiczne obrażenia <img=unit_icons:tag_magic,icon_size/> i punkty efektu <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/>, <color=cold>wychłodzenie</color> <img=stack_icons:chilled,icon_size/>, lub <color=plague>zaraza</color> <img=stack_icons:plague,icon_size/>.",
		ptBR = "São criaturas conjuradas que causam dano Mágico <img=unit_icons:tag_magic,icon_size/> e pontos acumulativos de <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/>, <color=cold>Refrigerado</color> <img=stack_icons:chilled,icon_size/> ou <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		zhCN = "魔法生物， 造成魔法 <img=unit_icons:tag_magic,icon_size/> 伤害， 并施加<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/>、 <color=cold>寒气</color> <img=stack_icons:chilled,icon_size/>或<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 效果。 "
	},
	stat_name_performance_enabled = {
		de = "Ensemble <img=unit_icons:tag_troupe,icon_size/>-Einheiten erhalten bei jedem Krit. <img=damage_icon:icon_crit,icon_size/>, Ausweichen <img=damage_icon:icon_dodge,icon_size/> und <color=highlight>Kill</color> einen Stapel <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/>.",
		en = "Юниты <img=unit_icons:tag_troupe,icon_size/> Труппы получают один эффект <color=TROUPE1>Выступления</color> <img=stack_icons:performance,icon_size/> за каждый крит <img=damage_icon:icon_crit,icon_size/>, уклонение <img=damage_icon:icon_dodge,icon_size/> и <color=highlight>убийство</color>.",
		es = "Las unidades de tropa <img=unit_icons:tag_troupe,icon_size/> obtienen una acumulación de <color=TROUPE1>rendimiento</color> <img=stack_icons:performance,icon_size/> por cada crítico <img=damage_icon:icon_crit,icon_size/>, esquiva <img=damage_icon:icon_dodge,icon_size/> y <color=highlight>asesinato</color>.",
		fr = "Les unités de type Piétaille <img=unit_icons:tag_troupe,icon_size/> gagnent un cumul de <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/> à chaque coup critique <img=damage_icon:icon_crit,icon_size/>, esquive <img=damage_icon:icon_dodge,icon_size/> et <color=highlight>élimination</color>.",
		ja = "劇団員<img=unit_icons:tag_troupe,icon_size/>ユニットはクリティカル<img=damage_icon:icon_crit,icon_size/>、 回避<img=damage_icon:icon_dodge,icon_size/>、 <color=highlight>キル</color>ごとに<color=TROUPE1>演奏</color> <img=stack_icons:performance,icon_size/>を1スタック獲得する。 ",
		ko = "트룹 <img=unit_icons:tag_troupe,icon_size/> 유닛은 치명타 <img=damage_icon:icon_crit,icon_size/> , 회피 <img=damage_icon:icon_dodge,icon_size/> , <color=highlight>처치</color> 시마다 <color=TROUPE1>퍼포먼스</color> <img=stack_icons:performance,icon_size/> 중첩을 얻습니다.",
		pl = "Jednostki trupy <img=unit_icons:tag_troupe,icon_size/> zyskują punkt efektu  <color=TROUPE1>występ</color> <img=stack_icons:performance,icon_size/> za każdy cios kryt. <img=damage_icon:icon_crit,icon_size/>, unik <img=damage_icon:icon_dodge,icon_size/> i <color=highlight>zabicie</color>.",
		ptBR = "As unidades de Trupe <img=unit_icons:tag_troupe,icon_size/> ganham um ponto de acúmulo de <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/> para cada crítico <img=damage_icon:icon_crit,icon_size/>, esquiva <img=damage_icon:icon_dodge,icon_size/> e <color=highlight>abate</color>. ",
		zhCN = "剧团 <img=unit_icons:tag_troupe,icon_size/> 单位在每次暴击 <img=damage_icon:icon_crit,icon_size/>、 闪避 <img=damage_icon:icon_dodge,icon_size/> 和 <color=highlight>击杀</color> 时， 叠加1层 <color=TROUPE1>演出</color> <img=stack_icons:performance,icon_size/>状态。 "
	},
	stat_name_performance = {
		de = "Performance <img=stack_icons:performance,icon_size/>",
		en = "Выступление <img=stack_icons:performance,icon_size/>",
		es = "Rendimiento <img=stack_icons:performance,icon_size/>",
		fr = "Performance <img=stack_icons:performance,icon_size/>",
		ja = "演奏<img=stack_icons:performance,icon_size/>",
		ko = "퍼포먼스 <img=stack_icons:performance,icon_size/>",
		pl = "Występ <img=stack_icons:performance,icon_size/>",
		ptBR = "Performance <img=stack_icons:performance,icon_size/>",
		zhCN = "演出 <img=stack_icons:performance,icon_size/>"
	},
	stat_description_performance = {
		de = "Bei 20 Stapeln <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/> wird ein <color=highlight>Crescendo</color> ausgelöst. Die Einheit entfesselt Musiknoten, die umherspringen und Gegnern in der Nähe Schaden zufügen.",
		en = "При накоплении 20 эффектов <color=TROUPE1>Выступления</color> <img=stack_icons:performance,icon_size/> срабатывает <color=highlight>Крещендо</color>. Юнит выпускает музыкальные ноты, которые отскакивают вокруг и наносят урон ближайшим врагам.",
		es = "Al alcanzar 20 acumulaciones de <color=TROUPE1>rendimiento</color> <img=stack_icons:performance,icon_size/>, se activa un <color=highlight>crescendo</color>. La unidad lanza notas musicales que rebotan e infligen daño a los enemigos cercanos.",
		fr = "Atteindre 20 cumuls de <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/> déclenche un <color=highlight>Crescendo</color>. L’unité libère alors des notes de musique qui ricochent et infligent des dégâts aux ennemis proches.",
		ja = "<color=TROUPE1>演奏</color> <img=stack_icons:performance,icon_size/>が20スタックに達すると、 <color=highlight>クレッシェンド</color>が発動する。 ユニットが音符を放ち、 放たれた音符は跳ね回りながら近くの敵にダメージを与える。 ",
		ko = "<color=TROUPE1>퍼포먼스</color> <img=stack_icons:performance,icon_size/>가 20회 중첩 시 <color=highlight>크레센도</color>가 발동됩니다. 유닛이 음표를 방출해 주변에 튕기며 적에게 피해를 줍니다.",
		pl = "Po osiągnięciu 20 punktów efektu <color=TROUPE1>występ</color> <img=stack_icons:performance,icon_size/> aktywowane zostaje <color=highlight>crescendo</color>. Jednostka emituje nuty, które odbijają się i zadają obrażenia pobliskim wrogom.",
		ptBR = "Ao atingir 20 pontos de acúmulo de <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/>, libera um <color=highlight>Crescendo</color>. A unidade solta notas musicais que rebaterão e causarão dano aos inimigos nas proximidades.",
		zhCN = "<color=TROUPE1>演出</color> <img=stack_icons:performance,icon_size/> 叠加至20层时， 触发<color=highlight>渐强</color>状态。 该单位将发射音符， 音符在周围弹跳， 对附近敌人造成伤害。 "
	},
	stat_name_habitat = {
		de = "Habitat",
		en = "Среда обитания",
		es = "Hábitat",
		fr = "Habitat",
		ja = "生息地",
		ko = "서식지",
		pl = "Siedlisko",
		ptBR = "Habitat",
		zhCN = "栖息地"
	},
	stat_description_habitat = {
		de = "Pro 5 in einem Gebiet erzeugter <color=BEAST1>Habitate</color> sprießt ein <color=good_green>hilfreicher Strauch</color>: <color=good_green>Dornenpflanzen</color> feuern Projektile auf Gegner. <color=good_green>Heilblumen</color> stellen bei Verbündeten in der Nähe Leben wieder her.",
		en = "За каждые 5 созданных в одной области участков <color=BEAST1>Среды обитания</color> вырастает <color=good_green>полезный куст</color>: <color=good_green>Колючие растения</color> выпускают снаряды по врагам, а <color=good_green>Целебные цветы</color> восстанавливают здоровье ближайших союзников.",
		es = "Por cada 5 <color=BEAST1>hábitats</color> generados en una zona, brota un <color=good_green>arbusto útil</color>. Las <color=good_green>plantas con espinas</color> disparan proyectiles a los enemigos y las <color=good_green>flores curativas</color> devuelven PS a los aliados.",
		fr = "Pour chaque groupe de 5 <color=BEAST1>Habitats</color> apparus dans une zone, un <color=good_green>arbuste bienveillant</color> pousse : les <color=good_green>plantes épineuses</color> tirent des projectiles sur les ennemis, tandis que les <color=good_green>fleurs soignantes</color> restaurent les PV des alliés proches.",
		ja = "範囲内に<color=BEAST1>生息地</color>が5つ出現するごとに、 <color=good_green>有益な低木</color>が生える。 <color=good_green>トゲ植物</color>は敵に投射物を放ち、 <color=good_green>治癒の花</color>は近くの味方のHPを回復する。 ",
		ko = "현재 지역에 <color=BEAST1>서식지</color> 가 5개 생성될 때마다 <color=good_green>이로운 식물</color>이 하나씩 싹을 틔웁니다. <color=good_green>가시 나무</color>는 발사체를 발사해 적을 공격합니다. <color=good_green>치유 꽃</color>은 근처에 위치한 아군의 체력을 회복시켜줍니다.",
		pl = "Po każdych 5 <color=BEAST1>siedliskach</color> utworzonych na obszarze pojawia się <color=good_green>pomocny krzak</color>: <color=good_green>Rośliny z kolcami</color> strzelają pociskami w stronę wrogów. <color=good_green>Lecznicze kwiaty</color> przywracają pobliskim sojusznikom PŻ.",
		ptBR = "A cada 5 unidades de <color=BEAST1>Habitat</color> geradas em uma área, brota um <color=good_green>arbusto prestativo</color>: As <color=good_green>plantas com espinhos</color> disparam projéteis nos inimigos. As <color=good_green>flores curativas</color> restauram os PV do aliado nas proximidades.",
		zhCN = "一片区域内每创造出5片<color=BEAST1>栖息地</color>， 就会长出一片<color=good_green>能辅助你战斗的灌木</color>： <color=good_green>荆棘丛</color>会向敌人投掷尖刺。 <color=good_green>疗伤花</color>则会恢复附近友方单位的生命值。 "
	},
	stat_name_incisive = {
		de = "Präzise <img=stack_icons:incisive,icon_size/>",
		en = "Точность <img=stack_icons:incisive,icon_size/>",
		es = "Incisión <img=stack_icons:incisive,icon_size/>",
		fr = "Incisif <img=stack_icons:incisive,icon_size/>",
		ja = "鋭敏<img=stack_icons:incisive,icon_size/>",
		ko = "예리 <img=stack_icons:incisive,icon_size/>",
		pl = "Celność <img=stack_icons:incisive,icon_size/>",
		ptBR = "Incisivo <img=stack_icons:incisive,icon_size/>",
		zhCN = "洞察 <img=stack_icons:incisive,icon_size/>"
	},
	stat_description_incisive = {
		de = "Einheit erhält 1 % erhöhte Chance auf <color=highlight>Krit.</color> <img=damage_icon:icon_crit,icon_size/> für jeden Stapel <color=highlight>Präzise</color>.",
		en = "Юнит получает фиксированный 1% шанса <color=crit>крита</color> <img=damage_icon:icon_crit,icon_size/> за каждый эффект <color=highlight>Точности</color>.",
		es = "La unidad obtiene un 1 % fijo de probabilidad de <color=crit>crítico</color> <img=damage_icon:icon_crit,icon_size/> por cada acumulación de <color=highlight>incisión</color>.",
		fr = "L’unité obtient 1 % de probabilité de <color=crit>coup critique</color> <img=damage_icon:icon_crit,icon_size/> fixe pour chaque cumul d’<color=highlight>Incisif</color>.",
		ja = "<color=highlight>鋭敏</color>のスタックごとに<color=crit>クリティカル率</color> <img=damage_icon:icon_crit,icon_size/>が1%固定で増加する。 ",
		ko = "<color=highlight>예리</color> 스택 1개당 <color=crit>치명</color> <img=damage_icon:icon_crit,icon_size/> 확률이 1% 증가합니다.",
		pl = "Szansa na <color=crit>cios kryt.</color> <img=damage_icon:icon_crit,icon_size/> jednostki wzrasta o 1% za każdy punkt efektu <color=highlight>celność</color>.",
		ptBR = "A unidade ganha um fixo de 1% de chance de <color=crit>crítico</color> <img=damage_icon:icon_crit,icon_size/> para cada ponto acumulado de <color=highlight>Incisivo</color>.",
		zhCN = "每叠加1层<color=highlight>洞察</color>， 单位提高1%<color=crit>暴击</color> <img=damage_icon:icon_crit,icon_size/> 率。 "
	},
	stat_name_rampage = {
		de = "Wüten <img=stack_icons:rampage,icon_size/>",
		en = "Неистовство <img=stack_icons:rampage,icon_size/>",
		es = "Desenfreno <img=stack_icons:rampage,icon_size/>",
		fr = "Folie furieuse <img=stack_icons:rampage,icon_size/>",
		ja = "暴走<img=stack_icons:rampage,icon_size/>",
		ko = "광폭<img=stack_icons:rampage,icon_size/>",
		pl = "Szał <img=stack_icons:rampage,icon_size/>",
		ptBR = "Fúria <img=stack_icons:rampage,icon_size/>",
		zhCN = "狂暴<img=stack_icons:rampage,icon_size/>"
	},
	stat_description_rampage = {
		de = "Einheit erhält pro Kill 2 % mehr Schaden. Beim Töten erleidet sie pro Stapel von Wüten <img=stack_icons:rampage,icon_size/> 0,5 % ihrer maximalen Gesundheit als Schaden (durch Rüstung minimiert).",
		en = "Юнит получает 2% урона за каждое убийство. При убийстве он получает урон, равный 0,5% от максимального здоровья за каждый эффект Неистовства <img=stack_icons:rampage,icon_size/> (уменьшается бронёй).",
		es = "La unidad obtiene un 2 % de daño por asesinato. Al matar, la unidad sufre daño igual al 0,5 % de su salud máxima (mitigada por la armadura) por cada acumulación de desenfreno <img=stack_icons:rampage,icon_size/>.",
		fr = "L’unité gagne 2 % de dégâts par ennemi tué. À chaque élimination, elle subit des dégâts équivalents à 0,5 % de ses PV max. (atténués par l’armure) par cumul de Folie furieuse <img=stack_icons:rampage,icon_size/>.",
		ja = "敵を倒すたびにダメージが2%増加する。 キル時、 暴走<img=stack_icons:rampage,icon_size/>のスタックごとに最大HPの0.5%に等しいダメージ（アーマーで軽減される）を受ける。 ",
		ko = "유닛이 적을 처치할 때마다 공격력이 2% 증가합니다. 적 처치 시 광폭<img=stack_icons:rampage,icon_size/> 스택 1개당 최대 체력의 0.5%에 해당하는 대미지를 받습니다 (방어력으로 경감 가능).",
		pl = "Jednostka zyskuje 2% obrażeń za każde zabicie. Przy zabiciu otrzymuje obrażenia równe 0,5% maksymalnego zdrowia (redukowane przez pancerz) za każdy punkt efektu szał <img=stack_icons:rampage,icon_size/>.",
		ptBR = "A unidade ganha 2% de dano por abate. Em cada abate, a unidade recebe dano igual a 0.5% da saúde máxima (atenuada pela armadura) por cada acúmulo de Fúria <img=stack_icons:rampage,icon_size/>.",
		zhCN = "每次击杀时， 单位提升2%伤害。 击杀时， 每层狂暴 <img=stack_icons:rampage,icon_size/> 状态会对单位造成其最大生命值0.5%的伤害（可被护甲减免）。 "
	},
	stat_name_instakill = {
		de = "Sofortiger Tod <img=stack_icons:instakill,icon_size/>",
		en = "Мгновенная смерть <img=stack_icons:instakill,icon_size/>",
		es = "Muerte instantánea <img=stack_icons:instakill,icon_size/>",
		fr = "Mort instantanée <img=stack_icons:instakill,icon_size/>",
		ja = "即殺<img=stack_icons:instakill,icon_size/>",
		ko = "즉사<img=stack_icons:instakill,icon_size/>",
		pl = "Natychmiastowa śmierć <img=stack_icons:instakill,icon_size/>",
		ptBR = "Morte instantânea <img=stack_icons:instakill,icon_size/>",
		zhCN = "秒杀<img=stack_icons:instakill,icon_size/>"
	},
	stat_description_instakill = {
		de = "Nicht-Boss-Einheiten sterben sofort.",
		en = "Небоссовые юниты умирают мгновенно.",
		es = "Las unidades que no sean jefes mueren al instante.",
		fr = "Les unités de type non boss meurent instantanément.",
		ja = "ボス以外のユニットが即死する。 ",
		ko = "보스가 아닌 유닛들이 즉시 사망합니다.",
		pl = "Jednostki niebędące bossami giną natychmiast.",
		ptBR = "As unidades não consideradas chefes morrem instantaneamente.",
		zhCN = "秒杀非首领单位。 "
	},
	stat_name_revenance = {
		de = "Wiedergänger <img=stack_icons:revenance,icon_size/>",
		en = "Возвращение <img=stack_icons:revenance,icon_size/>",
		es = "Resurgimiento <img=stack_icons:revenance,icon_size/>",
		fr = "Zèle <img=stack_icons:revenance,icon_size/>",
		ja = "復活<img=stack_icons:revenance,icon_size/>",
		ko = "망령 <img=stack_icons:revenance,icon_size/>",
		pl = "Oddanie <img=stack_icons:revenance,icon_size/>",
		ptBR = "Ressurgimento <img=stack_icons:revenance,icon_size/>",
		zhCN = "不眠 <img=stack_icons:revenance,icon_size/>"
	},
	stat_description_revenance = {
		de = "Die Einheit wird um 1 % schneller pro Stapel von Wiedergänger<img=stack_icons:revenance,icon_size/> wiedererweckt.",
		en = "Юнит возрождается на 1% быстрее за каждый эффект Возвращения <img=stack_icons:revenance,icon_size/>",
		es = "La unidad reaparece un 1 % más deprisa por cada acumulación de resurgimiento <img=stack_icons:revenance,icon_size/>.",
		fr = "L’unité réapparaît 1 % plus vite par cumul de Zèle <img=stack_icons:revenance,icon_size/>.",
		ja = "復活<img=stack_icons:revenance,icon_size/>のスタックごとにユニットのリスポーン速度が1%増加する。 ",
		ko = "망령<img=stack_icons:revenance,icon_size/> 스택 1개당 유닛 부활 속도가 1%씩 빨라집니다.",
		pl = "Jednostka odradza się o 1% szybciej za każdy punkt efektu oddanie g=stack_icons:revenance,icon_size/>.",
		ptBR = "A unidade renasce 1% mais rápido por cada ponto acumulado de Ressurgimento <img=stack_icons:revenance,icon_size/>",
		zhCN = "每叠加一层不眠 <img=stack_icons:revenance,icon_size/>， 单位提高1%复活速度。 "
	},
	stat_name_slumber = {
		de = "Schlummer <img=stack_icons:slumber,icon_size/>",
		en = "Дрёма <img=stack_icons:slumber,icon_size/>",
		es = "Somnolencia <img=stack_icons:slumber,icon_size/>",
		fr = "Torpeur <img=stack_icons:slumber,icon_size/>",
		ja = "微睡み<img=stack_icons:slumber,icon_size/>",
		ko = "수면 <img=stack_icons:slumber,icon_size/>",
		pl = "Letarg <img=stack_icons:slumber,icon_size/>",
		ptBR = "Sonolência <img=stack_icons:slumber,icon_size/>",
		zhCN = "沉眠 <img=stack_icons:slumber,icon_size/>"
	},
	stat_description_slumber = {
		de = "Die Einheit wird um 10 % langsamer pro Stapel Schlummer <img=stack_icons:slumber,icon_size/> wiedererweckt.",
		en = "Юнит возрождается на 10% медленнее за каждый эффект Дрёмы <img=stack_icons:slumber,icon_size/>",
		es = "La unidad reaparece un 10 % más despacio por cada acumulación de somnolencia <img=stack_icons:slumber,icon_size/>.",
		fr = "L’unité réapparaît 10 % plus lentement par cumul de Torpeur <img=stack_icons:slumber,icon_size/>.",
		ja = "微睡み<img=stack_icons:slumber,icon_size/>のスタックごとにユニットのリスポーン速度が10%減少する。 ",
		ko = "수면<img=stack_icons:slumber,icon_size/> 스택 1개당 유닛 부활 속도가 10% 느려집니다.",
		pl = "Jednostka odradza się o 10% wolniej za każdy punkt efektu letarg <img=stack_icons:slumber,icon_size/>.",
		ptBR = "A unidade renasce 10% mais lenta por cada ponto acumulado de Sonolência <img=stack_icons:slumber,icon_size/>",
		zhCN = "每叠加一层沉眠 <img=stack_icons:slumber,icon_size/>， 单位降低10%复活速度。 "
	},
	stat_name_rot = {
		de = "Fäulnis <img=stack_icons:rot,icon_size/>",
		en = "Гниение <img=stack_icons:rot,icon_size/>",
		es = "Podredumbre <img=stack_icons:rot,icon_size/>",
		fr = "Putréfaction <img=stack_icons:rot,icon_size/>",
		ja = "腐敗<img=stack_icons:rot,icon_size/>",
		ko = "부패 <img=stack_icons:rot,icon_size/>",
		pl = "Rozkład <img=stack_icons:rot,icon_size/>",
		ptBR = "Putrefação <img=stack_icons:rot,icon_size/>",
		zhCN = "腐烂 <img=stack_icons:rot,icon_size/>"
	},
	stat_description_rot = {
		de = "Einheiten mit <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> erhalten jede Sekunde einen weiteren Stapel. Sobald eine Einheit 100 Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> hat, stirbt sie.",
		en = "Юниты с <color=rot>Гниением</color> <img=stack_icons:rot,icon_size/> каждую секунду получают ещё один эффект. Когда у юнита накапливается 100 эффектов <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>, он умирает.",
		es = "Las unidades con <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> obtienen una acumulación adicional a cada segundo. Una vez que una unidad tiene 100 acumulaciones de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>, muere.",
		fr = "Les unités ayant <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> obtiennent un cumul supplémentaire à chaque seconde. À 100 cumuls de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>, l’unité meurt.",
		ja = "<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を持つユニットは、 毎秒追加で1スタックを獲得する。 <color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>が100スタックに達すると、 死亡する。 ",
		ko = "<color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택을 지닌 유닛들은 매 초마다 추가로 부패 스택이 쌓입니다. <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택이 100이 되면, 해당 유닛은 사망합니다.",
		pl = "Jednostki dotknięte <color=rot>rozkładem</color> <img=stack_icons:rot,icon_size/> co sekundę otrzymują dodatkowy punkt efektu. Gdy jednostka będzie mieć 100 punktów <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/>, umiera.",
		ptBR = "As unidades com <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> ganham um acúmulo adicional a cada segundo. Quando uma unidade tiver 100 pontos acumulados de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>, ela morrerá.",
		zhCN = "拥有<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 状态的单位每秒额外叠加1层状态。 累计叠加100层<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 之后， 该单位就会死亡。 "
	},
	stat_name_reanimated_enemies = {
		de = "Reanimiert",
		en = "Оживлённый",
		es = "Reanimación",
		fr = "Ranimé",
		ja = "再生",
		ko = "부활",
		pl = "Ożywieniec",
		ptBR = "Reanimado",
		zhCN = "征召"
	},
	stat_description_reanimated_enemies = {
		de = "Reanimierte Gegner kämpfen auf deiner Seite und erscheinen mit mindestens einem Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>.",
		en = "Оживлённые враги сражаются на вашей стороне и появляются как минимум с одним эффектом <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>.",
		es = "Los enemigos reanimados luchan en tu bando y se generan con, al menos, 1 acumulación de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>.",
		fr = "Les ennemis ranimés combattent à vos côtés et apparaissent avec au moins un cumul de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>.",
		ja = "再生した敵が<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を1スタック以上持って復活し、 味方として戦う。 ",
		ko = "부활한 적들은 아군이 되지만, 최소 1개의 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택을 가지고 소환됩니다.",
		pl = "Wrogowie-ożywieńcy walczą po twojej stronie i gdy się pojawiają, mają co najmniej jeden punkt <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/>.",
		ptBR = "Os inimigos reanimados lutam ao seu lado e aparecem com pelo menos um ponto acumulado de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>.",
		zhCN = "受到征召的敌方单位会为你而战， 并且入队时至少拥有1层<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 状态。 "
	},
	stat_name_plague = {
		de = "Seuche <img=stack_icons:plague,icon_size/>",
		en = "Чума <img=stack_icons:plague,icon_size/>",
		es = "Plaga <img=stack_icons:plague,icon_size/>",
		fr = "Peste <img=stack_icons:plague,icon_size/>",
		ja = "疫病<img=stack_icons:plague,icon_size/>",
		ko = "전염병 <img=stack_icons:plague,icon_size/>",
		pl = "Zaraza <img=stack_icons:plague,icon_size/>",
		ptBR = "Peste <img=stack_icons:plague,icon_size/>",
		zhCN = "瘟疫 <img=stack_icons:plague,icon_size/>"
	},
	stat_description_plague = {
		de = "Pro Auslösung erleidet die Einheit Schaden in Höhe von 0,25 % der <color=highlight>maximalen Gesundheit</color> pro Stapel <color=plague>Seuche</color>. Bei jeder Auslösung breitet sich <color=plague>Seuche</color> auf zwei Einheiten in der Nähe aus.",
		en = "Юнит получает урон, равный 0,25% от <color=highlight>максимального здоровья</color>, за каждый эффект <color=plague>Чумы</color> при каждом срабатывании. При срабатывании <color=plague>Чума</color> распространяется на два ближайших юнита.",
		es = "La unidad sufre una cantidad de daño igual a un 0,25 % de su <color=highlight>salud máxima</color> por cada acumulación de <color=plague>plaga</color> por tick. En el tick, la <color=plague>plaga</color> se contagia a dos unidades cercanas.",
		fr = "L’unité subit des dégâts équivalents à 0,25 % de ses <color=highlight>PV max</color> pour chaque cumul de <color=plague>Peste</color> par tick. À chaque tick, la <color=plague>Peste</color> se propage à deux unités proches.",
		ja = "発動するたび、 <color=plague>疫病</color>のスタックごとにユニットが<color=highlight>最大HP</color>の0.25%に等しいダメージを受ける。 発動時、 <color=plague>疫病</color>が近くの2体のユニットに蔓延する。 ",
		ko = "<color=plague>전염병</color> 스택 1개당 틱마다 <color=highlight>최대 체력</color>의 0.25%에 해당하는 대미지를 입습니다. 틱 발동 시, <color=plague>전염병</color>은 근처의 2개 유닛에게 전염됩니다.",
		pl = "Co określoną ilość czasu jednostka otrzymuje obrażenia równe 0,25% <color=highlight>maks. zdrowia</color> za każdy punkt efektu <color=plague>zaraza</color>. Gdy to się dzieje, <color=plague>Zaraza</color> przenosi się na dwie kolejne pobliskie jednostki.",
		ptBR = "As unidades recebem dano igual a 0.25% da <color=highlight>saúde máxima</color> por cada ponto acumulado de <color=plague>Peste</color> por cada tique. A cada tique, a <color=plague>Peste</color> é propagada para duas unidades nas proximidades.",
		zhCN = "每次结算时， 每层<color=plague>瘟疫</color>会对单位造成等同于其最大生命值0.25%的伤害。 每次结算时， <color=plague>瘟疫</color>会传染给附近的两个单位。 "
	},
	stat_name_chilled = {
		de = "Verkühlt <img=stack_icons:chilled,icon_size/>",
		en = "Озноб <img=stack_icons:chilled,icon_size/>",
		es = "Enfriamiento <img=stack_icons:chilled,icon_size/>",
		fr = "Engourdissement <img=stack_icons:chilled,icon_size/>",
		ja = "冷気<img=stack_icons:chilled,icon_size/>",
		ko = "냉기 <img=stack_icons:chilled,icon_size/>",
		pl = "Wychłodzenie <img=stack_icons:chilled,icon_size/>",
		ptBR = "Refrigerado <img=stack_icons:chilled,icon_size/>",
		zhCN = "寒气 <img=stack_icons:chilled,icon_size/>"
	},
	stat_description_chilled = {
		de = "Pro Stapel <color=cold>Verkühlt</color> sinkt die Angriffsrate um 2 % und die Bewegungsgeschwindigkeit um 5 %. 20 Stapel <color=cold>Verkühlt</color> werden in einen Stapel <color=cold>Erfroren</color> <img=stack_icons:frozen,icon_size/> umgewandelt.",
		en = "Снижает скорость атаки на 2% и скорость передвижения на 5% за каждый эффект <color=cold>Озноба</color>. 20 эффектов <color=cold>Озноба</color> превращаются в один эффект <color=cold>Заморозки</color> <img=stack_icons:frozen,icon_size/>",
		es = "Disminuye en un 2 % la frecuencia de ataque y en un 5 % la velocidad de movimiento por cada acumulación de <color=cold>enfriamiento</color>. 20 acumulaciones de <color=cold>enfriamiento</color> se convierten en 1 acumulación de <color=cold>congelación</color> <img=stack_icons:frozen,icon_size/>.",
		fr = "Diminue la vitesse d’attaque de 2 % et la vitesse de déplacement de 5 % par cumul d’<color=cold>Engourdissement</color>. 20 cumuls d’<color=cold>Engourdissement</color> sont convertis en un cumul de <color=cold>Gel</color> <img=stack_icons:frozen,icon_size/>.",
		ja = "<color=cold>冷気</color>のスタックごとに攻撃速度が2%、 移動速度が5%減少する。 <color=cold>冷気</color>が20スタックに達すると、 <color=cold>凍結</color> <img=stack_icons:frozen,icon_size/>1スタックに変換される。 ",
		ko = "<color=cold>냉기</color> 스택 1개당 이동속도 5%, 공격속도 2%가 감소합니다. <color=cold>냉기</color> 스택이 20개 쌓일 때마다 <color=cold>빙결</color> <img=stack_icons:frenzy,icon_size/> 스택 1개로 전환됩니다.",
		pl = "Zmniejsza prędkość ataku o 2%, a prędkość poruszania się o 5% za każdy punkt <color=cold>wychłodzenia</color>. 20 punktów <color=cold>wychłodzenia</color> zamienia się w 1 punkt <color=cold>zamarznięcia</color> <img=stack_icons:frozen,icon_size/>.",
		ptBR = "Reduz a frequência de ataque em 2% e a velocidade de movimento em 5% por cada ponto acumulado de <color=cold>Refrigerado</color>. 20 pontos acumulados de <color=cold>Refrigerado</color> são convertidos para um ponto acumulado de <color=cold>Congelado</color> <img=stack_icons:frozen,icon_size/>",
		zhCN = "每叠加一层<color=cold>寒气</color>， 攻击速度降低2%， 移动速度降低5%。 20层<color=cold>寒气</color>会转化为1层<color=cold>霜冻</color> <img=stack_icons:frozen,icon_size/>。 "
	},
	stat_name_frozen = {
		de = "Erfroren <img=stack_icons:frozen,icon_size/>",
		en = "Заморозка <img=stack_icons:frozen,icon_size/>",
		es = "Congelación <img=stack_icons:frozen,icon_size/>",
		fr = "Gel <img=stack_icons:frozen,icon_size/>",
		ja = "凍結<img=stack_icons:frozen,icon_size/>",
		ko = "빙결 <img=stack_icons:frenzy,icon_size/>",
		pl = "Zamarznięcie <img=stack_icons:frozen,icon_size/>",
		ptBR = "Congelado <img=stack_icons:frozen,icon_size/>",
		zhCN = "霜冻 <img=stack_icons:frozen,icon_size/>"
	},
	stat_description_frozen = {
		de = "Wenn eine Einheit <color=cold>Erfroren</color> ist, kann sie sich nicht bewegen, angreifen oder ausweichen <img=damage_icon:icon_dodge,icon_size/>.",
		en = "Под действием <color=cold>Заморозки</color> юнит не может двигаться, атаковать или уклоняться <img=damage_icon:icon_dodge,icon_size/>",
		es = "Cuando una unidad sufre <color=cold>congelación</color>, no puede moverse, atacar ni esquivar <img=damage_icon:icon_dodge,icon_size/>.",
		fr = "Tant qu’une unité est <color=cold>gelée</color>, elle ne peut ni se déplacer, ni attaquer, ni esquiver <img=damage_icon:icon_dodge,icon_size/>.",
		ja = "<color=cold>凍結</color>中は、 移動・攻撃・回避<img=damage_icon:icon_dodge,icon_size/>できない。 ",
		ko = "<color=cold>빙결</color> 상태의 유닛은 이동, 공격, 회피 <img=damage_icon:icon_dodge,icon_size/>를 할 수 없습니다.",
		pl = "<color=cold>Zamarznięta</color> jednostka nie może się poruszać, atakować ani wykonywać uników <img=damage_icon:icon_dodge,icon_size/>.",
		ptBR = "Enquanto estiver <color=cold>Congelada</color>, a unidade não consegue se mover, atacar ou esquivar <img=damage_icon:icon_dodge,icon_size/>",
		zhCN = "陷入<color=cold>霜冻</color>状态的单位无法移动、 攻击或闪避。 <img=damage_icon:icon_dodge,icon_size/>"
	},
	stat_name_fear = {
		de = "Furcht <img=stack_icons:fear,icon_size/>",
		en = "Страх <img=stack_icons:fear,icon_size/>",
		es = "Miedo <img=stack_icons:fear,icon_size/>",
		fr = "Frayeur <img=stack_icons:fear,icon_size/>",
		ja = "恐怖<img=stack_icons:fear,icon_size/>",
		ko = "공포 <img=stack_icons:fear,icon_size/>",
		pl = "Strach <img=stack_icons:fear,icon_size/>",
		ptBR = "Amedrontado <img=stack_icons:fear,icon_size/>",
		zhCN = "恐惧<img=stack_icons:fear,icon_size/>"
	},
	stat_description_fear = {
		de = "Chance auf <color=crit>Krit.</color> <img=damage_icon:icon_crit,icon_size/> und <color=highlight>Ausweichen</color> <img=damage_icon:icon_dodge,icon_size/> werden um 10 % pro Stapel <color=highlight>Furcht</color> reduziert. Jede Sekunde reduziert <color=highlight>Furcht</color> alle <color=good_green>guten Stapel</color> um eins.",
		en = "Шанс <color=crit>крита</color> <img=damage_icon:icon_crit,icon_size/> и <color=highlight>уклонения</color> <img=damage_icon:icon_dodge,icon_size/> снижается на 10% за каждый эффект <color=highlight>Страха</color>. Каждую секунду <color=highlight>Страх</color> уменьшает все <color=good_green>положительные эффекты</color> на один.",
		es = "Disminuyen en un 10 % las probabilidades de <color=crit>crítico</color> <img=damage_icon:icon_crit,icon_size/> y de <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> por cada acumulación de <color=highlight>miedo</color>. Con cada segundo que pasa, el <color=highlight>miedo</color> reduce en 1 todas las <color=good_green>acumulaciones positivas</color>.",
		fr = "Les probabilités de <color=crit>coup critique</color> <img=damage_icon:icon_crit,icon_size/> et d’<color=highlight>esquive</color> <img=damage_icon:icon_dodge,icon_size/> sont réduites de 10 % pour chaque cumul de <color=highlight>Frayeur</color>. Chaque seconde, la <color=highlight>Frayeur</color> réduit tous les <color=good_green>cumuls positifs</color> d’un point.",
		ja = "<color=highlight>恐怖</color>のスタックごとに、 <color=crit>クリティカル</color> <img=damage_icon:icon_crit,icon_size/>率と<color=highlight>回避</color> <img=damage_icon:icon_dodge,icon_size/>率が10%減少する。 毎秒、 すべての<color=good_green>ポジティブなスタック</color>が1つ減る。 ",
		ko = "<color=highlight>공포</color> 스택 1개당 <color=crit>치명</color> <img=damage_icon:icon_crit,icon_size/> 및 <color=highlight>회피</color> <img=damage_icon:icon_dodge,icon_size/> 확률이 10% 감소합니다. <color=highlight>공포</color>는 매 초마다 모든 <color=good_green>버프 스택</color>을 하나씩 감소시킵니다.",
		pl = "Szansa na <color=crit>cios kryt.</color> <img=damage_icon:icon_crit,icon_size/> i <color=highlight>unik</color> <img=damage_icon:icon_dodge,icon_size/> są zmniejszone o 10% za każdy punkt <color=highlight>strachu</color>. Co sekundę <color=highlight>strach</color> zmniejsza <color=good_green>pozytywne efekty</color> o jeden punkt.",
		ptBR = "A chance de <color=crit>Crítico</color> <img=damage_icon:icon_crit,icon_size/> e <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> é reduzida em 10% por cada ponto acumulado de <color=highlight>Medo</color>. A cada segundo, o <color=highlight>Medo</color> reduz todos os <color=good_green>acúmulos positivos</color> em um.",
		zhCN = "每叠加一层<color=highlight>恐惧</color>， 单位<color=crit>暴击</color>率和<color=highlight>闪避率</color>降低10%。 <color=highlight>恐惧</color>会在每秒减少所有<color=good_green>正面状态</color>各1层。 "
	},
	stat_name_gravestone = {
		de = "Wenn eine verbündete Einheit stirbt, erscheint ein <color=highlight>zerstörbarer</color> Grabstein.",
		en = "При смерти союзного юнита появляется <color=highlight>разрушаемое</color> надгробие.",
		es = "Cuando una unidad aliada muere, genera una tumba <color=highlight>destruible</color>.",
		fr = "Lorsqu’une unité alliée meurt, elle fait apparaître une pierre tombale <color=highlight>destructible</color>.",
		ja = "味方ユニットが死亡すると、 <color=highlight>破壊可能</color>な墓石が出現する。 ",
		ko = "아군 유닛이 죽으면 <color=highlight>파괴 가능한 물체</color>인 묘비가 생성됩니다.",
		pl = "Gdy sojusznicza jednostka ginie, pojawia się nagrobek, który <color=highlight>można zniszczyć</color>.",
		ptBR = "Quando uma unidade aliada morrer, ela criará uma lápide <color=highlight>destrutível</color>.",
		zhCN = "友方单位死亡时， 制造一个<color=highlight>可破坏物</color>墓碑。 "
	},
	stat_name_destructibles_multiplier = {
		de = "Zerstörbare Objekte Häufigkeits-Multiplikator",
		en = "Множитель появления разрушаемых объектов",
		es = "Multiplicador de generación de destruibles",
		fr = "Multiplicateur d’apparition de destructibles",
		ja = "破壊可能出現倍率",
		ko = "파괴 가능 물체 생성 배율",
		pl = "Mnożnik obiektów, które można zniszczyć",
		ptBR = "Multiplicador de aparecimento de destrutíveis",
		zhCN = "可破坏物出现加成"
	},
	stat_description_destructibles_multiplier = {
		de = "Erhöht die Anzahl an <color=highlight>zerstörbaren Objekten</color>, die erscheinen.",
		en = "Увеличивает количество появляющихся <color=highlight>разрушаемых объектов</color>.",
		es = "Aumenta la cantidad de <color=highlight>destruibles</color> que se generan.",
		fr = "Augmente le nombre d’éléments <color=highlight>destructibles</color> générés.",
		ja = "出現する<color=highlight>破壊可能</color>なオブジェクトの数が増加する。 ",
		ko = "생성되는 <color=highlight>파괴 가능한 물체</color>의 수가 증가합니다.",
		pl = "Zwiększa liczbę pojawiających się obiektów, które <color=highlight>można zniszczyć</color>.",
		ptBR = "Aumenta a quantidade dos <color=highlight>destrutíveis</color> que aparecem.",
		zhCN = "增加地图中的<color=highlight>可破坏物</color>数量。 "
	},
	stat_name_destructibles_item_drop_chance = {
		de = "Gegenstands-Chance durch zerstörbare Objekte",
		en = "Шанс выпадения предмета из разрушаемого объекта",
		es = "Probabilidad de aparición de objetos con destruibles",
		fr = "Probabilité de butin des éléments destructibles",
		ja = "破壊可能アイテムドロップ率",
		ko = "파괴 가능한 아이템 등장 확률",
		pl = "Szansa na przedmiot z obiektu, który można zniszczyć",
		ptBR = "Chance de encontrar item destrutível",
		zhCN = "可破坏物物品掉率"
	},
	stat_description_destructibles_item_drop_chance = {
		de = "Zertrümmern von <color=highlight>zerstörbaren Objekten</color> hat die Chance, einen Gegenstand erscheinen zu lassen.",
		en = "Разрушение <color=highlight>разрушаемого объекта</color> может создать предмет.",
		es = "Romper un <color=highlight>destruible</color> tiene una probabilidad de generar un objeto.",
		fr = "Briser des <color=highlight>éléments destructibles</color> peut faire apparaître un objet.",
		ja = "<color=highlight>破壊可能</color>なオブジェクトを壊すと、 確率でアイテムが出現する。 ",
		ko = "<color=highlight>파괴 가능한 물체</color>를 파괴하면 확률적으로 아이템이 떨어집니다.",
		pl = "Zniszczenie obiektów, które <color=highlight> można zniszczyć</color> może dać ci przedmiot.",
		ptBR = "Quebrar um <color=highlight>destrutível</color> concederá uma chance de fazer aparecer um item.",
		zhCN = "破坏<color=highlight>可破坏物</color>时， 有几率掉落物品。 "
	},
	stat_name_fire_tornado = {
		de = "Feuertornado",
		en = "Огненный смерч",
		es = "Tornado de fuego",
		fr = "Tornade enflammée",
		ja = "炎の旋風",
		ko = "화염 폭풍",
		pl = "Ogniste tornado",
		ptBR = "Tornado Ígneo",
		zhCN = "火龙卷"
	},
	stat_description_fire_tornado = {
		de = "Bewegt sich zufällig umher und fügt Gegnern <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> zu. Limit von 10 auf einmal.",
		en = "Блуждает случайным образом и накладывает <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/> на ближайших врагов. Одновременно может быть активно не более 10.",
		es = "Se mueve aleatoriamente infligiendo <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/> a los enemigos cercanos. Límite: 10 activos a la vez.",
		fr = "Se déplace de manière aléatoire et applique <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/> aux ennemis proches. Limité à 10 tornades actives simultanément.",
		ja = "ランダムに動き回り、 近くの敵に<color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を付与する。 一度に10回まで発動可能。 ",
		ko = "주변을 무작위로 돌아다니면서 근처의 적에게 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 피해를 줍니다. 한번에 최대 10개까지만 사용 가능합니다.",
		pl = "Chaotycznie się przemieszcza, dając pobliskim wrogom efekt <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/>. Limit: 10 aktywnych jednocześnie.",
		ptBR = "Se move ao redor aleatoriamente e imbui os inimigos nas proximidades com a <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/>. Limite de 10 ativos por vez.",
		zhCN = "随机移动， 向附近的敌方施加<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 同一时间最多触发10次。 "
	},
	stat_name_grenade_on_death = {
		de = "Wenn eine verbündete Einheit stirbt, erscheint eine Granate. Die Granate fügt <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> zu",
		en = "При смерти союзного юнита появляется граната. Граната накладывает <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/>",
		es = "Cuando una unidad aliada muere, se genera una granada que inflige <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/>.",
		fr = "Une grenade apparaît lorsqu’une unité alliée est vaincue. Elle inflige <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/>.",
		ja = "味方ユニットの死亡時、 手榴弾が発生する。 手榴弾は<color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を与える。 ",
		ko = "아군 유닛이 사망하면 수류탄이 생성됩니다. 수류탄은 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 대미지를 줍니다.",
		pl = "Gdy ginie jednostka sojusznicza, pojawia się granat. Zadaje on <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/>",
		ptBR = "Uma granada é gerada quando uma unidade aliada morrer. A granada inflige <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/>",
		zhCN = "友方单位死亡时， 投下1枚手榴弹。 手榴弹会施加<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 "
	},
	stat_name_destructible_grenade = {
		de = "Beim Zertrümmern von <color=highlight>zerstörbaren Objekten</color> erscheint eine Granate, die <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> verursacht.",
		en = "При разрушении <color=highlight>разрушаемого объекта</color> появляется граната. Граната накладывает <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/>",
		es = "Cuando se rompe un <color=highlight>destruible</color>, se genera una granada que inflige <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/>.",
		fr = "Une grenade apparaît lorsqu’un <color=highlight>élément destructible</color> est détruit. Elle inflige <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/>.",
		ja = "<color=highlight>破壊可能</color>なオブジェクトを壊すと、 手榴弾が発生する。 手榴弾は<color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を与える。 ",
		ko = "<color=highlight>파괴 가능한 물체</color>를 부수면 수류탄이 생성되며, 해당 수류탄은 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 대미지를 입힙니다.",
		pl = "Po zniszczeniu przedmiotu, który <color=highlight>można zniszczyć</color> pojawia się granat. Zadaje on <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/>.",
		ptBR = "Uma granada é criada quando um <color=highlight>destrutível</color> for quebrado. A granada inflige a <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/>.",
		zhCN = "破坏<color=highlight>可破坏物</color>时， 投下1枚手榴弹。 手榴弹会施加<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 "
	},
	stat_name_regular_slimes_spawn_more_small_slimes = {
		de = "Große Schleimeinheiten erzeugen beim Tod 2 kleine Schleime.",
		en = "При смерти большие слаймы создают ещё 2 маленьких слайма.",
		es = "Al morir, las unidades de baba grandes generan otras 2 babas más pequeñas.",
		fr = "Lorsqu’ils sont éliminés, les gros gluants font apparaître 2 petits gluants.",
		ja = "死亡時、 大きなスライムが小さなスライム2体を出現させる。 ",
		ko = "대형 슬라임 유닛이 죽으면 작은 슬라임 2마리를 생성합니다.",
		pl = "Gdy duże śluzowe jednostki giną, przywołują 2 mniejsze.",
		ptBR = "Ao morrer, as unidades grandes de slimes criam 2 outras pequenas slimes.",
		zhCN = "死亡时， 大史莱姆单位会分裂出2只小史莱姆。 "
	},
	stat_name_curse_units_start_with_slumber = {
		de = "Verbündete Einheiten werden mit 5 Stapeln <color=bad_red>Schlummer</color> <img=stack_icons:slumber,icon_size/> wiedererweckt.",
		en = "Союзные юниты возрождаются с 5 эффектами <color=bad_red>Дрёмы</color> <img=stack_icons:slumber,icon_size/>",
		es = "Las unidades aliadas reaparecen con 5 acumulaciones de <color=bad_red>somnolencia</color> <img=stack_icons:slumber,icon_size/>.",
		fr = "Les unités alliées réapparaissent avec 5 cumuls de <color=bad_red>Torpeur</color> <img=stack_icons:slumber,icon_size/>.",
		ja = "味方ユニットが<color=bad_red>微睡み</color><img=stack_icons:slumber,icon_size/>を5スタック持ってリスポーンする。 ",
		ko = "아군 유닛이 <color=bad_red>수면</color> <img=stack_icons:slumber,icon_size/> 스택 5중첩 상태로 부활합니다.",
		pl = "Jednostki sojusznicze odradzają się mając 5 pkt efektu <color=bad_red>letarg</color> <img=stack_icons:slumber,icon_size/>.",
		ptBR = "As unidades aliadas renascem com 5 pontos acumulados de <color=bad_red>Sonolência</color> <img=stack_icons:slumber,icon_size/>",
		zhCN = "复活时， 友方单位获得5层<color=bad_red>沉眠</color> <img=stack_icons:slumber,icon_size/>。 "
	},
	stat_name_curse_elites_harder = {
		de = "<color=highlight>Elite</color> und <color=highlight>Bosse</color> erhalten 25 % zusätzliche <color=bad_red>Gesundheit</color> und <color=bad_red>Rüstung</color>.",
		en = "<color=highlight>Элиты</color> и <color=highlight>Боссы</color> получают дополнительные 25% <color=bad_red>здоровья</color> и <color=bad_red>брони</color>.",
		es = "Las unidades de <color=highlight>élite</color> y los <color=highlight>jefes</color> obtienen un 25 % de <color=bad_red>salud</color> y de <color=bad_red>armadura</color> adicional.",
		fr = "Les <color=highlight>Élites</color> et les <color=highlight>Boss</color> obtiennent 25 % de <color=bad_red>PV</color> et d’<color=bad_red>armure</color> supplémentaires.",
		ja = "<color=highlight>精鋭</color>と<color=highlight>ボス</color>が、 追加で25%の<color=bad_red>HP</color>と<color=bad_red>アーマー</color>を得る。 ",
		ko = "<color=highlight>엘리트</color> 및 <color=highlight>보스</color>들은 25% 추가 <color=bad_red>체력</color>과 <color=bad_red>방어력</color>을 획득합니다.",
		pl = "<color=highlight>Elity</color> i <color=highlight>bossowie</color> zyskują 25% więcej <color=bad_red>zdrowia</color> i <color=bad_red>pancerza</color>.",
		ptBR = "Os <color=highlight>Elites</color> e <color=highlight>Chefes</color> ganham 25% de <color=bad_red>saúde</color> e <color=bad_red>armadura</color> adicionais.",
		zhCN = "<color=highlight>精英</color>和<color=highlight>首领</color>额外获得25%的<color=bad_red>生命值</color>和<color=bad_red>护甲</color>。 "
	},
	stat_name_elites_heal_on_kill = {
		de = "<color=highlight>Elite</color> und <color=highlight>Bosse</color> heilen <color=bad_red>bei einem Kill</color> 2,5 % der maximalen Gesundheit.",
		en = "<color=highlight>Элиты</color> и <color=highlight>Боссы</color> восстанавливают 2,5% максимального здоровья <color=bad_red>при убийстве</color>.",
		es = "<color=bad_red>Al matar</color>, las unidades de <color=highlight>élite</color> y los <color=highlight>jefes</color> recuperan un 2,5 % de su salud máxima.",
		fr = "Les <color=highlight>Élites</color> et les <color=highlight>Boss</color> récupèrent 2,5 % de leur maximum de PV <color=bad_red>à chaque élimination</color>.",
		ja = "<color=highlight>精鋭</color>と<color=highlight>ボス</color>が、 <color=bad_red>キル時</color>に最大HPの2.5%を回復する。 ",
		ko = "<color=highlight>엘리트</color> 및 <color=highlight>보스</color>들은 적 <color=bad_red>처치 시</color> 최대 생명력 2.5%를 회복합니다.",
		pl = "<color=highlight>Elity</color> i <color=highlight>Bossowie</color> odzyskują 2,5% maks. zdrowia <color=bad_red>przy zabiciu</color>.",
		ptBR = "Os <color=highlight>Elites</color> e <color=highlight>Chefes</color> curam 2.5% da saúde máxima <color=bad_red>ao matarem</color>.",
		zhCN = "<color=bad_red>击杀时</color>， <color=highlight>精英</color>和<color=highlight>首领</color>恢复最大生命值的2.5%。 "
	},
	stat_name_arena_random_enemies = {
		de = "Es werden zufällige Gegner herbeigerufen, um das <waveletters>Vergnügen</waveletters> der Menge zu steigern.",
		en = "Будут призваны случайные враги, чтобы ещё сильнее <waveletters>развлечь</waveletters> толпу.",
		es = "Se invocan enemigos al azar para mejorar la <waveletters>diversión</waveletters> del público.",
		fr = "Des ennemis aléatoires seront invoqués afin de renforcer le <waveletters>divertissement</waveletters> de la foule.",
		ja = "観客を<waveletters>盛り上げる</waveletters>ため、 ランダムな敵が召喚される。 ",
		ko = "군중의 <waveletters>흥</waveletters>을 돋우기 위해 무작위 적들이 소환됩니다.",
		pl = "Pojawiają się losowi wrogowie zwiększający <waveletters>rozbawienie</waveletters> tłumu.",
		ptBR = "Inimigos aleatórios serão conjurados para elevar o <waveletters>entretenimento</waveletters> da plateia.",
		zhCN = "为提升观众的<waveletters>兴致</waveletters>， 场上会出现随机敌人。 "
	},
	stat_name_single_life = {
		de = "Starte den Lauf mit <color=bad_red>einem</color> Leben.",
		en = "Начните забег с <color=bad_red>одной</color> жизнью.",
		es = "Se empieza la partida con <color=bad_red>1</color> vida.",
		fr = "Vous commencez la partie avec <color=bad_red>une</color> vie.",
		ja = "ライフを<color=bad_red>1つ</color>持った状態でランが開始する。 ",
		ko = "<color=bad_red>하나</color>의 잔기만 가지고 게임을 시작합니다.",
		pl = "Rozpoczynasz podejście z <color=bad_red>jednym</color> życiem.",
		ptBR = "Começa a partida com <color=bad_red>uma</color> vida.",
		zhCN = "以<color=bad_red>1条</color>生命开始本局游戏。 "
	},
	stat_name_chance_to_respawn_invulnerable = {
		de = "Wenn Einheiten wiedererweckt werden, erhalten sie mit 20% Chance einen Stapel <color=highlight>Unverwundbarkeit</color> <img=stack_icons:invulnerability,icon_size/>",
		en = "При возрождении юниты с вероятностью 20% получают один эффект <color=highlight>Неуязвимости</color> <img=stack_icons:invulnerability,icon_size/>",
		es = "Al reaparecer, las unidades tienen un 20 % de probabilidad de obtener una acumulación de <color=highlight>invulnerabilidad</color> <img=stack_icons:invulnerability,icon_size/>.",
		fr = "Lorsqu’elles réapparaissent, les unités ont 20 % de probabilité d’obtenir un cumul d’<color=highlight>Invulnérabilité</color> <img=stack_icons:invulnerability,icon_size/>.",
		ja = "リスポーン時、 20%の確率で<color=highlight>無敵</color> <img=stack_icons:invulnerability,icon_size/>を1スタック獲得する。 ",
		ko = "부활한 유닛들은 20% 확률로 <color=highlight>무적</color> <img=stack_icons:invulnerability,icon_size/> 스택을 1개 획득합니다.",
		pl = "Podczas odradzania się jednostki mają 20% szans na otrzymanie jednego punktu efektu <color=highlight>niewrażliwość</color> <img=stack_icons:invulnerability,icon_size/>",
		ptBR = "Ao renascer, as unidades têm 20% de chance de ganhar um ponto de acúmulo de <color=highlight>Invulnerabilidade</color> <img=stack_icons:invulnerability,icon_size/>",
		zhCN = "复活时， 单位有20%几率叠加1层<color=highlight>无敌</color> <img=stack_icons:invulnerability,icon_size/> 状态。 "
	},
	stat_name_on_death_nearest_unit_gains_invulnerability = {
		de = "Wenn eine Einheit stirbt, erhält die ihr nächste mit 50 % Chance einen Stapel <color=highlight>Unverwundbarkeit</color> <img=stack_icons:invulnerability,icon_size/>",
		en = "При смерти ближайший союзный юнит с вероятностью 50% получает один эффект <color=highlight>Неуязвимости</color> <img=stack_icons:invulnerability,icon_size/>",
		es = "Al morir, la unidad aliada más cercana tiene un 50 % de probabilidad de obtener una acumulación de <color=highlight>invulnerabilidad</color> <img=stack_icons:invulnerability,icon_size/>.",
		fr = "Lorsqu’une de vos unités meurt, l’unité alliée la plus proche a 50 % de probabilité d’obtenir un cumul d’<color=highlight>Invulnérabilité</color> <img=stack_icons:invulnerability,icon_size/>.",
		ja = "死亡時、 最も近くの味方ユニットが50%の確率で<color=highlight>無敵</color> <img=stack_icons:invulnerability,icon_size/>を1スタック獲得する。 ",
		ko = "사망 시, 가장 가까이에 위치한 아군 유닛이 50% 확률로 <color=highlight>무적</color> <img=stack_icons:invulnerability,icon_size/> 스택 1개를 획득합니다.",
		pl = "Gdy jednostka ginie, najbliższa jednostka sojusznicza ma 50% szans na otrzymanie 1 pkt efektu <color=highlight>niewrażliwość</color> <img=stack_icons:invulnerability,icon_size/>",
		ptBR = "Na morte, a unidade aliada mais próxima terá 50% de chance de ganhar um ponto de acúmulo de <color=highlight>Invulnerabilidade</color> <img=stack_icons:invulnerability,icon_size/>",
		zhCN = "死亡时， 最近的友方单位有50%几率叠加1层<color=highlight>无敌</color> <img=stack_icons:invulnerability,icon_size/> 状态。 "
	},
	stat_name_rooted_spreads_on_death = {
		de = "Wenn ein Gegner stirbt, wird die Hälfte seiner Stapel <color=highlight>Verwurzelt</color> <img=stack_icons:rooted,icon_size/> auf die nächste gegnerische Einheit übertragen.",
		en = "При смерти врага половина эффектов <color=highlight>Обездвиживания</color> <img=stack_icons:rooted,icon_size/> переносится на ближайшего врага.",
		es = "Al morir un enemigo, la mitad de las acumulaciones de <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/> se transfieren al enemigo más cercano.",
		fr = "Lorsqu’une unité ennemie meurt, la moitié des cumuls d’<color=highlight>Immobilisation</color> <img=stack_icons:rooted,icon_size/> sont transférés à l’unité ennemie la plus proche.",
		ja = "敵の死亡時、 <color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>のスタックの半分を最も近くの敵ユニットに移す。 ",
		ko = "적 유닛이 사망 시, 가장 가까이에 있는 적에게 <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 스택 절반이 전이됩니다.",
		pl = "Gdy wróg ginie, połowa jego punktów efektu <color=highlight>zakorzenienie</color> <img=stack_icons:rooted,icon_size/> przechodzi na najbliższą inną wrogą jednostkę.",
		ptBR = "Na morte, a metade dos pontos acumulados de <color=highlight>Enraizado</color> <img=stack_icons:rooted,icon_size/> serão transferidos para a unidade inimiga mais próxima.",
		zhCN = "敌方死亡时， <color=highlight>定身</color> <img=stack_icons:rooted,icon_size/> 叠加层数的一半将转移到最近的敌方单位身上。 "
	},
	stat_name_burn_spreads_on_death = {
		de = "Wenn ein Gegner stirbt, wird die Hälfte seiner Stapel <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> auf die nächste gegnerische Einheit übertragen.",
		en = "При смерти врага половина эффектов <color=highlight>Горения</color> <img=stack_icons:burn,icon_size/> переносится на ближайшего врага.",
		es = "Al morir un enemigo, la mitad de las acumulaciones de <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/> se transfieren al enemigo más cercano.",
		fr = "Lorsqu’une unité ennemie meurt, la moitié des cumuls de <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/> sont transférés à l’unité ennemie la plus proche.",
		ja = "敵の死亡時、 <color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>のスタックの半分を最も近くの敵ユニットに移す。 ",
		ko = "적 유닛이 사망 시, 가장 가까이에 있는 적에게 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 스택 절반이 전이됩니다.",
		pl = "Gdy wróg ginie, połowa jego punktów efektu <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/> przechodzi na najbliższą inną wrogą jednostkę.",
		ptBR = "Na morte, a metade dos pontos acumulados de <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/> serão transferidos para a unidade inimiga mais próxima.",
		zhCN = "敌方死亡时， <color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 叠加层数的一半将转移到最近的敌方单位身上。 "
	},
	stat_name_fire_tornado_on_crit = {
		de = "Bei einem kritischen Treffer <img=damage_icon:icon_crit,icon_size/> wird ein <color=highlight>Feuertornado</color> erzeugt.",
		en = "При критическом ударе <img=damage_icon:icon_crit,icon_size/> создаётся <color=highlight>огненный смерч</color>.",
		es = "Al infligir un golpe crítico <img=damage_icon:icon_crit,icon_size/>, se genera un <color=highlight>tornado de fuego</color>.",
		fr = "Lorsqu’un coup critique <img=damage_icon:icon_crit,icon_size/> est porté, fait apparaître une <color=highlight>Tornade enflammée</color>.",
		ja = "クリティカル<img=damage_icon:icon_crit,icon_size/>時、 <color=highlight>炎の旋風</color>が発生する。 ",
		ko = "치명타 <img=damage_icon:icon_crit,icon_size/>가 들어가면, <color=highlight>화염 폭풍</color>이 생성됩니다.",
		pl = "Po trafieniu krytycznym <img=damage_icon:icon_crit,icon_size/>, wytwarza <color=highlight>ogniste tornado</color>.",
		ptBR = "Em um acerto crítico <img=damage_icon:icon_crit,icon_size/>, gera um <color=highlight>tornado ígneo</color>.",
		zhCN = "暴击 <img=damage_icon:icon_crit,icon_size/> 时， 掀起1股<color=highlight>火龙卷</color>。 "
	},
	stat_name_dodge_returns_attack = {
		de = "Wenn eine Einheit einem Angriff <color=highlight>Ausweicht</color> <img=damage_icon:icon_dodge,icon_size/>, wird der Angriff reflektiert.",
		en = "Когда юнит <color=highlight>уклоняется</color> <img=damage_icon:icon_dodge,icon_size/> от атаки, она отражается обратно в нападающего.",
		es = "Cuando una unidad <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> un ataque, este se devuelve al atacante.",
		fr = "Lorsqu’une unité <color=highlight>esquive</color> <img=damage_icon:icon_dodge,icon_size/> une attaque, celle-ci est renvoyée à l’attaquant.",
		ja = "攻撃の<color=highlight>回避</color> <img=damage_icon:icon_dodge,icon_size/>時、 攻撃が攻撃側にはじき返される。 ",
		ko = "유닛이 공격을 <color=highlight>회피</color> <img=damage_icon:icon_dodge,icon_size/>하면, 해당 공격이 공격자에게 반사됩니다.",
		pl = "Gdy jednostka wykona <color=highlight>unik</color> <img=damage_icon:icon_dodge,icon_size/> atak odbijany jest we wroga.",
		ptBR = "Quando uma unidade se <color=highlight>esquivar</color> <img=damage_icon:icon_dodge,icon_size/> de um ataque, o ataque é devolvido ao seu atacante.",
		zhCN = "单位<color=highlight>闪避</color> <img=damage_icon:icon_dodge,icon_size/> 攻击时， 将伤害反弹给敌方。 "
	},
	stat_name_killing_blow_is_dodged = {
		de = "Wenn eine Einheit durch einen Angriff sterben würde, <color=highlight>weicht</color> sie <color=highlight>aus</color> <img=damage_icon:icon_dodge,icon_size/>, heilt sich um 25 % ihres max. Lebens und erhält 5 Stapel <color=highlight>Schwäche</color> <img=stack_icons:feeble,icon_size/>. Limit: Einmal pro Leben einer Einheit.",
		en = "Если атака должна убить юнита, вместо этого она считается <color=highlight>уклонённой</color> <img=damage_icon:icon_dodge,icon_size/>, а сам юнит восстанавливает 25% максимального здоровья и получает 5 эффектов <color=highlight>Слабости</color> <img=stack_icons:feeble,icon_size/>. Срабатывает не чаще одного раза за жизнь юнита.",
		es = "Si una unidad va a morir por un ataque, este se <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> y la unidad recupera un 25 % de su salud máxima y obtiene 5 acumulaciones de <color=highlight>debilidad</color> <img=stack_icons:feeble,icon_size/>. Límite: 1 vez por vida de la unidad.",
		fr = "Lorsqu’une unité devrait être tuée par une attaque, l’attaque est <color=highlight>esquivée</color> <img=damage_icon:icon_dodge,icon_size/> et l’unité récupère 25 % de son maximum de PV ainsi que 5 cumuls de <color=highlight>Faiblesse</color> <img=stack_icons:feeble,icon_size/>. Limité à une utilisation par vie d’unité.",
		ja = "攻撃によって死亡する場合、 その攻撃を<color=highlight>回避</color> <img=damage_icon:icon_dodge,icon_size/>し、 最大HPの25%分回復して<color=highlight>非力</color> <img=stack_icons:feeble,icon_size/>を5スタック獲得する。 ユニットのライフ1つにつき1回まで。 ",
		ko = "유닛이 공격을 받아 사망하게 될 경우, 해당 공격은 <color=highlight>회피</color> <img=damage_icon:icon_dodge,icon_size/>처리되며, 대상 유닛은 최대 체력의 25%를 회복하고 <color=highlight>취약</color> <img=stack_icons:feeble,icon_size/> 스택 5개를 획득합니다. 유닛 목숨 1개당 1회로 제한됩니다.",
		pl = "W sytuacji, gdzie atak zabiłby jednostkę, zamiast tego wykonuje ona <color=highlight>unik</color> <img=damage_icon:icon_dodge,icon_size/>, leczy 25% swojego maks. zdrowia i zyskuje 5 pkt efektu <color=highlight>bezsilność</color> <img=stack_icons:feeble,icon_size/>. Limit: raz w ciągu życia jednostki.",
		ptBR = "Quando uma unidade fosse ser morta por um ataque, o ataque agora realizará uma <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> e a unidade irá curar em 25% de sua saúde máxima, além de ganhar 5 acúmulos de <color=highlight>Fracote</color> <img=stack_icons:feeble,icon_size/>. Limite de uma vez por cada vida da unidade.",
		zhCN = "当单位遭到致命一击时， 该攻击将被<color=highlight>闪避</color> <img=damage_icon:icon_dodge,icon_size/>， 且该单位恢复其最大生命值的25%， 并叠加5层<color=highlight>虚弱</color> <img=stack_icons:feeble,icon_size/>状态 单位每条生命中最多触发1次。 "
	},
	stat_name_dodging_killing_blow_weakens_attacker = {
		de = "Wenn eine Einheit einem tödlichen Schlag <color=highlight>ausweicht</color> <img=damage_icon:icon_dodge,icon_size/>, erleidet der Angreifer 3 Stapel <color=highlight>Furcht</color> <img=stack_icons:fear,icon_size/> und <color=highlight>Schwäche</color> <img=stack_icons:feeble,icon_size/>.",
		en = "Смертельный удар, которого удалось избежать, ослабляет атакующего",
		es = "Si una unidad <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> un golpe mortal, el atacante sufre 3 acumulaciones de <color=highlight>Miedo</color> <img=stack_icons:fear,icon_size/> y <color=highlight>debilidad</color> <img=stack_icons:feeble,icon_size/>.",
		fr = "Si une unité <color=highlight>esquive</color> <img=damage_icon:icon_dodge,icon_size/> un coup fatal, l’attaquant subit 3 cumuls de <color=highlight>Frayeur</color> <img=stack_icons:fear,icon_size/> et de <color=highlight>Faiblesse</color> <img=stack_icons:feeble,icon_size/>.",
		ja = "ユニットが致命打を<color=highlight>回避</color> <img=damage_icon:icon_dodge,icon_size/>した場合、 攻撃者は<color=highlight>恐怖</color> <img=stack_icons:fear,icon_size/>と<color=highlight>非力</color> <img=stack_icons:feeble,icon_size/>を3スタック受ける。 ",
		ko = "유닛이 치명타를 <color=highlight>회피</color> <img=damage_icon:icon_dodge,icon_size/>하면, 공격자는 <color=highlight>공포</color> <img=stack_icons:fear,icon_size/> 및 <color=highlight>취약</color> <img=stack_icons:feeble,icon_size/> 중첩 3개를 받습니다.",
		pl = "Jeśli jednostka <color=highlight>unika</color> <img=damage_icon:icon_dodge,icon_size/> śmiertelnego ciosu, atakujący otrzymuje 3 pkt <color=highlight>Strachu</color> <img=stack_icons:fear,icon_size/> oraz <color=highlight>bezsilności</color> <img=stack_icons:feeble,icon_size/>.",
		ptBR = "Se uma unidade <color=highlight>esquiva</color> <img=damage_icon:icon_dodge,icon_size/> um golpe fatal, o atacante sofre 3 acúmulos de <color=highlight>Amedrontado</color> <img=stack_icons:fear,icon_size/> e <color=highlight>Fracote</color> <img=stack_icons:feeble,icon_size/>.",
		zhCN = "如果单位<color=highlight>闪避</color> <img=damage_icon:icon_dodge,icon_size/>了致命一击， 攻击者将承受3层<color=highlight>恐惧</color> <img=stack_icons:fear,icon_size/>和<color=highlight>虚弱</color> <img=stack_icons:feeble,icon_size/>。 "
	},
	stat_name_bonus_evasion_if_low_health = {
		de = "Der Ausweichwert <img=damage_icon:icon_dodge,icon_size/> der Einheit steigt mit fehlendem Leben (bis zu +50 %)",
		en = "Дополнительное уклонение при низком здоровье",
		es = "La Evasión <img=damage_icon:icon_dodge,icon_size/> de la unidad aumenta cuando le falta salud (hasta +50 %).",
		fr = "L’Évasion <img=damage_icon:icon_dodge,icon_size/> de l’unité augmente proportionnellement à ses PV manquants (jusqu’à +50 %).",
		ja = "ユニットの回避性能<img=damage_icon:icon_dodge,icon_size/>が、 失ったHPに応じて増加する（最大+50%）",
		ko = "잃어버린 체력에 따라 유닛의 회피 성능 <img=damage_icon:icon_dodge,icon_size/>이 증가합니다. (최대 +50%)",
		pl = "Ewazja <img=damage_icon:icon_dodge,icon_size/> jednostki rośnie wraz z utratą zdrowia (do +50%)",
		ptBR = "A Evasão <img=damage_icon:icon_dodge,icon_size/> da unidade aumenta com a saúde em falta (até +50%)",
		zhCN = "单位闪避值 <img=damage_icon:icon_dodge,icon_size/> 随生命值降低而提高（最高+50%）"
	},
	stat_name_siege_deal_brittle = {
		de = "Bei Treffern fügen Einheiten mit <color=highlight>Belagerung</color> <img=unit_icons:tag_siege,icon_size/> einen Stapel <color=highlight>Brüchig</color> <img=stack_icons:brittle,icon_size/> zu",
		en = "При попадании юниты класса <color=highlight>Осадный</color> <img=unit_icons:tag_siege,icon_size/> накладывают один эффект <color=highlight>Хрупкости</color> <img=stack_icons:brittle,icon_size/>",
		es = "Al golpear, las unidades <color=highlight>asaltantes</color> <img=unit_icons:tag_siege,icon_size/> infligen una acumulación de <color=highlight>fragilidad</color> <img=stack_icons:brittle,icon_size/>.",
		fr = "Lorsqu’elles touchent un ennemi, les unités de <color=highlight>Siège</color> <img=unit_icons:tag_siege,icon_size/> infligent un cumul de <color=highlight>Fragilité</color> <img=stack_icons:brittle,icon_size/>.",
		ja = "命中時、 <color=highlight>包囲</color> <img=unit_icons:tag_siege,icon_size/>ユニットが<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/>を1スタック与える。 ",
		ko = "공격 시, <color=highlight>시즈</color> <img=unit_icons:tag_siege,icon_size/> 유닛들은 <color=highlight>불안정</color> <img=stack_icons:brittle,icon_size/> 스택 1개를 적용합니다.",
		pl = "Przy trafieniu jednostki typu <color=highlight>oblężenie</color> <img=unit_icons:tag_siege,icon_size/> zadają jeden pkt efektu <color=highlight>osłabienie</color> <img=stack_icons:brittle,icon_size/>",
		ptBR = "Ao acertar, as unidades de <color=highlight>Cerco</color> <img=unit_icons:tag_siege,icon_size/> causarão um ponto de acúmulo de <color=highlight>Frágil</color> <img=stack_icons:brittle,icon_size/>",
		zhCN = "命中时， <color=highlight>围攻</color> <img=unit_icons:tag_siege,icon_size/> 单位施加1层<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/> 状态。 "
	},
	stat_name_thorns_enabled = {
		de = "Verbündete Einheiten erhalten <color=highlight>Dornen</color> <img=stack_icons:thorns,icon_size/>",
		en = "Союзные юниты получают <color=highlight>Шипы</color> <img=stack_icons:thorns,icon_size/>",
		es = "Las unidades aliadas obtienen <color=highlight>espina</color> <img=stack_icons:thorns,icon_size/>.",
		fr = "Les unités alliées obtiennent <color=highlight>Épines</color> <img=stack_icons:thorns,icon_size/>.",
		ja = "味方ユニットが<color=highlight>トゲ</color> <img=stack_icons:thorns,icon_size/>を獲得する。 ",
		ko = "아군 유닛들이 <color=highlight>가시</color> <img=stack_icons:thorns,icon_size/> 를 획득합니다.",
		pl = "Przyjazne jednostki otrzymują <color=highlight>kolce</color> <img=stack_icons:thorns,icon_size/>",
		ptBR = "As unidades aliadas ganham <color=highlight>Espinhos</color> <img=stack_icons:thorns,icon_size/>",
		zhCN = "友方单位获得<color=highlight>荆棘</color> <img=stack_icons:thorns,icon_size/> 状态。 "
	},
	stat_name_thorns = {
		de = "Dornen",
		en = "Шипы",
		es = "Espina",
		fr = "Épines",
		ja = "トゲ",
		ko = "가시",
		pl = "Kolce",
		ptBR = "Espinhos",
		zhCN = "荆棘"
	},
	stat_description_thorns = {
		de = "Wenn Einheiten getroffen werden, reflektieren sie 20 % des Schadens auf den Angreifenden.",
		en = "При получении удара юниты возвращают атакующему 20% урона.",
		es = "Al golpear, las unidades devuelven un 20 % del daño al atacante.",
		fr = "Lorsqu’elles sont touchées, les unités renvoient 20 % des dégâts subis à l’attaquant.",
		ja = "攻撃された時、 攻撃側にダメージの20%をお返しする。 ",
		ko = "공격을 받으면, 유닛들이 공격자에게 대미지의 20%를 되돌려줍니다.",
		pl = "Gdy zostanie trafiona, jednostka odbija 20% obrażeń w atakującego.",
		ptBR = "Ao serem atingidas, as unidades devolvem 20% do dano ao seu atacante.",
		zhCN = "被击中时， 单位将所受伤害的20%反弹给敌方。 "
	},
	stat_name_on_death_nearest_unit_heals = {
		de = "Wenn eine Einheit stirbt, erhält die nächste verbündete Einheit 20 % des max. Leben von dieser.",
		en = "При смерти ближайший союзный юнит получает 20% от максимального здоровья погибшего юнита.",
		es = "Cuando una unidad muere, el aliado más cercano recibe un 20 % de su salud máxima.",
		fr = "Lorsqu’une de vos unités est vaincue, l’unité alliée la plus proche obtient 20 % du maximum de PV de l’unité vaincue.",
		ja = "死亡時、 最も近くの味方ユニットが死亡するユニットの最大HPの20%を獲得する。 ",
		ko = "사망시에는, 가장 가까이에 있는 아군 유닛이 사망한 유닛 최대 체력의 20%만큼을 회복합니다.",
		pl = "Gdy jednostka ginie, najbliższa jednostka sojusznicza otrzymuje 20% maksymalnego zdrowia ginącej jednostki.",
		ptBR = "Ao morrer, a unidade aliada mais próxima recebe 20% da saúde máxima da unidade moribunda.",
		zhCN = "死亡时， 最近的友方单位恢复生命值， 恢复量等于死亡单位最大生命值的20%。 "
	},
	stat_name_shielded_and_cloaked_on_low_health = {
		de = "Das erste Mal, wenn eine Einheit unter 10 % des max. Lebens fällt, erhält sie 3 Stapel <color=highlight>Gepanzert</color> <img=stack_icons:shielded,icon_size/> und <color=highlight>Getarnt</color> <img=stack_icons:cloaked,icon_size/>",
		en = "Когда здоровье юнита впервые падает ниже 10% от максимума, он получает 3 эффекта <color=highlight>Защиты</color> <img=stack_icons:shielded,icon_size/> и <color=highlight>Маскировки</color> <img=stack_icons:cloaked,icon_size/>",
		es = "La primera vez que la salud de una unidad baja del 10 %, obtiene 3 acumulaciones de <color=highlight>escudo</color> <img=stack_icons:shielded,icon_size/> y de <color=highlight>velo</color> <img=stack_icons:cloaked,icon_size/>.",
		fr = "La première fois que les PV d’une unité tombent en dessous de 10 % du nombre de PV total, l’unité obtient 3 cumuls de <color=highlight>Protection</color> <img=stack_icons:shielded,icon_size/> et <color=highlight>Camouflage</color> <img=stack_icons:cloaked,icon_size/>.",
		ja = "最大HPが10%を下回った最初の時点で、 <color=highlight>防護</color> <img=stack_icons:shielded,icon_size/>と<color=highlight>隠密</color> <img=stack_icons:cloaked,icon_size/>を3スタック獲得する。 ",
		ko = "유닛의 체력이 처음으로 10% 미만이 될 경우, <color=highlight>보호막</color> <img=stack_icons:shielded,icon_size/>과 <color=highlight>은신</color> <img=stack_icons:cloaked,icon_size/> 스택 3개를 획득합니다.",
		pl = "Gdy jednostka pierwszy raz schodzi poniżej 10% maks. zdrowia, otrzymuje 3 pkt efektu <color=highlight>tarcza</color> <img=stack_icons:shielded,icon_size/> i <color=highlight>osłona</color> <img=stack_icons:cloaked,icon_size/>",
		ptBR = "Na primeira vez que uma unidade ficar abaixo de 10% da saúde máxima, ela receberá 3 pontos acumulados de <color=highlight>Blindado</color> <img=stack_icons:shielded,icon_size/> e <color=highlight>Encoberto</color> <img=stack_icons:cloaked,icon_size/>",
		zhCN = "生命值首次降至最大生命值的10%以下时， 该单位叠加3层<color=highlight>防护</color> <img=stack_icons:shielded,icon_size/> 和<color=highlight>隐蔽</color> <img=stack_icons:cloaked,icon_size/> 状态。 "
	},
	stat_name_crit_thorns_brittle = {
		de = "Wenn Schaden durch <color=highlight>Dornen</color> <img=stack_icons:thorns,icon_size/> einen <color=crit>Krit. Treffer</color> <img=damage_icon:icon_crit,icon_size/>, erzielen, erhält die gegnerische Einheit einen Stapel <color=highlight>Brüchig</color> <img=stack_icons:brittle,icon_size/>",
		en = "Если урон от <color=highlight>Шипов</color> <img=stack_icons:thorns,icon_size/> наносит <color=crit>крит</color> <img=damage_icon:icon_crit,icon_size/>, атакующий получает один эффект <color=highlight>Хрупкости</color> <img=stack_icons:brittle,icon_size/>",
		es = "Si el daño de <color=highlight>espina</color> <img=stack_icons:thorns,icon_size/> resulta en un <color=crit>crítico</color> <img=damage_icon:icon_crit,icon_size/>, el atacante obtiene una acumulación de <color=highlight>fragilidad</color> <img=stack_icons:brittle,icon_size/>.",
		fr = "Si les dégâts des <color=highlight>Épines</color> <img=stack_icons:thorns,icon_size/> entraînent un <color=crit>coup critique</color> <img=damage_icon:icon_crit,icon_size/>, l’unité portant l’attaque obtient un cumul de <color=highlight>Fragilité</color> <img=stack_icons:brittle,icon_size/>.",
		ja = "<color=highlight>トゲ</color> <img=stack_icons:thorns,icon_size/>ダメージが<color=crit>クリティカル</color> <img=damage_icon:icon_crit,icon_size/>になった場合、 攻撃側が<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/>を1スタック獲得する。 ",
		ko = "만약 <color=highlight>가시</color> <img=stack_icons:thorns,icon_size/>의 대미지가 <color=crit>치명</color> <img=damage_icon:icon_crit,icon_size/>공격이 될 경우에는, 공격자가 <color=highlight>불안정</color> <img=stack_icons:brittle,icon_size/>스택을 획득합니다.",
		pl = "Jeśli obrażenia od <color=highlight>kolców</color> <img=stack_icons:thorns,icon_size/> doprowadzą do <color=crit>ciosu kryt.</color> <img=damage_icon:icon_crit,icon_size/>, atakujący otrzyma punkt efektu <color=highlight>osłabienie</color> <img=stack_icons:brittle,icon_size/>",
		ptBR = "Se o dano dos <color=highlight>Espinhos</color> <img=stack_icons:thorns,icon_size/> resultarem em um <color=crit>crítico</color> <img=damage_icon:icon_crit,icon_size/>, o atacante ganha um ponto de acúmulo de <color=highlight>Frágil</color> <img=stack_icons:brittle,icon_size/>",
		zhCN = "<color=highlight>荆棘</color> <img=stack_icons:thorns,icon_size/> 伤害打出<color=crit>暴击</color> <img=damage_icon:icon_crit,icon_size/>时， 攻击者叠加1层<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/> 状态。 "
	},
	stat_name_bonus_damage_if_full_squad_is_alive = {
		de = "Verursache 50 % mehr Schaden, wenn dein gesamter Trupp am Leben ist.",
		en = "Наносит на 50% больше урона, если весь ваш отряд жив.",
		es = "Infliges un 50 % más de daño si todo tu pelotón está vivo.",
		fr = "Vos unités infligent 50 % de dégâts supplémentaires si la totalité de votre escouade est en vie.",
		ja = "部隊全員が生存している場合、 ダメージが50%増加する。 ",
		ko = "분대 구성원이 모두 생존한 경우 50%의 추가 대미지를 줍니다.",
		pl = "Zadajesz 50% więcej obrażeń, jeśli cały twój oddział żyje.",
		ptBR = "Causa 50% de dano adicional se toda a sua equipe estiver viva.",
		zhCN = "如果战队全员存活， 则伤害提高50%。 "
	},
	stat_name_bonus_armor_if_full_squad_is_alive = {
		de = "Erhalte 50 % mehr Rüstung, wenn dein gesamter Trupp am Leben ist.",
		en = "Даёт на 50% больше брони, если весь ваш отряд жив.",
		es = "Obtienes un 50 % más de armadura si todo tu pelotón está vivo.",
		fr = "Vos unités obtiennent 50 % d’armure supplémentaire si la totalité de votre escouade est en vie.",
		ja = "部隊全員が生存している場合、 アーマーが50%増加する。 ",
		ko = "분대 구성원이 모두 생존한 경우 50%의 추가 방어력을 획득합니다.",
		pl = "Otrzymujesz 50% więcej pancerza, jeśli cały twój oddział żyje.",
		ptBR = "Ganha 50% de armadura adicional se toda a sua equipe estiver viva.",
		zhCN = "如果战队全员存活， 则护甲提高50%。 "
	},
	stat_name_bonus_damage_if_low_health = {
		de = "Einheitenschaden wird mit fehlendem Leben erhöht (bis zu 50 %)",
		en = "Урон юнита растёт по мере потери здоровья (до +50%)",
		es = "El daño de la unidad aumenta cuando tiene poca salud (hasta un 50 % más).",
		fr = "Les dégâts des unités augmentent proportionnellement à leurs PV manquants (à hauteur de +50 %).",
		ja = "ユニットのダメージが、 失ったHPに応じて増加する（最大+50%）",
		ko = "잃어버린 체력에 따라 유닛의 대미지가 증가합니다. (최대 50%)",
		pl = "Jednostka zadaje więcej obrażeń, gdy ma mniej zdrowia (do +50%)",
		ptBR = "O dano da unidade aumenta com a saúde em falta (até +50%)",
		zhCN = "单位伤害随生命值降低而提高（最高+50%）"
	},
	stat_name_bonus_armor_if_low_health = {
		de = "Einheitenrüstung wird mit fehlendem Leben erhöht (bis zu 50 %)",
		en = "Броня юнита растёт по мере потери здоровья (до +50%)",
		es = "La armadura de la unidad aumenta cuando tiene poca salud (hasta un +50 % más).",
		fr = "L’armure des unités augmente proportionnellement à leurs PV manquants (à hauteur de +50 %).",
		ja = "ユニットのアーマーが、 失ったHPに応じて増加する（最大+50%）",
		ko = "잃어버린 체력에 따라 유닛의 방어력이 증가합니다. (최대 50%)",
		pl = "Jednostka ma więcej pancerza, gdy ma mniej zdrowia (do +50%)",
		ptBR = "A armadura da unidade aumenta com a saúde em falta (até +50%)",
		zhCN = "单位护甲随生命值降低而提高（最高+50%）"
	},
	stat_name_tick_to_10_health = {
		de = "Einheiten regenerieren langsam, wenn sie unter 20 % Leben fallen.",
		en = "Юниты медленно восстанавливают здоровье, когда у них остаётся меньше 20% здоровья.",
		es = "Las unidades recuperan salud poco a poco cuando les queda menos del 20 %.",
		fr = "Les PV des unités se régénèrent lentement lorsqu’ils sont inférieurs à 20 % du total de PV.",
		ja = "残りHPが20%を下回ると、 徐々に自動回復する。 ",
		ko = "남은 체력이 20% 미만이 되면 천천히 체력을 회복합니다.",
		pl = "Jednostki powoli odzyskują zdrowie, gdy zostanie im go mniej niż 20%.",
		ptBR = "As unidades regeneram a saúde lentamente quando estiverem com menos de 20% de saúde.",
		zhCN = "生命值低于20%时， 单位缓慢恢复生命值。 "
	},
	stat_name_tick_down_to_20_health = {
		de = "<color=highlight>Verbündete</color> Einheiten verlieren rasch Gesundheit, wenn sie mehr als 20 % Leben haben. Einheiten teilen ihren <color=highlight>gemeinsamen Lebensvorrat</color>. Die Gesundheit wird allerdings <color=highlight>nach</color> dem Schaden synchronisiert, daher führen tödliche Treffer weiterhin zum Tod einer getroffenen Einheit.",
		en = "<color=highlight>Союзные</color> юниты быстро теряют здоровье, когда у них больше 20% здоровья. Теперь юниты делят <color=highlight>общий запас здоровья</color>. Здоровье синхронизируется <color=highlight>после</color> получения урона, поэтому смертельные удары всё ещё убивают поражённого юнита.",
		es = "Las unidades <color=highlight>aliadas</color> pierden salud rápidamente cuando les queda más del 20 %. Ahora, las unidades comparten un <color=highlight>suministro de salud común</color>. La salud se sincroniza <color=highlight>después</color> de que se aplique el daño, así que los golpes letales derrotan a la unidad atacada.",
		fr = "Les unités <color=highlight>alliées</color> perdent rapidement de la vie tant qu’elles ont plus de 20 % de leurs PV. Les unités partagent un <color=highlight>pool de santé commun</color>. La santé est cependant synchronisée <color=highlight>après</color> l’application des dégâts, ce qui signifie que les coups fatals tuent toujours l’unité touchée.",
		ja = "<color=highlight>味方</color>ユニットはHPが20%以上残っていると、 急速にHPが減少する。 ユニットのHPが全体で<color=highlight>共通</color>になる。 HPはダメージが与えられた<color=highlight>後</color>に同期されるため、 致命傷となる攻撃を受けたユニットはこの場合でも倒れる。 ",
		ko = "<color=highlight>아군</color> 유닛의 남은 체력이 20%를 초과하면 체력이 빠르게 소진됩니다. 이제 유닛들은 <color=highlight>공통의 체력 풀</color>을 사용합니다. 체력은 <color=highlight>대미지가 적용된 후</color>에 동기화되므로, 최후의 일격은 여전히 타겟을 처치할 수 있습니다.",
		pl = "Jednostki <color=highlight>sojusznicze</color> szybko tracą zdrowie, gdy mają go więcej niż 20%. Jednostki dzielą<color=highlight> wspólną pulę zdrowia</color>. Zdrowie jest synchronizowane <color=highlight>po</color> zadaniu obrażeń, więc ciosy śmiertelne nadal pokonują trafioną jednostkę.",
		ptBR = "As unidades <color=highlight>Aliadas</color> perdem rapidamente a saúde quando tiverem 20% ou mais de saúde. Agora, as unidades compartilham de um <color=highlight>tanque de saúde em comum</color>. A saúde é sincronizada <color=highlight>após</color> o dano ser aplicado, portanto, ataques fatais ainda derrotarão a unidade atingida.",
		zhCN = "<color=highlight>友方</color>单位生命值高于20%时， 生命值迅速削减。 全体单位共享<color=highlight>共同生命池</color>。 生命值会在<color=highlight>受到伤害后</color>同步， 因此单位遇到致命一击后， 仍然会被击倒。 "
	},
	stat_name_reset_attack_cooldown_on_kill = {
		de = "Nach einem Kill setzen Tyrannen <img=unit_icons:tag_slayer,icon_size/>-Einheiten ihre Angriffsabklingzeit auf 0.",
		en = "При убийстве юниты класса Палач <img=unit_icons:tag_slayer,icon_size/> сбрасывают перезарядку атаки до 0.",
		es = "Al matar, las unidades asesinas <img=unit_icons:tag_slayer,icon_size/> reducen su recarga de ataque a 0.",
		fr = "Les unités de type Exécuteur <img=unit_icons:tag_slayer,icon_size/> réinitialisent leur temps de recharge d’attaque à 0 après avoir éliminé un ennemi.",
		ja = "キル時、 惨殺者<img=unit_icons:tag_slayer,icon_size/>ユニットの攻撃クールダウンが0に減少する。 ",
		ko = "슬레이어<img=unit_icons:tag_slayer, icon_size/> 유닛은 적 처치 시 공격 쿨 다운이 0으로 초기화됩니다.",
		pl = "Czas odnowienia ataku jednostek z tagiem zabójca <img=unit_icons:tag_slayer,icon_size/> zeruje się po zabiciu wroga.",
		ptBR = "Ao abater, as unidades do tipo Carrasco <img=unit_icons:tag_slayer,icon_size/> reduzem o tempo de recarga de seus ataques para 0.",
		zhCN = "击杀时， 屠杀者 <img=unit_icons:tag_slayer,icon_size/> 单位将攻击冷却时间重置为0。 "
	},
	stat_name_all_units_can_do_performance = {
		de = "Alle verbündeten Einheiten können <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/> erhalten.",
		en = "Все союзные юниты могут накапливать Выступление <img=stack_icons:performance,icon_size/>",
		es = "Todas las unidades aliadas pueden obtener rendimiento <img=stack_icons:performance,icon_size/>.",
		fr = "Toutes les unités alliées peuvent gagner <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/>.",
		ja = "味方ユニット全員が演奏<img=stack_icons:performance,icon_size/>を獲得できる。 ",
		ko = "모든 아군 유닛은 퍼포먼스 <img=stack_icons:performance,icon_size/>를 획득 가능합니다.",
		pl = "Wszystkie sojusznicze jednostki mogą otrzymywać punkty efektu <color=TROUPE1>występ</color> <img=stack_icons:performance,icon_size/>.",
		ptBR = "Todas as unidades aliadas são capazes de receber Performance <img=stack_icons:performance,icon_size/>.",
		zhCN = "所有友方单位均可获得<color=TROUPE1>演出</color> <img=stack_icons:performance,icon_size/> 状态。 "
	},
	stat_name_gain_frenzy_on_crescendo = {
		de = "Wenn ein <color=highlight>Crescendo</color> ausgelöst wird, erhalten alle verbündeten Einheiten einen Stapel <color=highlight>Raserei</color> <img=stack_icons:frenzy,icon_size/>.",
		en = "Когда срабатывает <color=highlight>Крещендо</color>, все союзные юниты получают один эффект <color=highlight>Ярости</color> <img=stack_icons:frenzy,icon_size/>.",
		es = "Cuando se activa un <color=highlight>crescendo</color>, todas las unidades aliadas obtienen una acumulación de <color=highlight>frenesí</color> <img=stack_icons:frenzy,icon_size/>.",
		fr = "Lorsqu’un <color=highlight>Crescendo</color> est déclenché, toutes les unités alliées obtiennent un cumul de <color=highlight>Frénésie</color> <img=stack_icons:frenzy,icon_size/>.",
		ja = "<color=highlight>クレッシェンド</color>が発動すると、 味方ユニットは全員<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/>を1スタック獲得する。 ",
		ko = "<color=highlight>크레센도</color> 발동 시, 모든 아군 유닛들은 <color=highlight>광란</color> <img=stack_icons:frenzy,icon_size/> 1 스택을 획득합니다.",
		pl = "Gdy aktywowane zostaje <color=highlight>crescendo</color>, wszystkie sojusznicze jednostki otrzymują 1 punkt efektu <color=highlight>szał</color> <img=stack_icons:frenzy,icon_size/>.",
		ptBR = "Quando um <color=highlight>Crescendo</color> for ativado, todas as unidades aliadas recebem um ponto de acúmulo de <color=highlight>Frenesi</color> <img=stack_icons:frenzy,icon_size/>.",
		zhCN = "<color=highlight>渐强</color>触发时， 所有友方单位叠加一层<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/> 状态。 "
	},
	stat_name_reject_item_full_refund = {
		de = "Erhalte <color=highlight>125 %</color> (statt 50 %) des Korpuskelwerts <img=HUD:xp_icon,icon_size/> von gefundenen Gegenständen, die du <color=bad_red>ablehnst</color>.",
		en = "Получайте <color=highlight>125%</color> (вместо 50%) стоимости в корпускулах <img=HUD:xp_icon,icon_size/> за выпавшие предметы, от которых вы <color=bad_red>отказываетесь</color>.",
		es = "Se recibe un <color=highlight>125 %</color> (en vez del 50 %) del valor de los corpúsculos <img=HUD:xp_icon,icon_size/> que <color=bad_red>rechazas</color>.",
		fr = "Vous recevez <color=highlight>125 %</color> (au lieu de 50 %) de la valeur en corpuscules <img=HUD:xp_icon,icon_size/> des objets que vous <color=bad_red>rejetez</color>.",
		ja = "アイテムドロップを<color=bad_red>拒否</color>した場合に得られる血球<img=HUD:xp_icon,icon_size/>が、 通常の50%から<color=highlight>125%</color>になる。 ",
		ko = "아이템 버리기를 <color=bad_red>거절</color>하면 해당 아이템의 혈괴 <img=HUD:xp_icon,icon_size/>의 50%가 아닌, <color=highlight>125%</color>를 획득합니다.",
		pl = "Otrzymujesz <color=highlight>125%</color> (zamiast 50%) kropli krwi za <img=HUD:xp_icon,icon_size/>  <color=bad_red>odrzucone przedmioty</color>.",
		ptBR = "Receba <color=highlight>125%</color> (em vez de 50%) do valor em corpúsculos <img=HUD:xp_icon,icon_size/> dos itens encontrados que você <color=bad_red>rejeitar</color>.",
		zhCN = "<color=bad_red>拒绝</color>物品时， 获得的血细胞 <img=HUD:xp_icon,icon_size/> 从其价值的50%提升到<color=highlight>125%</color>。 "
	},
	stat_name_chance_to_cleave_on_kill = {
		de = "Nahkampf <img=unit_icons:tag_melee,icon_size/>-Einheiten führen bei jedem dritten getöteten Gegner einen <color=highlight>Spalt</color>-Angriff aus.",
		en = "Юниты <img=unit_icons:tag_melee,icon_size/> Ближнего боя выполняют атаку <color=highlight>Рассечением</color> за каждые 3 совершённых убийства.",
		es = "Las unidades cuerpo a cuerpo <img=unit_icons:tag_melee,icon_size/> activan un ataque en <color=highlight>surco</color> por cada 3 enemigos que matan.",
		fr = "Les unités au corps-à-corps <img=unit_icons:tag_melee,icon_size/> déclenchent une attaque de type <color=highlight>coup circulaire</color> tous les 3 ennemis tués.",
		ja = "敵を3体倒すごとに、 近接<img=unit_icons:tag_melee,icon_size/>ユニットが<color=highlight>薙ぎ払い</color>攻撃を発動する。 ",
		ko = "근접 공격 <img=unit_icons:tag_melee,icon_size/> 유닛은 적을 3마리 처치할 때마다 <color=highlight>가르기</color> 공격을 사용합니다.",
		pl = "Jednostki walki wręcz <img=unit_icons:tag_melee,icon_size/> wykonują <color=highlight>sieknięcie</color> po zabiciu 3 wrogów.",
		ptBR = "As unidades corpo a corpo <img=unit_icons:tag_melee,icon_size/> ativam um ataque de <color=highlight>corte</color> a cada 3 inimigos que elas matarem.",
		zhCN = "每击杀3个敌人， 近战 <img=unit_icons:tag_melee,icon_size/> 单位发起一次<color=highlight>顺劈</color>攻击。 "
	},
	stat_name_bigger_map_view = {
		de = "Erheblich erhöhte Kartensichtweite.",
		en = "Сильно увеличивает обзор карты.",
		es = "Aumenta mucho la distancia visible del mapa.",
		fr = "Augmente considérablement la distance de vue sur la carte.",
		ja = "マップ視界距離が大幅に増加する。 ",
		ko = "맵 가시거리가 크게 증가했습니다.",
		pl = "Znacznie zwiększa widok mapy.",
		ptBR = "Aumenta muito a distância de visão do mapa.",
		zhCN = "地图可视范围大幅增加。 "
	},
	stat_name_bonus_run_xp = {
		de = "Bonus-XP",
		en = "Бонусный опыт",
		es = "Bonificación de XP",
		fr = "EXP bonus",
		ja = "ボーナスXP",
		ko = "보너스 XP",
		pl = "Dodatkowe PD",
		ptBR = "EXP Bônus",
		zhCN = "额外经验"
	},
	stat_description_bonus_run_xp = {
		de = "Zusätzliche XP, die am Ende des Laufs hinzugefügt werden. Wird von XP-Multiplikatoren beeinflusst.",
		en = "Дополнительный опыт, начисляемый в конце забега. На него влияют множители опыта.",
		es = "Los XP adicionales se añaden al final de la partida; se ve afectada por los multiplicadores de XP.",
		fr = "EXP supplémentaire ajoutée à la fin de la partie. Affecté par les multiplicateurs d’EXP.",
		ja = "ラン終了時に追加される追加XP。 XP倍率の影響を受ける。 ",
		ko = "이번 플레이 종료 시 추가 XP를 획득합니다. XP 배율에 영향을 받습니다.",
		pl = "Po zakończeniu rozgrywki otrzymujesz dodatkowe PD. Wpływają na nie mnożniki PD.",
		ptBR = "EXP adicional é adicionada no final da partida. Ela é afetada pelos multiplicadores de experiência.",
		zhCN = "每局游戏结束后获得的额外经验。 该数值受经验加成影响。 "
	},
	stat_name_performance_spreads_on_death = {
		de = "Beim Tod überträgt die Einheit alle Stapel von Performance <img=stack_icons:performance,icon_size/> auf die nächstgelegene verbündete Einheit.",
		en = "При смерти юниты передают все эффекты Выступления <img=stack_icons:performance,icon_size/> ближайшему союзному юниту.",
		es = "Al morir, las unidades transfieren una acumulación de rendimiento <img=stack_icons:performance,icon_size/> al aliado más cercano.",
		fr = "Lorsqu’elles meurent, les unités transfèrent tous leurs cumuls de Performance <img=stack_icons:performance,icon_size/> à l’unité alliée la plus proche.",
		ja = "死亡時、 ユニットが持っている演奏<img=stack_icons:performance,icon_size/>のスタックがすべて最も近くにいる味方ユニットに移る。 ",
		ko = "사망 시, 유닛들이 모든 퍼포먼스 <img=stack_icons:performance,icon_size/> 스택을 가장 가까이에 위치한 아군에게 전달합니다.",
		pl = "Ginące jednostki przekazują wszystkie punkty efektu występ <img=stack_icons:performance,icon_size/> najbliższej sojuszniczej jednostce.",
		ptBR = "Ao morrer, as unidades transferem todos os pontos acumulados de Performance <img=stack_icons:performance,icon_size/> para a unidade aliada mais próxima.",
		zhCN = "死亡时， 演出 <img=stack_icons:performance,icon_size/> 叠加层数的一半将转移到最近的友方单位身上。 "
	},
	stat_name_num_musical_notes = {
		de = "Musiknoten",
		en = "Музыкальные ноты",
		es = "Notas musicales",
		fr = "Notes de musique",
		ja = "音符",
		ko = "음표",
		pl = "Nuty",
		ptBR = "Notas musicais",
		zhCN = "音符"
	},
	stat_description_num_musical_notes = {
		de = "Wie viele Noten erzeugt werden, wenn ein <color=highlight>Crescendo</color> ausgelöst wird.",
		en = "Сколько музыкальных нот создаётся при срабатывании <color=highlight>Крещендо</color>.",
		es = "Determina la cantidad de notas musicales que se generan cuando se activa un <color=highlight>crescendo</color>.",
		fr = "Détermine le nombre de notes de musique créées lorsqu’un <color=highlight>Crescendo</color> est déclenché.",
		ja = "<color=highlight>クレッシェンド</color>の発動時に放たれる音符の数。 ",
		ko = "<color=highlight>크레센도</color> 발동 시 생성되는 음표의 개수입니다.",
		pl = "Ile pojawia się nut, gdy aktywowane zostaje <color=highlight>crescendo</color>.",
		ptBR = "A quantidade de notas musicais criadas quando <color=highlight>Crescendo</color> for desencadeado.",
		zhCN = "<color=highlight>渐强</color>触发时产生的音符数量。 "
	},
	stat_name_musical_note_duration_multiplier = {
		de = "Musiknotendauer",
		en = "Длительность музыкальных нот",
		es = "Duración de nota musical",
		fr = "Durée des notes de musique",
		ja = "音符持続時間",
		ko = "음표 지속 시간",
		pl = "Czas trwania nut",
		ptBR = "Duração das notas musicais",
		zhCN = "音符持续时间"
	},
	stat_description_musical_note_duration_multiplier = {
		de = "Multipliziert die Verweildauer aller Musiknoten.",
		en = "Умножает время существования всех музыкальных нот.",
		es = "Multiplica la duración de todas las notas musicales.",
		fr = "Multiplie la durée de vie de toutes les notes de musique.",
		ja = "すべての音符の持続時間が延びる。 ",
		ko = "모든 음표들의 지속시간이 증가합니다.",
		pl = "Wydłuża czas trwania wszystkich nut.",
		ptBR = "Multiplica a duração de todas as notas musicais.",
		zhCN = "延长所有音符的持续时间。 "
	},
	stat_name_musical_notes_deal_feeble = {
		de = "Musiknoten fügen Schwäche hinzu",
		en = "Музыкальные ноты накладывают Слабость",
		es = "Las notas musicales infligen debilidad",
		fr = "Les notes de musique infligent Faiblesse.",
		ja = "音符で非力付与",
		ko = "음표들이 취약 피해를 줍니다.",
		pl = "Nuty zadają efekt bezsilność.",
		ptBR = "As notas musicais aplicam Fracote",
		zhCN = "音符施加虚弱状态"
	},
	stat_name_musical_notes_deal_brittle = {
		de = "Musiknoten fügen Brüchig hinzu",
		en = "Музыкальные ноты накладывают Хрупкость",
		es = "Las notas musicales infligen fragilidad",
		fr = "Les notes de musique infligent Fragilité.",
		ja = "音符で脆弱付与",
		ko = "음표들이 불안정 피해를 줍니다.",
		pl = "Nuty muzyczne zadają efekt osłabienie.",
		ptBR = "As notas musicais aplicam Frágil",
		zhCN = "音符施加脆弱状态"
	},
	stat_name_deal_plague_on_hit = {
		de = "Fernkampf <img=unit_icons:tag_ranged,icon_size/>-Einheiten fügen Gegnern, die keine Stapel <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> haben, <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> <color=highlight>bei Treffer</color> zu.",
		en = "Юниты <img=unit_icons:tag_ranged,icon_size/> Дальнего боя накладывают <color=plague>Чуму</color> <img=stack_icons:plague,icon_size/> <color=highlight>при попадании</color> на врагов, которые ещё не заражены <color=plague>Чумой</color> <img=stack_icons:plague,icon_size/>.",
		es = "Las unidades a distancia <img=unit_icons:tag_ranged,icon_size/> infligen <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> <color=highlight>al golpear</color> a enemigos que no sufren ya <color=plague>plaga</color> <img=stack_icons:plague,icon_size/>.",
		fr = "Les unités à distance <img=unit_icons:tag_ranged,icon_size/> appliquent <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> <color=highlight>à l’impact</color> aux ennemis qui n’en sont pas déjà affectés.",
		ja = "遠隔<img=unit_icons:tag_ranged,icon_size/>ユニットが、 <color=highlight>命中時</color>まだ<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>の影響を受けていない敵に、 <color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を付与する。 ",
		ko = "원거리 <img=unit_icons:tag_ranged,icon_size/> 유닛들이 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 피해를 입지 않은 적을 <color=highlight>공격하면</color> <color=plague>전염병</color> <img=stack_icons:plague,icon_size/>대미지를 줍니다.",
		pl = "Jednostki dystansowe <img=unit_icons:tag_ranged,icon_size/> zadają efekt <color=plague>zaraza</color> <img=stack_icons:plague,icon_size/> <color=highlight>przy trafieniu</color> wrogów, którzy nie są jeszcze dotknięci <color=plague>zarazą</color> <img=stack_icons:plague,icon_size/>.",
		ptBR = "As unidades à distância <img=unit_icons:tag_ranged,icon_size/> causam <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> <color=highlight>ao atingirem</color> os inimigos que ainda não estejam afligidos pela <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		zhCN = "远程 <img=unit_icons:tag_ranged,icon_size/> 单位<color=highlight>命中时</color>， 对尚未感染<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 的敌人施加<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 状态。 "
	},
	stat_name_plague_projectile_every_x_stacks = {
		de = "Pro 5 zugefügten Stapeln <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> spritzen Gegner ein Projektil auf Gegner in der Nähe, das <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> zufügt.",
		en = "За каждые 5 наложенных эффектов <color=plague>Чумы</color> <img=stack_icons:plague,icon_size/> враги выплёвывают снаряд в ближайшего врага, который тоже накладывает <color=plague>Чуму</color> <img=stack_icons:plague,icon_size/>.",
		es = "Por cada 5 acumulaciones de <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> aplicadas, los enemigos lanzan un proyectil a un enemigo cercano, que le inflige <color=plague>plaga</color> <img=stack_icons:plague,icon_size/>.",
		fr = "Pour chaque tranche de 5 cumuls de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> appliqués, les ennemis crachent un projectile sur un ennemi proche qui applique <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		ja = "<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を5スタック付与するごとに、 敵が近くの敵1体に向かって投射物を飛ばし、 <color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を付与する。 ",
		ko = "<color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 스택이 5개씩 중첩될 때마다 적들이 근처의 적에게 투사체를 발사하여 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/>피해를 입힙니다.",
		pl = "Za każde 5 punktów efektu <color=plague>zaraza</color> <img=stack_icons:plague,icon_size/> wrogowie rzucają pociskiem w pobliskiego wroga, zadając mu <color=plague>zarazę</color> <img=stack_icons:plague,icon_size/>.",
		ptBR = "A cada 5 pontos acumulados de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> aplicados, os inimigos cospem um projétil em um inimigo próximo que aplica a <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		zhCN = "每叠加5层<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/>， 敌人向一个附近敌方单位喷射呕吐物， 对其施加<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 状态。 "
	},
	stat_name_plague_easier_to_crit = {
		de = "Der <color=plague>Seuchen</color><img=stack_icons:plague,icon_size/>-Schaden ist <color=bad_red>um 25 % reduziert</color>, aber die <color=crit>Krit.<img=damage_icon:icon_crit,icon_size/>-Chance-Skalierung</color> eingehender Treffer wird um 2 % pro Stapel <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> multipliziert.",
		en = "Урон от <color=plague>Чумы</color> <img=stack_icons:plague,icon_size/> <color=bad_red>уменьшается на 25%</color>, но входящие удары получают <color=crit>множитель шанса крита <img=damage_icon:icon_crit,icon_size/></color> в размере 2% за каждый эффект <color=plague>Чумы</color> <img=stack_icons:plague,icon_size/>.",
		es = "El daño de <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> <color=bad_red>se reduce en un 25 %</color>, pero la <color=crit>probabilidad de crítico <img=damage_icon:icon_crit,icon_size/></color> de los golpes que sufre la unidad se multiplica en un 2 % por cada acumulación de <color=plague>plaga</color> <img=stack_icons:plague,icon_size/>.",
		fr = "Les dégâts de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> sont <color=bad_red>réduits de 25 %</color>, mais l’<color=crit>augmentation de chance de coup critique <img=damage_icon:icon_crit,icon_size/></color> des attaques subies est multipliée de 2 % par cumul de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		ja = "<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>のダメージが<color=bad_red>25%減少する</color>が、 攻撃を受けたときの<color=crit>クリティカル <img=damage_icon:icon_crit,icon_size/>率調整</color>が<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>のスタックごとに2%増加する。 ",
		ko = "<color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 피해는 <color=bad_red>25% 감소하지만</color>, 이후 공격들의 <color=crit>치명 <img=damage_icon:icon_crit,icon_size/>확률</color>이 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 스택 1개당 2%씩 증가합니다.",
		pl = "Obrażenia od <color=plague>zarazy</color> <img=stack_icons:plague,icon_size/> są <color=bad_red>zmniejszone o 25%</color>, ale <color=crit>skalowanie się szansy na cios kryt. <img=damage_icon:icon_crit,icon_size/></color> otrzymywanych ciosów jest mnożone o 2% za każdy punkt <color=plague>zarazy</color> <img=stack_icons:plague,icon_size/>.",
		ptBR = "O dano da <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> é <color=bad_red>reduzido em 25%</color>, mas os golpes iminentes têm chance de escalonamento de <color=crit>crítico <img=damage_icon:icon_crit,icon_size/></color> multiplicado em 2% por cada aponto acumulado de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		zhCN = "<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 伤害<color=bad_red>降低25%</color>， 但受到攻击会提高<color=crit>暴击 <img=damage_icon:icon_crit,icon_size/> 率增幅</color>， 每层<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 提高2%。 "
	},
	stat_name_plague_reduces_damage = {
		de = "Der <color=plague>Seuche</color><img=stack_icons:plague,icon_size/>-Schaden ist <color=bad_red>um 50 % reduziert</color>, aber Gegner fügen 1 % weniger Schaden pro Stapel <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> zu.",
		en = "Урон от <color=plague>Чумы</color> <img=stack_icons:plague,icon_size/> <color=bad_red>уменьшается на 50%</color>, но враги наносят на 1% меньше урона за каждый эффект <color=plague>Чумы</color> <img=stack_icons:plague,icon_size/>.",
		es = "El daño de <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> <color=bad_red>se reduce en un 50 %</color>, pero los enemigos infligen un 1 % menos de daño por cada acumulación de <color=plague>plaga</color> <img=stack_icons:plague,icon_size/>.",
		fr = "Les dégâts de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> sont <color=bad_red>réduits de 50 %</color>, mais les ennemis infligent 1 % de dégâts en moins par cumul de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		ja = "<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>のダメージが<color=bad_red>50%減少する</color>が、 <color=plague>疫病</color> <img=stack_icons:plague,icon_size/>のスタックごとに、 敵が与えるダメージが1%減少する。 ",
		ko = "<color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 피해는 <color=bad_red>50% 감소하지만</color>, 적들의 공격력이 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 스택 1개당 1%씩 감소합니다.",
		pl = "Obrażenia od <color=plague>zarazy</color> <img=stack_icons:plague,icon_size/> są <color=bad_red>zmniejszone o 50%</color>, ale wrogowie zadają o 1% mniej obrażeń za każdy punkt <color=plague>zarazy</color> <img=stack_icons:plague,icon_size/>.",
		ptBR = "O dano de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> é <color=bad_red>reduzido em 50%</color>, mas os inimigos causam 1% de dano a menos por cada ponto acumulado de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/>.",
		zhCN = "<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 伤害<color=bad_red>降低50%</color>， 但敌人每叠加一层<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/>， 造成的伤害降低1%。 "
	},
	stat_name_sludge_step = {
		de = "Du hinterlässt eine Spur aus <color=plague>Schlamm</color>, der Gegnern in der Nähe <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> zufügt.",
		en = "Вы оставляете за собой след <color=plague>слизи</color>, накладывающий <color=plague>Чуму</color> <img=stack_icons:plague,icon_size/> на ближайших врагов.",
		es = "Dejas atrás un rastro de <color=plague>lodo</color> que inflige <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> a los enemigos cercanos.",
		fr = "Vous laissez derrière vous une traînée de <color=plague>boue</color>, infligeant <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> aux ennemis proches.",
		ja = "移動により<color=plague>ぬかるみ</color>の痕跡を残し、 近くの敵に<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を与える。 ",
		ko = "플레이어의 이동 경로에 주변의 적들에게 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 피해를 주는 <color=plague>진흙</color>이 남습니다.",
		pl = "Pozostawiasz za sobą smugę <color=plague>szlamu</color>, zadając pobliskim wrogom <color=plague>zarazę</color> <img=stack_icons:plague,icon_size/>.",
		ptBR = "Você deixa um rastro de <color=plague>lodo</color>, aplicando a <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> aos inimigos nas proximidades.",
		zhCN = "你走过的路上会留下一道<color=plague>淤泥</color>， 对附近敌人施加<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 状态。 "
	},
	stat_name_friendly_units_start_with_rot = {
		de = "Verbündete Einheiten werden mit einem Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> wiedererweckt.",
		en = "Союзные юниты возрождаются с одним эффектом <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>.",
		es = "Las unidades aliadas reaparecen con 1 acumulación de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>.",
		fr = "Les unités alliées réapparaissent avec un cumul de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>.",
		ja = "味方ユニットが、 <color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を1スタック持ってリスポーンする。 ",
		ko = "아군 유닛이 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택 1개를 가지고 부활합니다.",
		pl = "Sojusznicze jednostki odradzają się z 1 punktem efektu <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/>.",
		ptBR = "As unidades aliadas renascem com um ponto acumulado de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>.",
		zhCN = "复活时， 友方单位获得1层 <color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 。 "
	},
	stat_name_controlled_decomposition = {
		de = "<color=highlight>Bei einem Kill</color> erhalten verbündete Einheiten 5 Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>, wenn sie weniger als 50 Stapel haben, und verlieren 3 Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>, wenn sie mehr als 50 Stapel haben.",
		en = "<color=highlight>При убийстве</color> союзные юниты получают 5 эффектов <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>, если у них меньше 50 эффектов, и теряют 3 эффекта <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>, если у них больше 50 эффектов.",
		es = "<color=highlight>Al matar</color>, las unidades aliadas obtienen 5 acumulaciones de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> cuando tienen menos de 50 acumulaciones; además, pierden 3 acumulaciones de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> cuando tienen más de 50 acumulaciones.",
		fr = "<color=highlight>À chaque élimination</color>, les unités alliées obtiennent 5 cumuls de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> lorsqu’elles en ont moins de 50 et en perdent 3 lorsqu’elles en ont plus de 50.",
		ja = "<color=highlight>キル時</color>、 味方ユニットは所持している<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>が50スタック未満の場合、 5スタックを獲得し、 50スタックを超えている場合は、 3スタックを失う。 ",
		ko = "<color=highlight>적 사살 시</color>, 아군 유닛의 부패 스택이 50개 미만일 경우 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택 5개를 획득합니다. 부패 스택이 50개 이상일 경우 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택 3개가 감소합니다.",
		pl = "<color=highlight>Przy zabiciu</color> sojusznicze jednostki zyskują 5 punktów <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/>, gdy mają mniej niż 50 punktów, a tracą 3 punkty tego efektu, gdy mają ich więcej niż 50.",
		ptBR = "<color=highlight>No abate</color>, as unidades aliadas ganham 5 pontos acumulados de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> quando tiverem menos de 50 pontos acumulados e perdem 3 pontos acumulados de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> quando tiverem mais de 50 pontos acumulados.",
		zhCN = "<color=highlight>击杀时</color>， 友方单位在<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/>层数少于50层时， 增加5层； 在<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/>层数超过50层时， 减少3层。 "
	},
	stat_name_putrid_detonation = {
		de = "Wenn eine verbündete Einheit durch <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> stirbt, explodiert sie und verursacht <color=highlight>25 % ihres maximalen Lebens</color> als <color=highlight>Flächenschaden</color> <img=unit_icons:tag_aoe,icon_size/>.",
		en = "Когда союзный юнит умирает от <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>, он взрывается и наносит <color=highlight>25% от своего максимального здоровья</color> как <color=highlight>урон по площади</color> <img=unit_icons:tag_aoe,icon_size/>.",
		es = "Cuando una unidad aliada muere por <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>, explota e inflige un <color=highlight>25 % de su salud máxima</color> como <color=highlight>daño de área</color> <img=unit_icons:tag_aoe,icon_size/>.",
		fr = "Lorsqu’une unité alliée meurt à cause de la <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>, elle explose et inflige des dégâts de <color=highlight>zone</color> <img=unit_icons:tag_aoe,icon_size/> équivalents à <color=highlight>25 % de son maximum de PV</color>.",
		ja = "味方ユニットは<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>で死亡すると爆発し、 <color=highlight>最大HPの25%</color>を<color=highlight>範囲攻撃</color> <img=unit_icons:tag_aoe,icon_size/>ダメージとして与える。 ",
		ko = "<color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택으로 아군 유닛이 사망하면, 해당 유닛은 폭발하여, <color=highlight>최대 체력의 25%</color>에 해당하는 <color=highlight>범위 대미지</color> <img=unit_icons:tag_aoe,icon_size/> 를 줍니다.",
		pl = "Gdy sojusznicza jednostka umiera z powodu <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/>, wybucha i zadaje obrażenia <color=highlight>obszarowe</color> <img=unit_icons:tag_aoe,icon_size/> równe <color=highlight>25% jej maks. zdrowia</color>.",
		ptBR = "Quando uma unidade aliada morre devido a <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>, ela explode e causa <color=highlight>25% de sua vida máxima</color> como dano em <color=highlight>Área de Efeito</color> <img=unit_icons:tag_aoe,icon_size/>.",
		zhCN = "友方单位因<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 而死亡时， 尸体将会爆炸， 并造成相当于其<color=highlight>最大生命值25%</color>的<color=highlight>范围</color> <img=unit_icons:tag_aoe,icon_size/> 伤害。 "
	},
	stat_name_damage_from_rot = {
		de = "Verbündete Einheiten erhalten 1 % Schadensmultiplikator pro Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>.",
		en = "Союзные юниты получают 1% множителя урона за каждый эффект <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>.",
		es = "Las unidades aliadas obtienen un multiplicador de un 1 % de daño por cada acumulación de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>.",
		fr = "Les unités alliées obtiennent un multiplicateur de dégâts de 1 % par cumul de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>.",
		ja = "味方ユニットが、 <color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>のスタックごとにダメージ倍率を1%獲得する。 ",
		ko = "아군 유닛은 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택 1개당 대미지 배율이 1% 증가합니다.",
		pl = "Sojusznicze jednostki zyskują +1% mnożnika obrażeń za każdy punkt efektu <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/>.",
		ptBR = "As unidades aliadas ganham 1% do multiplicador de dano por cada ponto acumulado de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>.",
		zhCN = "每叠加一层<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/>， 友方单位的伤害加成提高1%。 "
	},
	stat_name_attack_rate_from_rot = {
		de = "Verbündete Einheiten erhalten 1 % Angriffsrate-Multiplikator pro Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>.",
		en = "Союзные юниты получают 1% множителя скорости атаки за каждый эффект <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>.",
		es = "Las unidades aliadas obtienen un multiplicador de un 1 % de frecuencia de ataque por cada acumulación de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>.",
		fr = "Les unités alliées obtiennent un multiplicateur de vitesse d’attaque de 1 % par cumul de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>.",
		ja = "味方ユニットが、 <color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>のスタックごとに攻撃速度倍率を1%獲得する。 ",
		ko = "아군 유닛은 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택 1개당 공격속도 배율이 1% 증가합니다.",
		pl = "Sojusznicze jednostki +1% mnożnika prędkości ataku za każdy punkt efektu <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/>.",
		ptBR = "As unidades aliadas ganham 1% do multiplicador de frequência de ataque por cada ponto acumulado de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>.",
		zhCN = "每叠加一层<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/>， 友方单位的攻击速度加成提高1%。 "
	},
	stat_name_on_rot_death_nearby_friendlies_lose_rot = {
		de = "Wenn eine verbündete Einheit an <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> stirbt, verlieren alle verbündeten Einheiten in der Nähe 50 % ihrer <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>. Gilt nicht für reanimierte Gegner.",
		en = "Когда союзный юнит умирает от <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>, все ближайшие союзные юниты теряют 50% своих эффектов <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>. Не действует на оживлённых врагов.",
		es = "Cuando una unidad aliada muere por <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>, todos los aliados cercanos pierden un 50 % de su <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>. No se aplica a los enemigos reanimados.",
		fr = "Lorsqu’une unité alliée meurt de la <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>, toutes les unités alliées proches perdent 50 % de leurs cumuls de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>. Ne s’applique pas aux ennemis réanimés.",
		ja = "味方ユニットが<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>で死亡すると、 近くの味方ユニット全員が、 自身の<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>の50%を失う。 再生した敵には適用されない。 ",
		ko = "<color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택으로 아군 유닛이 사망하면, 주변 모든 아군 유닛의 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택이 50% 감소합니다. 부활시킨 적에겐 적용되지 않습니다.",
		pl = "Gdy sojusznicza jednostka umiera przez <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/>, wszystkie pobliskie jednostki sojusznicze tracą 50% swoich punktów <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/>. Nie dotyczy ożywionych wrogów.",
		ptBR = "Quando uma unidade aliada morre de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>, todas as unidades aliadas próximas perdem 50% de sua <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>. Não é aplicado aos inimigos reanimados.",
		zhCN = "友方单位因<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 而死亡时， 附近全体友方单位的<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 层数减少50%。 对受到征召的敌方单位无效。 "
	},
	stat_name_deal_rot_on_hit = {
		de = "Verbündete Einheiten fügen bei Treffern Gegnern <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> zu, wenn diese noch keine <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> haben.",
		en = "Союзные юниты накладывают <color=rot>Гниение</color> <img=stack_icons:rot,icon_size/> при попадании по врагам, ещё не заражённым <color=rot>Гниением</color> <img=stack_icons:rot,icon_size/>.",
		es = "Las unidades aliadas infligen <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> al golpear a enemigos que no sufren ya <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/>.",
		fr = "Les unités alliées appliquent <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> lorsqu’elles touchent des ennemis qui n’en sont pas déjà affectés.",
		ja = "味方ユニットが、 命中時まだ<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>の影響を受けていない敵に、 <color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を付与する。 ",
		ko = "아군 유닛은 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택이 없는 적들을 공격 시 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 대미지를 줍니다.",
		pl = "Sojusznicze jednostki zadają efekt <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/> <color=highlight>przy trafieniu</color> wrogów, którzy nie są jeszcze dotknięci <color=rot>rozkładem</color> <img=stack_icons:rot,icon_size/>.",
		ptBR = "As unidades aliadas aplicam a <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> ao acertar os inimigos que ainda não estejam afligidos pela <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>.",
		zhCN = "友方单位命中时， 对尚未感染<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 的敌人施加<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 状态。 "
	},
	stat_name_chance_to_convert_enemy_to_zombie = {
		de = "Beim Tod haben gegnerische Einheiten eine Chance von 0,75 % pro Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>, wieder aufzuerstehen und an deiner Seite zu kämpfen.",
		en = "При смерти вражеские юниты имеют 0,75% шанса за каждый эффект <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/> подняться вновь и сражаться на вашей стороне.",
		es = "Al morir, las unidades enemigas tienen una probabilidad del 0,75% por cada acumulación de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> de resucitar y luchar en tu bando.",
		fr = "Lorsqu’elles meurent, les unités ennemies ont 0,75 % de probabilités par cumul de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> de se relever et de combattre à vos côtés.",
		ja = "死亡時、 敵ユニットが<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>1スタックにつき0.75%の確率で復活し、 味方として戦う。 ",
		ko = "사망 시, 적 유닛들은 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택 1개당 0.75% 확률로 아군이 되어 부활합니다.",
		pl = "Po śmierci jednostki wroga mają za każdy punkt <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/> 0,75% szansy na ożycie i dołączenie do walki po twojej stronie.",
		ptBR = "Ao morrerem, as unidades inimigas têm 0.75% de chance por cada ponto acumulado de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> de se erguerem novamente e lutarem ao seu lado.",
		zhCN = "每叠加一层 <color=rot>腐烂</color> <img=stack_icons:rot,icon_size/>， 敌方单位死亡时有0.75的几率复活， 并为你而战。 "
	},
	stat_name_zombies_deal_rot_on_hit = {
		de = "<color=rot>Reanimierte Gegner</color> fügen bei Treffern 1 Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> zu.",
		en = "<color=rot>Оживлённые враги</color> накладывают 1 эффект <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/> при попадании по врагам.",
		es = "Los <color=rot>enemigos reanimados</color> infligen 1 de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> al golpear a los enemigos.",
		fr = "Les <color=rot>ennemis ranimés</color> appliquent 1 cumul de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> lorsqu’ils touchent un ennemi.",
		ja = "<color=rot>再生した敵</color>の攻撃が命中すると、 <color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を1スタック付与する。 ",
		ko = "<color=rot>부활한 적들은</color> 적 공격 시 1 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 대미지를 줍니다.",
		pl = "<color=rot>Ożywieni wrogowie</color> zadają przy trafieniu 1 punkty efektu <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/>.",
		ptBR = "Os <color=rot>inimigos reanimados</color> aplicam 1 pontos de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> ao atingirem.",
		zhCN = "<color=rot>受到征召的敌方单位</color>命中时对敌人施加1层<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 状态。 "
	},
	stat_name_friendly_rot_death_cap = {
		de = "<color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/>-Todeslimit bei Verbündeten",
		en = "Порог смерти союзников от <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>",
		es = "Límite de muerte por <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> aliada",
		fr = "Limite de morts alliées par <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/>",
		ja = "味方の<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>死亡上限",
		ko = "아군 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 사망 한도",
		pl = "Próg śmierci sojuszników od <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/>",
		ptBR = "Limite de morte dos aliados por <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/>",
		zhCN = "友方单位<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 死亡上限"
	},
	stat_name_player_rot_spawns_flies = {
		de = "Pro 100 vom <color=highlight>Spieler</color> verursachten Stapeln <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> erscheint ein <color=rot>Fliegenschwarm</color>.",
		en = "Каждые 100 эффектов <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/>, наложенных <color=highlight>игроком</color>, создают <color=rot>рой мух</color>",
		es = "Cada 100 acumulaciones de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> infligidas por el <color=highlight>jugador</color> generan un <color=rot>enjambre de moscas</color>.",
		fr = "Chaque tranche de 100 cumuls de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> appliqués par le <color=highlight>joueur</color> fait apparaître un <color=rot>essaim de mouches</color>.",
		ja = "<color=highlight>プレイヤー</color>が<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を100スタック付与するたびに、 <color=rot>ハエの群れ</color>が出現する。 ",
		ko = "<color=highlight>플레이어</color>가 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택을 100개 쌓을 때마다, <color=rot>파리 군단</color>을 소환합니다.",
		pl = "Co każde 100 punktów efektu <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/> zadanych przez <color=highlight>gracza</color> pojawia się <color=rot>Rój much</color>.",
		ptBR = "A cada 100 pontos acumulados de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> causados pelo <color=highlight>jogador</color>, uma <color=rot>nuvem de moscas</color> é gerada",
		zhCN = "<color=highlight>玩家</color>每施加100层<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/>， 会引来1片<color=rot>蝇群</color>。 "
	},
	stat_name_swarm_of_flies = {
		de = "Fliegenschwarm",
		en = "Рой мух",
		es = "Enjambre de moscas",
		fr = "Essaim de mouches",
		ja = "ハエの群れ",
		ko = "파리 군단",
		pl = "Rój much",
		ptBR = "Nuvem de Moscas",
		zhCN = "蝇群"
	},
	stat_description_swarm_of_flies = {
		de = "Schwirrt umher und fügt Gegnern in der Nähe <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> zu.",
		en = "Кружат вокруг и накладывают <color=rot>Гниение</color> <img=stack_icons:rot,icon_size/> на ближайших врагов.",
		es = "Revolotean infligiendo <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> a los enemigos cercanos.",
		fr = "Vole en appliquant <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> aux ennemis proches.",
		ja = "周囲を飛び回り、 近くの敵に<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を付与する。 ",
		ko = "근처의 적 주변을 날아다니며 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 대미지를 줍니다.",
		pl = "Lata wokół, zadając <color=rot>rozkład</color> <img=stack_icons:rot,icon_size/> pobliskim wrogom.",
		ptBR = "Voam ao redor aplicando a <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> aos inimigos nas proximidades.",
		zhCN = "四处飞舞， 对附近敌人施加<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 状态。 "
	},
	stat_description_friendly_rot_death_cap = {
		de = "Anzahl der Stapel <color=rot>Fäulnis</color> <img=stack_icons:rot,icon_size/> mit denen verbündete Einheiten automatisch <color=bad_red>sterben</color>.",
		en = "Сколько эффектов <color=rot>Гниения</color> <img=stack_icons:rot,icon_size/> требуется, прежде чем союзный юнит автоматически <color=bad_red>умрёт</color>.",
		es = "La cantidad de acumulaciones de <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> que hacen falta antes de que una unidad aliada <color=bad_red>muera</color> automáticamente.",
		fr = "Nombre de cumuls de <color=rot>Putréfaction</color> <img=stack_icons:rot,icon_size/> nécessaires avant qu’une unité alliée <color=bad_red>meure</color> automatiquement.",
		ja = "味方ユニットが自動で<color=bad_red>死亡</color>するまでに必要な<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>のスタック数。 ",
		ko = "아군 유닛이 자동으로 <color=bad_red>사망하기전</color>까지 필요한 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 스택입니다.",
		pl = "Ile punktów <color=rot>rozkładu</color> <img=stack_icons:rot,icon_size/> sprawia, że jednostka sojusznicza automatycznie <color=bad_red>umrze</color>.",
		ptBR = "Quantos pontos acumulados de <color=rot>Putrefação</color> <img=stack_icons:rot,icon_size/> são necessários antes que uma unidade aliada <color=bad_red>morra</color> automaticamente.",
		zhCN = "友方单位自动<color=bad_red>死亡</color>所需的<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 层数。 "
	},
	stat_name_heal_on_chain = {
		de = "Heilung wenn Gekettet",
		en = "Лечение при сковывании",
		es = "Curación con encadenamiento",
		fr = "Guérison lorsque enchaîné",
		ja = "束縛状態での回復",
		ko = "구속 상태일때 체력 회복",
		pl = "Leczenie podczas skucia",
		ptBR = "Cura ao ser Acorrentada",
		zhCN = "束缚单位恢复量"
	},
	stat_description_heal_on_chain = {
		de = "Prozentualer Anteil der max. Gesundheit, die geheilt wird, wenn eine Einheit <color=highlight>Gekettet</color> wird.",
		en = "Процент от максимального здоровья, который восстанавливается, когда юнит становится <color=highlight>Скованным</color>.",
		es = "El porcentaje de salud máxima que se cura cuando una unidad sufre <color=highlight>encadenamiento</color>.",
		fr = "Pourcentage du maximum de PV restaurés lorsqu’une unité est <color=highlight>enchaînée</color>.",
		ja = "ユニットが<color=highlight>束縛</color>状態になると回復する、 最大HPの割合。 ",
		ko = "유닛이 <color=highlight>구속</color> 상태가 되면 최대 체력의 일부를 회복합니다.",
		pl = "Procent maks. zdrowia leczonego, gdy jednostka staje się <color=highlight>skuta</color>.",
		ptBR = "Uma porcentagem da saúde máxima é curada quando uma unidade for <color=highlight>Acorrentada</color>.",
		zhCN = "身处<color=highlight>束缚</color>状态下， 一个单位能恢复的最大生命值百分比。 "
	},
	stat_name_gain_stack_on_chain = {
		de = "Erhält Stapel bei Gekettet",
		en = "Получение эффекта при сковывании",
		es = "Obtener acumulación con encadenamiento",
		fr = "Obtention de cumuls lorsque enchaîné",
		ja = "束縛状態でのスタック獲得",
		ko = "구속 상태 시 스택 누적",
		pl = "Efekt zdobywany podczas skucia",
		ptBR = "Ganho de acúmulo ao ser Acorrentada",
		zhCN = "束缚单位获得叠加状态"
	},
	stat_description_gain_stack_on_chain = {
		de = "Wenn eine Einheit <color=highlight>Gekettet</color> wird, erhält sie eine Anzahl an Stapeln des jeweiligen Typs.",
		en = "Когда юнит становится <color=highlight>Скованным</color>, он получает указанное количество эффектов заданного типа.",
		es = "Cuando una unidad sufre <color=highlight>encadenamiento</color>, obtiene una cantidad de acumulación de un tipo determinado.",
		fr = "Lorsqu’une unité est <color=highlight>enchaînée</color>, elle obtient un certain nombre de cumuls d’un type donné.",
		ja = "ユニットが<color=highlight>束縛</color>状態になると、 そのユニットが特定タイプのスタックを一定数獲得する。 ",
		ko = "유닛이 <color=highlight>구속</color> 상태가 되면, 특정 타입의 스택을 획득합니다.",
		pl = "Gdy jednostka stanie się <color=highlight>skuta</color>, otrzymuje liczbę punktów efektu danego typu.",
		ptBR = "Quando uma unidade for <color=highlight>Acorrentada</color>, ela ganha o número de acúmulos do tipo especificado.",
		zhCN = "身处<color=highlight>束缚</color>状态下， 一个单位获得的特定类型的叠加层数。 "
	},
	stat_name_deal_stack_on_player_hit = {
		de = "Füge Stapel bei Treffer vom Spieler hinzu.",
		en = "Наложение эффекта при ударе по игроку",
		es = "Infligir acumulación al golpear al jugador",
		fr = "Application de cumul lorsque le joueur est touché",
		ja = "被命中時のスタック付与",
		ko = "플레이어가 공격 받을시 스택 부여",
		pl = "Efekt zadawany przy trafieniu gracza",
		ptBR = "Ganho de acúmulo ao atingir o jogador",
		zhCN = "玩家被击中时施加叠加状态"
	},
	stat_description_deal_stack_on_player_hit = {
		de = "Der Angreifer erhält einen Stapel des jeweiligen Typs, wenn er den Spieler angreift.",
		en = "Атакующий получает один эффект заданного типа, когда атакует игрока.",
		es = "El atacante obtiene una acumulación del tipo determinado al atacar al jugador.",
		fr = "L’attaquant se voit appliquer un cumul d’un type donné lorsqu’il attaque le joueur.",
		ja = "敵がプレイヤーを攻撃すると、 その敵が特定タイプのスタックを1獲得する。 ",
		ko = "플레이어를 공격하는 적은 특정 타입의 스택을 획득합니다.",
		pl = "Atakujący otrzymuje efekt danego typu, gdy atakuje gracza.",
		ptBR = "O atacante ganha um acúmulo do tipo especificado ao atacar o jogador.",
		zhCN = "敌方在攻击玩家时， 获得一层特定类型的叠加状态。 "
	},
	stat_name_max_chained_units = {
		de = "Max. Gekettete Einheiten",
		en = "Максимум скованных юнитов",
		es = "Máximo de unidades con encadenamiento",
		fr = "Maximum d’unités enchaînées",
		ja = "最大束縛数",
		ko = "최대 구속 수",
		pl = "Maks. skutych jednostek",
		ptBR = "Máximo de unidades Acorrentadas",
		zhCN = "最大束缚单位数量"
	},
	stat_description_max_chained_units = {
		de = "Wie viele Einheiten gleichzeitig <color=highlight>Gekettet</color> sein können.",
		en = "Сколько юнитов могут быть <color=highlight>Скованными</color> одновременно.",
		es = "La cantidad de unidades que pueden sufrir <color=highlight>encadenamiento</color> a la vez.",
		fr = "Nombre d’unités pouvant être <color=highlight>enchaînées</color> simultanément.",
		ja = "同時に<color=highlight>束縛</color>できるユニットの数。 ",
		ko = "동시에 <color=highlight>구속할</color> 수 있는 유닛의 수입니다.",
		pl = "To, ile jednostek może być <color=highlight>skutych</color> jednocześnie. ",
		ptBR = "Quantas unidades podem ser <color=highlight>Acorrentadas</color> simultaneamente.",
		zhCN = "同时处于<color=highlight>束缚</color>状态的单位数量。 "
	},
	stat_name_player_thorns = {
		de = "Spielerdornen",
		en = "Шипы игрока",
		es = "Espinas de jugador",
		fr = "Joueur épineux",
		ja = "プレイヤーのトゲ",
		ko = "플레이어의 가시",
		pl = "Kolce gracza",
		ptBR = "Espinhos do Jogador",
		zhCN = "玩家荆棘"
	},
	stat_description_player_thorns = {
		de = "Spieler verursacht einen prozentualen Anteil des erlittenen Schadens als <color=highlight>Dornen</color> <img=stack_icons:thorns,icon_size/>-Schaden bei einem Treffer",
		en = "Игрок наносит часть входящего урона в виде урона от <color=highlight>Шипов</color> <img=stack_icons:thorns,icon_size/> при получении удара",
		es = "Al ser golpeado, el jugador inflige un porcentaje del daño que sufriría en forma de <color=highlight>espinas</color> <img=stack_icons:thorns,icon_size/>.",
		fr = "Lorsqu’il subit une attaque, le personnage du joueur inflige un pourcentage des dégâts subis sous forme de dégâts d’<color=highlight>Épines</color> <img=stack_icons:thorns,icon_size/>.",
		ja = "攻撃された時、 受けたダメージの一定割合を<color=highlight>トゲ</color> <img=stack_icons:thorns,icon_size/>ダメージとして与える。 ",
		ko = "플레이어가 공격받을 때 받는 대미지의 일부를 <color=highlight>가시</color> <img=stack_icons:thorns,icon_size/> 대미지로 적에게 되돌려줍니다.",
		pl = "Gracz zadaje pewien procent otrzymywanych obrażeń <color=highlight>kolcami</color> <img=stack_icons:thorns,icon_size/>, gdy zostaje trafiony. ",
		ptBR = "O jogador causa uma porcentagem do dano iminente como dano de <color=highlight>Espinhos</color> <img=stack_icons:thorns,icon_size/> ao atingir.",
		zhCN = "被击中时， 玩家会将一定比例的所受伤害转换的<color=highlight>荆棘</color> 伤害。 "
	},
	stat_name_player_thorns_knockback = {
		de = "Spieler Dornen-Rückstoß",
		en = "Отбрасывание от Шипов игрока",
		es = "Retroceso de espinas de jugador",
		fr = "Joueur épineux repoussant",
		ja = "プレイヤーのトゲノックバック",
		ko = "플레이어 가시 넉백",
		pl = "Odrzut z kolców gracza",
		ptBR = "Empurrão de Espinhos do jogador",
		zhCN = "玩家荆棘击退"
	},
	stat_description_player_thorns_knockback = {
		de = "Gegner werden zurückgestoßen, wenn sie dem Spieler Schaden zufügen.",
		en = "Враги отбрасываются назад, когда наносят урон игроку.",
		es = "Cuando los enemigos infligen daño al jugador, sufren retroceso.",
		fr = "Les ennemis sont repoussés lorsqu’ils infligent des dégâts au joueur.",
		ja = "プレイヤーにダメージを与えた敵がノックバックされる。 ",
		ko = "적들이 플레이어를 공격 시 뒤로 밀려납니다.",
		pl = "Wrogowie są odrzucani do tyłu, gdy zadają graczowi obrażenia.",
		ptBR = "Os inimigos são afastados por um empurrão quando causarem dano ao jogador.",
		zhCN = "敌方伤害玩家时会被击退。 "
	},
	stat_name_reduce_player_damage = {
		de = "Spieler Treffer Schadenreduktion",
		en = "Снижение урона при ударе по игроку",
		es = "Reducción de daño al golpear al jugador",
		fr = "Réduction des dégâts lorsque le joueur est touché",
		ja = "被命中時のダメージ軽減",
		ko = "플레이어가 받는 대미지 감소",
		pl = "Redukcja obrażeń po trafieniu gracza",
		ptBR = "Redução de dano ao acertar o jogador",
		zhCN = "玩家被击中时的减伤"
	},
	stat_description_reduce_player_damage = {
		de = "Prozentuale Reduktion des Schadens, der auf den Trupp verteilt wird, wenn der Spieler getroffen wird.",
		en = "Процент снижения урона, распределяемого по отряду, когда игрок получает удар.",
		es = "Cuando el jugador es golpeado, se aplica una reducción del daño en forma de porcentaje distribuido por el pelotón.",
		fr = "Réduction (en %) des dégâts infligés à l’escouade lorsque le joueur est touché.",
		ja = "プレイヤーが攻撃を受けた時、 部隊に与えられるダメージを軽減する割合。 ",
		ko = "플레이어가 공격받을 시 분대가 나누어 받는 대미지가 감소합니다.",
		pl = "Procentowe zmniejszenie obrażeń zadanych oddziałowi, gdy gracz zostaje trafiony.",
		ptBR = "A redução da porcentagem do dano distribuído à equipe quando o jogador é atingido.",
		zhCN = "玩家被击中时， 由战队分担的伤害百分比。 "
	},
	stat_name_player_hit_immunity_interval = {
		de = "Spieler Trefferimmunität Intervall (s)",
		en = "Интервал неуязвимости игрока после удара (сек.)",
		es = "Intervalo (en segundos) de inmunidad al golpear al jugador",
		fr = "Intervalle (en secondes) d’immunité lorsque le joueur est touché",
		ja = "被命中時の無敵時間",
		ko = "플레이어 피격 무적 시간 (초)",
		pl = "Okres odporności gracza po trafieniu (s)",
		ptBR = "Intervalo em (s) da imunidade de quando o jogador é atingido",
		zhCN = "玩家被命中免疫间隔"
	},
	stat_description_player_hit_immunity_interval = {
		de = "Dauer der Immunität des Spielers zwischen Treffern (Sekunden)",
		en = "Как долго игрок остаётся неуязвимым между ударами (в секундах).",
		es = "El tiempo (en segundos) que el jugador es inmune entre golpes.",
		fr = "Intervalle (en secondes) pendant lequel le joueur est immunisé contre les dégâts entre deux attaques.",
		ja = "プレイヤーが攻撃を受けた後、 次に攻撃を受けるまで無敵になる時間（秒）。 ",
		ko = "플레이어가 피격 후 무적 상태가 되는 시간(초)입니다.",
		pl = "Jak długo gracz jest odporny na obrażenia między trafieniami (w sekundach).",
		ptBR = "Quanto tempo o jogador fica imune entre os acertos (em segundos).",
		zhCN = "玩家被命中后， 免疫攻击的时间（按秒计算）。 "
	},
	stat_name_chained_damage_multiplier = {
		de = "Gekettet Schadensmultiplikator",
		en = "Множитель урона скованных юнитов",
		es = "Multiplicador de daño de encadenamiento",
		fr = "Multiplicateur de dégâts (unités enchaînées)",
		ja = "束縛状態でのダメージ倍率",
		ko = "구속 대미지 배율",
		pl = "Mnożnik obrażeń skutych",
		ptBR = "Multiplicador de dano Acorrentado",
		zhCN = "束缚单位伤害加成"
	},
	stat_description_chained_damage_multiplier = {
		de = "Erhöht den von <color=highlight>Geketteten</color> Einheiten verursachten Schaden, beeinflusst Basisschaden und die festen Schadensboni.",
		en = "Увеличивает урон <color=highlight>Скованных</color> юнитов, влияя на базовый урон и плоские прибавки к урону.",
		es = "Aumenta el daño infligido por unidades con <color=highlight>encadenamiento</color>. Afecta tanto al daño base como a los aumentos de daño.",
		fr = "Augmente les dégâts infligés par les unités <color=highlight>enchaînées</color>, affectant les dégâts de base et les augmentations de dégâts fixes.",
		ja = "<color=highlight>束縛</color>状態のユニットが与えるダメージを増加する。 これは基礎ダメージとダメージの固定増加分に影響する。 ",
		ko = "<color=highlight>구속</color> 상태인 유닛의 공격력이 증가하며, 기본 피해와 고정 피해 증가량에 영향을 줍니다.",
		pl = "Zwiększa obrażenia zadawane przez <color=highlight>skute</color> jednostki, wpływając na obrażenia bazowe oraz ich dodaną wartość.",
		ptBR = "Aumenta o dano causado pelas unidades <color=highlight>Acorrentadas</color>, afetando o dano base e com aumento no dano fixo.",
		zhCN = "提高<color=highlight>束缚</color>单位造成的伤害。 影响基础伤害和固定伤害加值。 "
	},
	stat_name_chained_max_health_multiplier = {
		de = "Gekettet max. Lebensmultiplikator",
		en = "Множитель здоровья в цепи",
		es = "Multiplicador de salud máxima de encadenamiento",
		fr = "Multiplicateur de PV max. (unités enchaînées)",
		ja = "束縛状態での最大HP倍率",
		ko = "구속 최대 체력 배율",
		pl = "Mnożnik maks. zdrowia skutych",
		ptBR = "Multiplicador de saúde máxima Acorrentado",
		zhCN = "束缚单位最大生命值加成"
	},
	stat_description_chained_max_health_multiplier = {
		de = "Erhöht das max. Leben von <color=highlight>Geketteten</color> Einheiten durch Multiplikation von Basisleben mit allen festen Lebensboni.",
		en = "Повышает максимальное здоровье, пока юнит находится в цепи с союзниками.",
		es = "Aumenta la salud máxima de las unidades con <color=highlight>encadenamiento</color>. Afecta tanto a la salud base como a los aumentos de salud.",
		fr = "Augmente les PV max. des unités <color=highlight>enchaînées</color>, multipliant les PV de base et les ajouts de PV fixes.",
		ja = "<color=highlight>束縛</color>状態のユニットの最大HPが、 基礎HPとHPの固定増加分を足した値と掛けて増加する。 ",
		ko = "<color=highlight>구속</color> 상태인 유닛의 최대 체력이 증가하며, 증가량은 기본 체력 및 고정 체력 증가폭을 곱해서 적용됩니다.",
		pl = "Zwiększa maks. zdrowie <color=highlight>skutych</color> jednostek, mnożąc bazowe zdrowie i dodaną wartość.",
		ptBR = "Aumenta a saúde máxima das unidades <color=highlight>Acorrentadas</color>, multiplicando a saúde base mais as adições de saúde fixas.",
		zhCN = "提高<color=highlight>束缚</color>单位的最大生命值。 计算方法是成倍增加基础生命值和固定生命加值。 "
	},
	stat_name_chained_attack_rate_multiplier = {
		de = "Gekettet Angriffsrate-Multiplikator",
		en = "Множитель скорости атаки скованных юнитов",
		es = "Multiplicador de frecuencia de ataque de encadenamiento",
		fr = "Multiplicateur de vitesse d’attaque (unités enchaînées)",
		ja = "束縛状態での攻撃速度倍率",
		ko = "구속 공격 속도 배율",
		pl = "Mnożnik prędkości ataku skutych",
		ptBR = "Multiplicador de frequência de ataque do Acorrentado",
		zhCN = "束缚单位攻击速度加成"
	},
	stat_description_chained_attack_rate_multiplier = {
		de = "Reduziert die Zeit zwischen Angriffen und anderen Aktionen für <color=highlight>Gekettete</color> Einheiten.",
		en = "Сокращает время между атаками и другими действиями у <color=highlight>Скованных</color> юнитов.",
		es = "Reduce el tiempo que pasa entre ataques y otras acciones de las unidades con <color=highlight>encadenamiento</color>.",
		fr = "Raccourcit le délai séparant les attaques et les autres actions des unités <color=highlight>enchaînées</color>.",
		ja = "<color=highlight>束縛</color>状態のユニットが攻撃などの行動を行う間隔が減少する。 ",
		ko = "<color=highlight>구속</color> 상태의 유닛이 공격 및 다른 행동을 수행하는 데에 걸리는 시간이 감소합니다.",
		pl = "Skraca czas między atakami i innymi akcjami <color=highlight>skutych</color> jednostek.",
		ptBR = "Reduz o tempo gasto entre os ataques e outras ações para as unidades <color=highlight>Acorrentadas</color>.",
		zhCN = "缩短<color=highlight>束缚</color>单位的攻击和其他操作的间隔时间。 "
	},
	stat_name_chained_crit_chance_multiplier = {
		de = "Gekettete Krit. Chance <img=damage_icon:icon_crit,icon_size/> (skalierend)",
		en = "Множитель шанса крита <img=damage_icon:icon_crit,icon_size/> у скованных юнитов",
		es = "Aumento de probabilidad de crítico con encadenamiento <img=damage_icon:icon_crit,icon_size/>",
		fr = "Augmentation proportionnelle de la probabilité de coup critique <img=damage_icon:icon_crit,icon_size/> (unités enchaînées)",
		ja = "束縛状態でのクリティカル率<img=damage_icon:icon_crit,icon_size/>調整",
		ko = "구속 치명 확률 <img=damage_icon:icon_crit,icon_size/> 증감치 조정",
		pl = "Skalowanie się szansy na cios kryt. <img=damage_icon:icon_crit,icon_size/> skutych jednostek",
		ptBR = "Escala de chance crítica <img=damage_icon:icon_crit,icon_size/> de Acorrentado",
		zhCN = "束缚单位暴击率 <img=damage_icon:icon_crit,icon_size/> 增幅"
	},
	stat_description_chained_crit_chance_multiplier = {
		de = "Erhöht die Krit. Chance einer <color=highlight>Geketteten</color> Einheit, indem der Basiswert und alle festen Boni multipliziert werden.",
		en = "Увеличивает общий шанс крита <color=highlight>Скованного</color> юнита, умножая базовый шанс крита и все плоские бонусы.",
		es = "Aumenta la probabilidad de crítico total de una unidad con <color=highlight>encadenamiento</color> multiplicando su probabilidad base y sus bonificaciones determinadas.",
		fr = "Augmente la probabilité totale d’une unité <color=highlight>enchaînée</color> de porter un coup critique en multipliant la probabilité de base par les bonus fixes.",
		ja = "<color=highlight>束縛</color>状態のユニットの合計クリティカル率が、 ユニットの基礎クリティカル率と固定増加分を足した値と掛けて増加する。 ",
		ko = "<color=highlight>구속</color> 상태인 유닛의 기본 치명 확률과 고정 보너스를 곱한 수치만큼 전체 치명 확률이 증가합니다.",
		pl = "Zwiększa całkowitą szansę na cios krytyczny <color=highlight>skutej</color> jednostki, mnożąc bazową szansę przez wszelkie stałe bonusy.",
		ptBR = "Aumenta a chance crítica total da unidade <color=highlight>Acorrentada</color>, multiplicando a chance base por qualquer bônus fixo.",
		zhCN = "提高<color=highlight>束缚</color>单位的总暴击率。 计算方法是成倍增加基础暴击率与暴击率固定值。 "
	},
	stat_name_chained_armor_multiplier = {
		de = "Geketteter Rüstungsmultiplikator",
		en = "Множитель брони скованных юнитов",
		es = "Multiplicador de armadura con encadenamiento",
		fr = "Multiplicateur d’armure (unités enchaînées)",
		ja = "束縛状態でのアーマー倍率",
		ko = "구속 방어력 배율",
		pl = "Mnożnik pancerza skutych",
		ptBR = "Multiplicador de armadura do Acorrentado",
		zhCN = "束缚单位护甲加成"
	},
	stat_description_chained_armor_multiplier = {
		de = "%-Erhöhung des Rüstungsbasiswerts und fester Rüstungserhöhungen für <color=highlight>Gekettete</color> Einheiten.",
		en = "% прибавка к базовой броне и плоским бонусам брони у <color=highlight>Скованных</color> юнитов.",
		es = "Aumenta un porcentaje de la armadura base y también de los aumentos de armadura de las unidades con <color=highlight>encadenamiento</color>.",
		fr = "Augmentation (en %) de la valeur d’armure de base et augmentations fixes de l’armure des unités <color=highlight>enchaînées</color>.",
		ja = "<color=highlight>束縛</color>状態のユニットの基礎アーマーとアーマーの固定増加分を一定パーセント増加する。 ",
		ko = "<color=highlight>구속</color> 상태인 유닛의 기본 방어력과 방어력의 고정 증가량이 일정 % 증가합니다.",
		pl = "% więcej bazowej i dodanej wartości pancerza <color=highlight>skutych</color> jednostek.",
		ptBR = "% que aumenta a armadura base e o aumento fixo da armadura para as unidades <color=highlight>Acorrentadas</color>.",
		zhCN = "按百分比提高<color=highlight>束缚</color>单位的基础护甲和固定护甲加值。 "
	},
	stat_name_chained_heal_per_second = {
		de = "Gekettete Gesundheitsregeneration pro Sekunde",
		en = "Восстановление здоровья скованных юнитов в секунду",
		es = "Regeneración de salud por segundo con encadenamiento",
		fr = "Régénération de PV par seconde (unités enchaînées)",
		ja = "束縛状態でのHP自動回復（毎秒）",
		ko = "구속 상태에서 매초마다 체력 회복",
		pl = "Odzyskiwanie zdrowia skutych na sekundę",
		ptBR = "Regeneração de saúde por segundo do Acorrentado",
		zhCN = "束缚单位每秒恢复生命值"
	},
	stat_description_chained_heal_per_second = {
		de = "% der max. regenerierten Gesundheit von <color=highlight>Geketteten</color> Einheiten pro Sekunde.",
		en = "% от максимального здоровья, которое <color=highlight>Скованные</color> юниты восстанавливают каждую секунду.",
		es = "El porcentaje de salud máxima regenerada cada segundo por unidades con <color=highlight>encadenamiento</color>.",
		fr = "% du maximum de PV régénérés par les unités <color=highlight>enchaînées</color> chaque seconde.",
		ja = "<color=highlight>束縛</color>状態のユニットが毎秒自動回復する、 最大HPの割合。 ",
		ko = "<color=highlight>구속</color> 상태의 유닛은 매초마다 최대 체력의 일정 %만큼을 회복합니다.",
		pl = "% maks. zdrowia odzyskiwanego co sekundę przez <color=highlight>skute</color> jednostki.",
		ptBR = "% da saúde máxima regenerada pelas unidades <color=highlight>Acorrentadas</color> a cada segundo.",
		zhCN = "<color=highlight>束缚</color>单位每秒恢复的最大生命值百分比。 "
	},
	stat_name_chained_lose_health = {
		de = "<color=highlight>Gekettete</color> Einheiten <color=bad_red>verlieren 1 %</color> ihrer max. Gesundheit pro Sekunde.",
		en = "<color=highlight>Скованные</color> юниты <color=bad_red>теряют 1%</color> своего максимального здоровья каждую секунду.",
		es = "Las unidades con <color=highlight>encadenamiento</color> <color=bad_red>pierden un 1 %</color> de su salud máxima cada segundo.",
		fr = "Chaque seconde, les unités <color=highlight>enchaînées</color> <color=bad_red>perdent 1 %</color> de leur maximum de PV.",
		ja = "<color=highlight>束縛</color>状態のユニットが、 毎秒最大HPの<color=bad_red>1%を失う</color>。 ",
		ko = "<color=highlight>구속</color> 상태의 유닛은 매초마다 최대 체력의 <color=bad_red>1%를 잃습니다</color>.",
		pl = "<color=highlight>Skute</color> jednostki co sekundę <color=bad_red>tracą 1%</color> swojego maks. zdrowia.",
		ptBR = "As unidades <color=highlight>Acorrentadas</color> <color=bad_red>perdem 1%</color> de sua saúde máxima a cada segundo.",
		zhCN = "<color=highlight>束缚</color>单位每秒失去<color=bad_red>最大生命值的1%</color>。 "
	},
	stat_name_chained_explode_on_death = {
		de = "<color=highlight>Gekettete</color> Einheiten explodieren beim Tod und verursachen 25 % ihrer max. Gesundheit als <color=highlight>Flächen</color> <img=unit_icons:tag_aoe,icon_size/>-Schaden.",
		en = "<color=highlight>Скованные</color> юниты взрываются при смерти, нанося 25% от максимального здоровья в виде <color=highlight>урона по площади</color> <img=unit_icons:tag_aoe,icon_size/>.",
		es = "Las unidades con <color=highlight>encadenamiento</color> explotan al morir e infligen un 25 % de su salud máxima como <color=highlight>daño de área</color> <img=unit_icons:tag_aoe,icon_size/>.",
		fr = "Les unités <color=highlight>enchaînées</color> explosent lorsqu’elles meurent, infligeant 25 % de leur maximum de PV sous forme de dégâts de <color=highlight>zone d’effet</color> <img=unit_icons:tag_aoe,icon_size/>.",
		ja = "<color=highlight>束縛</color>状態のユニットが死亡時に爆発し、 最大HPの25%を<color=highlight>範囲</color> <img=unit_icons:tag_aoe,icon_size/>ダメージとして与える。 ",
		ko = "<color=highlight>구속</color> 상태의 유닛은 사망 시 폭발합니다. 최대 체력의 25%에 달하는 <color=highlight>범위</color> <img=unit_icons:tag_aoe,icon_size/> 대미지를 줍니다.",
		pl = "<color=highlight>Skute</color> jednostki wybuchają, gdy giną, zadając 25% swojego maks. zdrowia jako obrażenia <color=highlight>obszarowe</color> <img=unit_icons:tag_aoe,icon_size/>",
		ptBR = "As unidades <color=highlight>Acorrentadas</color> explodem ao morrerem, causando 25% de sua saúde máxima como dano na <color=highlight>Área de Efeito</color> <img=unit_icons:tag_aoe,icon_size/>.",
		zhCN = "<color=highlight>束缚</color>单位在死亡时爆炸， 造成最大生命值25%的<color=highlight>范围</color> <img=unit_icons:tag_aoe,icon_size/> 伤害。 "
	},
	stat_name_player_ability_cooldown_per_hit = {
		de = "Aktive Fähigkeit Abklingzeit bei Treffer auf Spieler (Sekunden)",
		en = "Перезарядка активной способности при ударе по игроку (сек.)",
		es = "Recarga de habilidad activa al golpear a jugador (en segundos)",
		fr = "Délai de recharge de la capacité active lorsque le joueur est touché (en secondes)",
		ja = "被命中時のアクティブアビリティのクールダウン（秒）",
		ko = "플레이어 피격 시 액티브 스킬 쿨 다운 (초)",
		pl = "Czas odnowienia aktywnej umiejętności przy trafieniu gracza (w sekundach)",
		ptBR = "Tempo de recarga da habilidade ativa quando o jogador é atingido (segundos)",
		zhCN = "玩家被命中时的主动技能冷却时间（秒）"
	},
	stat_description_player_ability_cooldown_per_hit = {
		de = "Die Abklingzeit der Aktiven Fähigkeit wird jedes Mal bei einem Treffer am Spieler um eine Anzahl an Sekunden verringert.",
		en = "Каждый раз, когда игрок получает удар, перезарядка его активной способности сокращается на указанное число секунд.",
		es = "La recarga de la habilidad activa del jugador se reduce (en segundos) cada vez que sufre un golpe.",
		fr = "Le temps de recharge de la capacité active du joueur est réduit de quelques secondes à chaque fois que celui-ci est touché.",
		ja = "プレイヤーが攻撃を受けるたびに、 アクティブアビリティのクールダウンが数秒減少する。 ",
		ko = "플레이어가 피격당할 때마다 액티브 스킬의 쿨 다운이 감소합니다.",
		pl = "Czas odnowienia aktywnej umiejętności gracza jest skrócony o kilka sekund za każdym razem, gdy gracz zostanie trafiony.",
		ptBR = "O tempo de recarga da habilidade ativa do jogador é reduzido por um certo número de segundos a cada vez que o jogador é atingido.",
		zhCN = "玩家被命中时， 玩家的主动技能冷却时间缩短的时长。 "
	},
	stat_name_deal_chilled_on_hit = {
		de = "Nahkampf <img=unit_icons:tag_melee,icon_size/>-Einheiten fügen <color=highlight>bei Treffern</color> <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/> zu. Dieser Effekt kann einmal alle 0,25 Sekunden auftreten.",
		en = "Юниты <img=unit_icons:tag_melee,icon_size/> Ближнего боя накладывают <color=cold>Озноб</color> <img=stack_icons:chilled,icon_size/> <color=highlight>при попадании</color>. Этот эффект может срабатывать раз в 0,25 секунды.",
		es = "Las unidades cuerpo a cuerpo <img=unit_icons:tag_melee,icon_size/> infligen <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> <color=highlight>al golpear</color>. Este efecto puede ocurrir una vez cada 0,25 s.",
		fr = "Les unités de type Corps-à-corps <img=unit_icons:tag_melee,icon_size/> appliquent <color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/> <color=highlight>à l’impact</color>. Cet effet ne peut se produire qu’une fois toutes les 0,25 s.",
		ja = "<color=highlight>命中時</color>、 近接<img=unit_icons:tag_melee,icon_size/>ユニットが<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を与える。 この効果は0.25秒に1回発生する。 ",
		ko = "근접 공격 <img=unit_icons:tag_melee,icon_size/> 유닛들은 <color=highlight>공격 시</color> <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 대미지를 줍니다. 이 효과는 0.25초당 1회 발동합니다.",
		pl = "Jednostki walczące wręcz <img=unit_icons:tag_melee,icon_size/> zadają <color=cold>wychłodzenie</color> <img=stack_icons:chilled,icon_size/> <color=highlight>przy trafieniu</color>. Może się to wydarzyć raz na 0,25 s.",
		ptBR = "As unidades corpo a corpo <img=unit_icons:tag_melee,icon_size/> aplicam a condição <color=cold>Refrigerado</color> <img=stack_icons:chilled,icon_size/> <color=highlight>ao atingirem</color>. Este efeito só pode acontecer uma vez a cada 0.25 segundo.",
		zhCN = "近战 <img=unit_icons:tag_melee,icon_size/> 单位<color=highlight>命中时</color>对敌人施加<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 该效果每0.25秒触发一次。 "
	},
	stat_name_frozen_units_tick_chilled = {
		de = "Jede Sekunde verteilen <color=cold>Erfrorene</color> <img=stack_icons:frozen,icon_size/> Einheiten <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/> bei allen Einheiten in der Nähe.",
		en = "Каждую секунду юниты под <color=cold>Заморозкой</color> <img=stack_icons:frozen,icon_size/> распространяют <color=cold>Озноб</color> <img=stack_icons:chilled,icon_size/> на всех ближайших юнитов.",
		es = "Cada segundo, las unidades que sufren <color=cold>congelación</color> <img=stack_icons:frozen,icon_size/> contagian <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> a todas las unidades cercanas.",
		fr = "Chaque seconde, les unités <color=cold>gelées</color> <img=stack_icons:frozen,icon_size/> propagent <color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/> à toutes les unités proches.",
		ja = "毎秒、 <color=cold>凍結</color> <img=stack_icons:frozen,icon_size/>中のユニットが近くのユニット全員に<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を蔓延させる。 ",
		ko = "매초마다, <color=cold>빙결</color> <img=stack_icons:frozen,icon_size/> 상태의 유닛들은 근처의 모든 유닛에게 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/>를 퍼뜨립니다.",
		pl = "Co sekundę jednostki z efektem <color=cold>zamarznięcie</color> <img=stack_icons:frozen,icon_size/> dają <color=cold>wychłodzenie</color> <img=stack_icons:chilled,icon_size/> wszystkim pobliskim jednostkom.",
		ptBR = "A cada segundo, as unidades <color=cold>Congeladas</color> <img=stack_icons:frozen,icon_size/> espalham a condição <color=cold>Refrigerada</color> <img=stack_icons:chilled,icon_size/> para todas as unidades nas proximidades.",
		zhCN = "<color=cold>霜冻</color> <img=stack_icons:frozen,icon_size/> 状态的单位每秒向附近所有单位施加<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	stat_name_frozen_units_chill_all_nearby = {
		de = "Wenn ein Gegner <color=cold>Erfroren</color> <img=stack_icons:frozen,icon_size/> erhält, erhalten alle anderen nahen Gegner 3 Stapel <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/>.",
		en = "Когда враг получает <color=cold>Заморозку</color> <img=stack_icons:frozen,icon_size/>, все остальные ближайшие враги получают 3 эффекта <color=cold>Озноба</color> <img=stack_icons:chilled,icon_size/>.",
		es = "Cuando un enemigo sufre <color=cold>congelación</color> <img=stack_icons:frozen,icon_size/>, todos los enemigos cercanos obtienen 3 acumulaciones de <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/>.",
		fr = "Lorsqu’un ennemi est <color=cold>gelé</color> <img=stack_icons:frozen,icon_size/>, tous les autres ennemis proches obtiennent 3 cumuls d’<color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/>.",
		ja = "敵が<color=cold>凍結</color> <img=stack_icons:frozen,icon_size/>を獲得すると、 近くの他の敵全員が<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を3スタック獲得する。 ",
		ko = "적이 <color=cold>빙결</color> <img=stack_icons:frozen,icon_size/> 상태에 빠지면, 주변의 다른 모든 적들에게 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 3 스택이 쌓입니다.",
		pl = "Gdy wróg otrzymuje efekt <color=cold>zamarznięcie</color> <img=stack_icons:frozen,icon_size/>, wszyscy pobliscy wrogowie zyskują 3 punkty efektu <color=cold>wychłodzenie</color> <img=stack_icons:chilled,icon_size/>.",
		ptBR = "Quando um inimigo recebe a condição <color=cold>Congelado</color> <img=stack_icons:frozen,icon_size/>, todos os outros inimigos nas proximidades recebem 3 pontos acumulados da condição <color=cold>Refrigerado</color> <img=stack_icons:chilled,icon_size/>.",
		zhCN = "敌人获得<color=cold>霜冻</color> <img=stack_icons:frozen,icon_size/> 状态后， 附近其他敌方单位均获得3层<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	stat_name_friendly_death_chills = {
		de = "Wenn eine verbündete Einheit stirbt, erhalten alle gegnerischen Einheiten in der Nähe 3 Stapel <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/>. Dieser Effekt kann einmal pro Sekunde auftreten.",
		en = "Когда союзный юнит умирает, все ближайшие враги получают 3 эффекта <color=cold>Озноба</color> <img=stack_icons:chilled,icon_size/>. Этот эффект может срабатывать раз в секунду.",
		es = "Cuando una unidad aliada muere, todos los enemigos cercanos obtienen 3 acumulaciones de <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/>. Este efecto solo puede ocurrir una vez por segundo.",
		fr = "Lorsqu’une unité alliée meurt, toutes les unités ennemies proches obtiennent 3 cumuls d’<color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/>. Cet effet ne peut se produire qu’une fois par seconde.",
		ja = "味方ユニットが死亡すると、 近くの敵ユニット全員が<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を3スタック獲得する。 この効果は1秒に1回発生する。 ",
		ko = "아군 유닛이 사망 시, 근처의 모든 적 유닛들에게 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 3스택이 쌓입니다. 이 효과는 초당 1회 발동합니다.",
		pl = "Gdy sojusznicza jednostka ginie, wszyscy pobliscy wrogowie otrzymują 3 punkty efektu <color=cold>wychłodzenie</color> <img=stack_icons:chilled,icon_size/>. Może to się wydarzyć raz na sekundę.",
		ptBR = "Quando uma unidade aliada morre, todas as unidades inimigas nas proximidades recebem 3 pontos acumulados de <color=cold>Refrigerado</color> <img=stack_icons:chilled,icon_size/>. Este efeito pode ocorrer uma vez por segundo.",
		zhCN = "友方单位死亡时， 附近敌方单位均获得3层<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 该效果每秒最多触发一次。 "
	},
	stat_name_hail_shards = {
		de = "Beim Tod eines Gegners wird jeder dritte Stapel <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/> in einen <color=highlight>Hagelsplitter</color> umgewandelt, der Gegner in der Nähe anvisiert und bei einem Treffer einen Stapel <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/> zufügt.",
		en = "Когда враг убит, каждый третий эффект <color=cold>Озноба</color> <img=stack_icons:chilled,icon_size/> превращается в <color=highlight>осколок града</color>, который наводится на ближайших врагов и при попадании накладывает один эффект <color=cold>Озноба</color> <img=stack_icons:chilled,icon_size/>.",
		es = "Al matar a un enemigo, cada tercera acumulación de <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> se convierte en un <color=highlight>fragmento de granizo</color> que marca como objetivo a enemigos cercanos e inflige una acumulación de <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> al golpear.",
		fr = "Lorsqu’un ennemi est tué, chaque troisième cumul d’<color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/> est converti en un <color=highlight>éclat de grêle</color> qui cible les ennemis proches et applique 1 cumul d’<color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/> à l’impact.",
		ja = "敵が倒されると、 <color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>の3スタックごとに1つが<color=highlight>あられの欠片</color>に変換され、 近くの敵を狙って飛び、 命中時に<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を1スタック与える。 ",
		ko = "적 처치 시, 매 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 3개 스택이 <color=highlight>해일 조각</color>으로 전환됩니다. 해일 조각은 근처의 적들을 공격해 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 대미지를 줍니다.",
		pl = "Gdy wróg zostaje zabity, co trzeci punkt <color=cold>wychłodzenia</color> <img=stack_icons:chilled,icon_size/> zamienia się w <color=highlight>okruch gradu</color>, który namierza pobliskich wrogów i przy trafieniu zadaje 1 punkt <color=cold>wychłodzenia</color> <img=stack_icons:chilled,icon_size/>.",
		ptBR = "Quando um inimigo for abatido, a cada terceiro ponto acumulado de <color=cold>Refrigerado</color> <img=stack_icons:chilled,icon_size/>, um é convertido em um <color=highlight>estilhaço de granizo</color> que mira em inimigos nas proximidades e aplica 1 acúmulo de <color=cold>Refrigerado</color> <img=stack_icons:chilled,icon_size/> ao atingir.",
		zhCN = "敌人被击杀时， 其拥有的<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态每3层转化为1片<color=highlight>冰雹碎片</color>， 锁定附近敌人， 并在命中时施加1层<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	stat_name_malthusian_charts = {
		de = "<color=highlight>Wiedererweckungs</color>-Zeiten skalieren kontinuierlich mit der Warteschlangengröße. Wartet keine Einheit auf Wiedererweckung, läuft eine Wiedererweckung <color=bad_red>20 % langsamer</color>. Füllt sich die Warteschlange, ist die Wiedererweckungszeit bis zu <color=good_green>40 % schneller</color>.",
		en = "Время <color=highlight>возрождения</color> плавно меняется в зависимости от размера очереди. Когда никто не ждёт возвращения, возрождение идёт <color=bad_red>на 20% медленнее</color>. По мере заполнения очереди время возрождения ускоряется вплоть до <color=good_green>40% быстрее</color>.",
		es = "Las veces de <color=highlight>reaparición</color> aumentan sin parar con el tamaño de la cola. Cuando no hay unidades esperando a reaparecer, las reapariciones se generan un <color=bad_red>20 % más despacio</color>. A medida que la cola se llena, las reapariciones van acelerándose y se generan hasta un <color=good_green>40 % más deprisa</color>.",
		fr = "Les temps de <color=highlight>réapparition</color> évoluent de façon continue en fonction de la taille de la file. S’il n’y a aucune unité en attente, la progression des réapparitions est <color=bad_red>20 % plus lente</color>. À mesure que la file se remplit, le temps de réapparition peut être <color=good_green>accéléré de jusqu’à 40 %</color>.",
		ja = "<color=highlight>リスポーン</color>時間はキューの規模に応じて連続的に変化する。 待機中のユニットがいなければ、 リスポーンの進行は<color=bad_red>20%遅く</color>なり、 キューが埋まるほど最大<color=good_green>40%速く</color>なる。 ",
		ko = "<color=highlight>부활</color> 시간은 대기열의 크기에 따라 지속적으로 조정됩니다. 부활 대기중인 유닛이 없으면, 부활 발동이 <color=bad_red>20% 느려집니다</color>. 대기열이 가득 차면, 부활 발동이 <color=good_green>40%까지 빨라집니다</color>.",
		pl = "Czas <color=highlight>odradzania się</color> skaluje się wraz z rozmiarem kolejki odradzania. Gdy żadna jednostka nie czeka na wskrzeszenie, tempo odradzania się jest <color=bad_red>o 20% wolniejsze</color>. Gdy kolejka się wydłuża, tempo może być nawet <color=good_green>o 40% szybsze</color>.",
		ptBR = "Os tempos de <color=highlight>renascimento</color> escalam continuamente com o tamanho da fila. Quando não há unidades aguardando para serem revividas, o avanço do renascimento fica <color=bad_red>20% mais lento</color>. Conforme a fila enche, o avanço pode chegar a <color=good_green>40% mais rápido</color>.",
		zhCN = "<color=highlight>复活</color>事件会随着复活队列规模而持续变化。 若没有单位等待复活， 则复活速度<color=bad_red>减慢20%</color>。 随着队伍规模扩大， 复活速度<color=good_green>加快40%</color>。 "
	},
	stat_name_concentration = {
		de = "Wenn der Spielercharakter stillsteht, beschleunigen sich die <color=highlight>Wiedererweckungs</color>-Zeiten um bis zu <color=good_green>25 %</color> nach 3 Sekunden.",
		en = "Если игрок стоит на месте, время <color=highlight>возрождения</color> ускоряется и через 3 секунды становится <color=good_green>на 25% быстрее</color>.",
		es = "Las veces de <color=highlight>reaparición</color> se aceleran cuando el jugador se queda inmóvil (hasta un <color=good_green>25 % más deprisa</color> después de 3 segundos).",
		fr = "Quand le joueur reste immobile, les temps de <color=highlight>réapparition</color> s’accélèrent, jusqu’à devenir <color=good_green>25 % plus rapides</color> après 3 secondes.",
		ja = "プレイヤーが静止すると<color=highlight>リスポーン</color>時間が加速し、 3秒後に最大<color=good_green>25%速く</color>なる。 ",
		ko = "플레이어가 정지해 있다면, <color=highlight>부활</color> 시간이 빨라집니다. 3초후 최대 <color=good_green>25%까지 빨라집니다</color>.",
		pl = "Gdy gracz stoi w miejscu, czas <color=highlight>odradzania się</color> zostaje skrócony, przyspieszając <color=good_green>o 25%</color> po 3 sekundach.",
		ptBR = "Quando o jogador ficar parado, o tempo de <color=highlight>renascimento</color> acelera, chegando até a <color=good_green>25% mais rápido</color> após 3 segundos.",
		zhCN = "玩家静止不动时， <color=highlight>复活</color>速度加快， 在站定3秒后最多<color=good_green>加快25%</color>。 "
	},
	stat_name_clerics_gain_frenzy_on_friendly_death = {
		de = "Wenn eine verbündete Einheit stirbt, erhalten alle <color=highlight>Kleriker</color> 3 Stapel Raserei <img=stack_icons:frenzy,icon_size/> und Präzise <img=stack_icons:incisive,icon_size/>.",
		en = "Когда союзный юнит умирает, все <color=highlight>Клирики</color> получают 3 эффекта Ярости <img=stack_icons:frenzy,icon_size/> и Точности <img=stack_icons:incisive,icon_size/>.",
		es = "Cuando una unidad aliada muere, todos los <color=highlight>clérigos</color> obtienen 3 acumulaciones de frenesí <img=stack_icons:frenzy,icon_size/> y de incisión <img=stack_icons:incisive,icon_size/>.",
		fr = "Lorsqu’une unité alliée meurt, tous les <color=highlight>Clercs</color> obtiennent 3 cumuls de Frénésie <img=stack_icons:frenzy,icon_size/> et Incisif <img=stack_icons:incisive,icon_size/>.",
		ja = "味方ユニットが死亡すると、 すべての<color=highlight>聖職者</color>が狂乱<img=stack_icons:frenzy,icon_size/>と鋭敏<img=stack_icons:incisive,icon_size/>を3スタック獲得する。 ",
		ko = "아군 유닛이 사망시, 모든 <color=highlight>성직자</color> 유닛들은 광란 <img=stack_icons:frenzy,icon_size/> 과 예리 <img=stack_icons:incisive,icon_size/> 스택 3개를 획득합니다.",
		pl = "Gdy sojusznicza jednostka ginie, wszyscy <color=highlight>Klerycy</color> zyskują 3 punkty efektów szał <img=stack_icons:frenzy,icon_size/> i celność <img=stack_icons:incisive,icon_size/>.",
		ptBR = "Quando uma unidade aliada morrer, todos os <color=highlight>Clérigos</color> ganham 3 pontos acumulados de Frenesi <img=stack_icons:frenzy,icon_size/> e Incisivo <img=stack_icons:incisive,icon_size/>.",
		zhCN = "友方单位死亡时， 所有<color=highlight>祭司</color>均获得3层狂乱 <img=stack_icons:frenzy,icon_size/> 状态 和洞察 <img=stack_icons:incisive,icon_size/> 状态。 "
	},
	stat_name_gain_revenance_low_health = {
		de = "Einheiten erhalten einen Stapel <color=highlight>Wiedergänger</color> <img=stack_icons:revenance,icon_size/> pro Sekunde, die ihre <color=bad_red>Gesundheit unter 20 % </color> liegt.",
		en = "Юниты получают один эффект <color=highlight>Возвращения</color> <img=stack_icons:revenance,icon_size/> за каждую секунду, проведённую <color=bad_red>ниже 20% здоровья</color>.",
		es = "Las unidades obtienen 1 acumulación de <color=highlight>resurgimiento</color> <img=stack_icons:revenance,icon_size/> por cada segundo que pasan con <color=bad_red>menos del 20 % de salud</color>.",
		fr = "Les unités gagnent un cumul de <color=highlight>Zèle</color> <img=stack_icons:revenance,icon_size/> pour chaque seconde passée avec <color=bad_red>moins de 20 % de PV</color>.",
		ja = "<color=bad_red>HPが20%未満</color>の状態で1秒経つごとに、 ユニットが<color=highlight>復活</color> <img=stack_icons:revenance,icon_size/>を1スタック獲得する。 ",
		ko = "유닛의 <color=bad_red>체력이 20% 미만이 되면</color> 1초마다 <color=highlight>망령</color> <img=stack_icons:revenance,icon_size/> 스택 1개를 획득합니다.",
		pl = "Jednostki zyskują 1 punkt efektu <color=highlight>oddanie</color> <img=stack_icons:revenance,icon_size/> za każdą sekundę, gdy mają <color=bad_red>mniej niż 20% zdrowia</color>.",
		ptBR = "As unidades ganham um ponto acumulado de <color=highlight>Ressurgimento</color> <img=stack_icons:revenance,icon_size/> a cada segundo passado <color=bad_red>abaixo de 20% de saúde</color>.",
		zhCN = "单位<color=bad_red>生命值低于20%时</color>， 每秒获得1层<color=highlight>不眠</color> <img=stack_icons:revenance,icon_size/> 状态。 "
	},
	stat_name_cleave = {
		de = "Spalten",
		en = "Рассечение",
		es = "Surco",
		fr = "Coup circulaire",
		ja = "薙ぎ払い",
		ko = "가르기",
		pl = "Sieknięcie",
		ptBR = "Corte",
		zhCN = "顺劈"
	},
	stat_description_cleave = {
		de = "<color=highlight>Flächenangriff</color> <img=unit_icons:tag_aoe,icon_size/>, der 25 % des Basisschadens der Einheit verursacht.",
		en = "<color=highlight>Атака по площади</color> <img=unit_icons:tag_aoe,icon_size/>, наносящая 25% от базового урона юнита.",
		es = "Es un ataque con <color=highlight>área de efecto</color> <img=unit_icons:tag_aoe,icon_size/> que inflige un 25 % del daño base de la unidad.",
		fr = "Attaque à <color=highlight>effet de zone</color> <img=unit_icons:tag_aoe,icon_size/> infligeant 25 % des dégâts de base de l’unité.",
		ja = "ユニットの基礎ダメージの25%を与える、 <color=highlight>範囲攻撃</color> <img=unit_icons:tag_aoe,icon_size/>。 ",
		ko = "유닛의 기본 공격력의 25%에 달하는 <color=highlight>범위 대미지</color> <img=unit_icons:tag_aoe,icon_size/> 를 줍니다..",
		pl = "Atak obszarowy <img=unit_icons:tag_aoe,icon_size/> zadający 25% bazowych obrażeń jednostki.",
		ptBR = "É o ataque na <color=highlight>Área de Efeito</color> <img=unit_icons:tag_aoe,icon_size/> que causará 25% do dano base da unidade.",
		zhCN = "<color=highlight>范围</color> <img=unit_icons:tag_aoe,icon_size/> 攻击， 伤害量是该单位基础伤害的25%。 "
	},
	stat_name_destructible_rats = {
		de = "Beim Zertrümmern eines <color=highlight>zerstörbaren Objekts</color> besteht eine 30%ige Chance, dass eine verbündete <color=highlight>Knochenratte</color> erscheint.",
		en = "При разрушении <color=highlight>разрушаемого объекта</color> есть 30% шанс призвать союзную <color=highlight>Костяную крысу</color>.",
		es = "Cuando se rompe un <color=highlight>destruible</color>, hay un 30 % de probabilidad de que se genere una <color=highlight>rata de hueso</color> aliada.",
		fr = "Détruire un <color=highlight>élément destructible</color> accorde 30 % de probabilité de faire apparaître un <color=highlight>rat d’ossements</color> allié.",
		ja = "<color=highlight>破壊可能</color>なオブジェクトを壊すと、 30%の確率で味方の<color=highlight>骨ネズミ</color>が出現する。 ",
		ko = "파괴 가능한 <color=highlight>물체</color>를 부수면 30% 확률로 아군 <color=highlight>해골 쥐</color>가 소환됩니다.",
		pl = "Gdy niszczysz coś, co <color=highlight>można zniszczyć</color> masz 30% szans, że pojawi się <color=highlight>kościany szczur</color>.",
		ptBR = "Ao quebrar um <color=highlight>destrutível</color>, existe 30% de chance de um <color=highlight>Rato Esquelético</color> aparecer.",
		zhCN = "破坏<color=highlight>可破坏物</color>时， 有30%的几率制造一只友方<color=highlight>骨鼠</color>。 "
	},
	stat_name_thorns_low_health_double_damage = {
		de = "Wenn Einheiten unter 25 % Leben haben, verursachen sie doppelten Schaden durch <color=highlight>Dornen</color> <img=stack_icons:thorns,icon_size/>.",
		en = "Пока у юнитов меньше 25% здоровья, они наносят двойной урон от <color=highlight>Шипов</color> <img=stack_icons:thorns,icon_size/>.",
		es = "Cuando les queda menos del 25 % de salud, las unidades infligen el doble de daño de <color=highlight>espina</color> <img=stack_icons:thorns,icon_size/>.",
		fr = "Tant qu’elles ont moins de 25 % de leur total de PV, les unités infligent le double de dégâts d’<color=highlight>Épines</color> <img=stack_icons:thorns,icon_size/>.",
		ja = "HPが25%未満の間、 2倍の<color=highlight>トゲ</color> <img=stack_icons:thorns,icon_size/>ダメージを与える。 ",
		ko = "체력이 25% 이하가 되면, 유닛들의 <color=highlight>가시</color> <img=stack_icons:thorns,icon_size/> 대미지가 2배가 됩니다.",
		pl = "Gdy masz mniej niż 25% zdrowia, jednostki zadają dwa razy więcej obrażeń od <color=highlight>kolców</color> <img=stack_icons:thorns,icon_size/>.",
		ptBR = "Enquanto estiverem com 25% de saúde, as unidades causam dano dobrado dos <color=highlight>Espinhos</color> <img=stack_icons:thorns,icon_size/>.",
		zhCN = "生命值低于25%时， 单位的<color=highlight>荆棘</color> <img=stack_icons:thorns,icon_size/> 伤害翻倍。 "
	},
	stat_name_vulture = {
		de = "Verschlinge für eine Chance auf Beute automatisch Leichen in der Nähe.",
		en = "Автоматически пожирает ближайшие трупы, что даёт шанс на дополнительную добычу.",
		es = "Devora automáticamente los cadáveres cercanos para obtener botín adicional.",
		fr = "Dévore automatiquement les cadavres proches avec la probabilité de trouver du butin supplémentaire.",
		ja = "近くの死体を自動的に喰らうことで、 一定確率で追加の戦利品を獲得する。 ",
		ko = "주변의 시체들을 자동으로 먹어 치워 확률적으로 추가 전리품을 획득합니다",
		pl = "Automatycznie pożera pobliskie ciała, co daje szansę na dodatkowe łupy.",
		ptBR = "Devora os cadáveres nas proximidades automaticamente por uma chance adicional de encontrar saques.",
		zhCN = "自动吞噬附近的尸体， 有机会获得额外的战利品。 "
	},
	stat_name_player_ability_cooldown_multiplier = {
		de = "Aktive Fähigkeit Abklingzeit-Multiplikator",
		en = "Множитель перезарядки активной способности",
		es = "Multiplicador de recarga de habilidad activa",
		fr = "Multiplicateur de recharge des capacités actives",
		ja = "アクティブアビリティのクールダウン倍率",
		ko = "액티브 능력 재사용 대기시간 배율",
		pl = "Mnożnik czasu odnowienia aktywnej umiejętności",
		ptBR = "Multiplicador do tempo de recarga da habilidade ativa",
		zhCN = "主动技能冷却频率加成"
	},
	stat_description_player_ability_cooldown_multiplier = {
		de = "Erhöht die Geschwindigkeit, mit der deine <color=highlight>aktive Fähigkeit</color> nach der Nutzung wieder verfügbar ist.",
		en = "Увеличивает скорость, с которой ваша <color=highlight>активная способность</color> снова становится доступной после использования.",
		es = "Aumenta la velocidad a la que vuelve a estar disponible tu <color=highlight>habilidad activa</color> tras usarla.",
		fr = "Augmente la vitesse de récupération de votre <color=highlight>capacité active</color> après utilisation.",
		ja = "<color=highlight>アクティブアビリティ</color>の使用後、 再び使用できるようになるまでの時間が早くなる。 ",
		ko = "<color=highlight>액티브 능력</color> 사용 후 재사용까지의 쿨 타임이 감소합니다.",
		pl = "Zwiększa szybkość, z jaką <color=highlight>aktywna umiejętność</color> staje się ponownie dostępna po użyciu.",
		ptBR = "Aumenta a velocidade com que a sua <color=highlight>habilidade ativa</color> fica disponível após o seu uso.",
		zhCN = "提高使用<color=highlight>主动技能</color>后的冷却频率。 "
	},
	stat_name_player_ability_deal_friendly_stack_all_nearby = {
		de = "Einheiten in der Nähe erhalten Stapel bei aktiver Fähigkeit",
		en = "Ближайшие юниты получают эффект от активной способности",
		es = "Las unidades cercanas obtienen una acumulación de la habilidad activa",
		fr = "Cumuls aux unités proches lors de l’utilisation d’une capacité active",
		ja = "アクティブアビリティ使用時の付近ユニットスタック獲得",
		ko = "주변 유닛이 액티브 능력을 사용할 때 스택을 획득합니다.",
		pl = "Pobliskie jednostki zyskują pkt efektu po aktywnej umiejętności",
		ptBR = "As unidades aliadas recebem um ponto de acúmulo na habilidade ativa",
		zhCN = "附近单位使用主动技能时叠加层数"
	},
	stat_description_player_ability_deal_friendly_stack_all_nearby = {
		de = "Deine <color=highlight>aktive Fähigkeit</color> verleiht verbündeten Einheiten in der Nähe eine bestimmte Anzahl Stapel.",
		en = "Ваша <color=highlight>активная способность</color> накладывает некоторое количество эффектов на ближайших союзных юнитов.",
		es = "Tu <color=highlight>habilidad activa</color> inflige una cantidad de acumulaciones a las unidades aliadas cercanas.",
		fr = "Votre <color=highlight>capacité active</color> applique un certain nombre de cumuls aux unités alliées proches.",
		ja = "<color=highlight>アクティブアビリティ</color>で、 近くの味方ユニットにスタックを一定数与える。 ",
		ko = "플레이어의 <color=highlight>액티브 능력</color>은 주변 아군 유닛에게 스택을 부여합니다.",
		pl = "Twoja <color=highlight>aktywna umiejętność</color> daje punkty efektu pobliskim sojuszniczym jednostkom.",
		ptBR = "A sua <color=highlight>habilidade ativa</color> concede um número de acúmulos às unidades aliadas nas proximidades.",
		zhCN = "你的<color=highlight>主动技能</color>会对附近的友方单位叠加一定层数的状态。 "
	},
	stat_name_player_attack_damage_add = {
		de = "Spielerangriffsschaden",
		en = "Урон атаки игрока",
		es = "Daño de ataque del jugador",
		fr = "Dégâts d’attaque du joueur",
		ja = "プレイヤーの攻撃ダメージ",
		ko = "플레이어 공격 대미지",
		pl = "Obrażenia z ataków gracza",
		ptBR = "Dano de ataque do jogador",
		zhCN = "玩家攻击伤害"
	},
	stat_description_player_attack_damage_multiplier = {
		de = "Fügt den Spielerangriffen einen festen Wert an Schaden hinzu. Dieser Schaden wird von den Schadensmultiplikatoren des Spielers beeinflusst.",
		en = "Добавляет фиксированный урон к атакам игрока. На этот урон влияют множители урона игрока.",
		es = "Añade una cantidad determinada de daño a los ataques del jugador. Esta cantidad se ve afectada por los multiplicadores de daño.",
		fr = "Ajoute des dégâts fixes aux attaques du joueur. Ces dégâts sont affectés par les multiplicateurs de dégâts du joueur.",
		ja = "プレイヤーの攻撃に固定ダメージを追加する。 このダメージはプレイヤーのダメージ倍率の影響を受ける。 ",
		ko = "플레이어의 공격에 고정 대미지를 추가합니다. 이 대미지는 플레이어의 대미지 배율의 영향을 받습니다.",
		pl = "Dodaje stałe obrażenia do ataków gracza. Obrażenia te są modyfikowane przez mnożniki obrażeń gracza.",
		ptBR = "Adiciona dano fixo aos ataques do jogador. Este dano é afetado pelos multiplicadores de dano do jogador.",
		zhCN = "为玩家攻击添加固定伤害加值。 该伤害数值会受到玩家伤害加成的影响。 "
	},
	stat_name_player_attack_damage_multiplier = {
		de = "Spieler-Angriffsschaden-Multiplikator",
		en = "Множитель урона атаки игрока",
		es = "Multiplicador de daño de ataque del jugador",
		fr = "Multiplicateur de dégâts des attaques du joueur",
		ja = "プレイヤーの攻撃ダメージ倍率",
		ko = "플레이어 공격 피해 배율",
		pl = "Mnożnik obrażeń z ataków gracza",
		ptBR = "Multiplicador de dano de ataque do jogador",
		zhCN = "玩家攻击伤害加成"
	},
	stat_description_player_attack_damage_add = {
		de = "Erhöht den vom Spieler verursachten Angriffsschaden; betrifft Basis- und Bonus-Schaden.",
		en = "Увеличивает урон атак игрока, влияя на базовый урон и фиксированные прибавки к урону.",
		es = "Aumenta el daño infligido por los ataques del jugador. Afecta tanto al daño base como a los aumentos de daño.",
		fr = "Augmente les dégâts infligés par les attaques du joueur (affecte les dégâts de base et les bonus fixes).",
		ja = "プレイヤーの攻撃の与ダメージを増加する。 これは基礎ダメージとダメージの固定増加分に影響する。 ",
		ko = "플레이어의 공격 피해량이 증가하며, 기본 피해와 고정 피해 증가량에 영향을 줍니다.",
		pl = "Zwiększa obrażenia zadawane przez ataki gracza, wpływając na obrażenia bazowe i dodaną wartość.",
		ptBR = "Aumenta o dano causado pelos ataques do jogador, afetando o dano base e os aumentos de dano fixos.",
		zhCN = "增幅玩家攻击造成的伤害， 影响基础伤害与固定伤害加值。 "
	},
	stat_name_player_attack_rate_multiplier = {
		de = "Spieler-Angriffsgeschwindigkeit-Multiplikator",
		en = "Множитель скорости атаки игрока",
		es = "Multiplicador de frecuencia de ataque del jugador",
		fr = "Multiplicateur de vitesse d’attaque du joueur",
		ja = "プレイヤーの攻撃速度倍率",
		ko = "플레이어의 공격 속도 배율",
		pl = "Mnożnik prędkości ataku gracza",
		ptBR = "Multiplicador da frequência de ataque do jogador",
		zhCN = "玩家攻击速度加成"
	},
	stat_description_player_attack_rate_multiplier = {
		de = "Reduziert die Zeit zwischen Angriffen des Spielercharakters.",
		en = "Сокращает время между атаками персонажа игрока.",
		es = "Reduce el tiempo que pasa entre ataques del personaje del jugador.",
		fr = "Réduit le délai entre les attaques du personnage joueur.",
		ja = "プレイヤーキャラクターが攻撃を行う間隔が減少する。 ",
		ko = "플레이어 캐릭터의 공격 텀을 줄입니다.",
		pl = "Skraca czas pomiędzy atakami postaci gracza.",
		ptBR = "Reduz o tempo gasto entre os ataques do personagem do jogador.",
		zhCN = "缩短玩家角色的攻击间隔。 "
	},
	stat_name_player_attack_deal_stack_on_hit = {
		de = "Spielerangriff fügt bei Treffer Stapel zu",
		en = "Атаки игрока накладывают эффект при попадании",
		es = "Infligir acumulación al golpear con ataque del jugador",
		fr = "Cumul à l’impact de l’attaque du joueur",
		ja = "命中時のプレイヤーの攻撃スタック付与",
		ko = "플레이어 공격이 적중 시 스택을 쌓습니다.",
		pl = "Atak gracza zadaje punkty efektu przy trafieniu",
		ptBR = "Ataque do jogador aplica ponto de acúmulo ao atingir",
		zhCN = "玩家攻击命中时， 施加叠加状态。 "
	},
	stat_description_player_attack_deal_stack_on_hit = {
		de = "Bei Treffern fügt der Spielerangriff eine bestimmte Anzahl an Stapeln beim Ziel zu.",
		en = "При попадании атаки игрока накладывают на цель некоторое количество эффектов.",
		es = "Al golpear, el ataque del jugador inflige una cantidad de acumulaciones a la unidad objetivo.",
		fr = "À l’impact, les attaques du joueur infligent un certain nombre de cumuls à l’unité ciblée.",
		ja = "命中時、 プレイヤーの攻撃が対象のユニットにスタックを一定数与える。 ",
		ko = "적중 시, 플레이어 공격이 대상 유닛에 여러 개의 스택을 부여합니다.",
		pl = "Przy trafieniu ataki gracza zadają wybranej jednostce określoną liczbę punktów efektu.",
		ptBR = "Ao atingir, os ataques do jogador causam um número de pontos acumulados à unidade alvo.",
		zhCN = "命中时， 玩家攻击对目标单位施加一定数量的叠加状态。 "
	},
	stat_name_player_attack_additional_attack = {
		de = "Spieler greift mehrere Ziele an",
		en = "Атаки игрока бьют по нескольким целям",
		es = "Golpear a varios objetivos con ataque del jugador",
		fr = "Attaques à cibles multiples du joueur",
		ja = "プレイヤーの複数対象攻撃",
		ko = "플레이어의 다중 대상 공격",
		pl = "Ataki gracza trafiają wiele celów",
		ptBR = "Ataques do jogador a vários alvos",
		zhCN = "玩家攻击多个目标"
	},
	stat_description_player_attack_additional_attack = {
		de = "Spielerangriffe erzeugen mehrere Angriffe.",
		en = "Атаки игрока создают несколько ударов.",
		es = "El ataque del jugador golpea varias veces.",
		fr = "Les attaques du joueur génèrent plusieurs frappes.",
		ja = "プレイヤーが攻撃すると、 攻撃が複数回発生する。 ",
		ko = "플레이어의 공격이 여러 개의 공격으로 생성됩니다.",
		pl = "Ataki gracza generują wiele ciosów.",
		ptBR = "Os ataques do jogador geram múltiplos ataques.",
		zhCN = "玩家攻击会进行多次攻击。 "
	},
	stat_name_player_attack_aoe = {
		de = "Spielerangriffe verursachen Flächenschaden",
		en = "Атаки игрока наносят урон по площади.",
		es = "Infligir daño de área con ataque del jugador",
		fr = "Les attaques du joueur infligent des dégâts de zone.",
		ja = "プレイヤーの攻撃が範囲ダメージを与える。 ",
		ko = "플레이어의 공격이 범위 대미지를 줍니다.",
		pl = "Ataki gracza zadają obrażenia obszarowe",
		ptBR = "Os ataques do jogador causam dano em área.",
		zhCN = "玩家攻击造成范围伤害"
	},
	stat_name_player_attack_fire_tornado_on_hits = {
		de = "Jeder dritte Spielerangriff auf einen Gegner erzeugt einen <color=highlight>Feuertornado</color> auf diesem.",
		en = "Каждое третье попадание игрока по одному и тому же врагу создаёт <color=highlight>огненный смерч</color>.",
		es = "El ataque del jugador genera un <color=highlight>tornado de fuego</color> con cada tercer golpe al mismo enemigo.",
		fr = "L’attaque du joueur génère une <color=highlight>Tornade enflammée</color> à chaque troisième impact sur un même ennemi.",
		ja = "プレイヤーの攻撃が同じ敵に3回命中するごとに、 <color=highlight>炎の旋風</color>が発生する。 ",
		ko = "플레이어가 동일 적에게 세번 공격할 때마다 <color=highlight>화염 토네이도</color>가 소환됩니다.",
		pl = "Po trzech trafieniach w tego samego wroga ataki gracza przywołują <color=highlight>ogniste tornado</color>.",
		ptBR = "O ataque do jogador gera um <color=highlight>tornado ígneo</color> a cada terceiro acerto no mesmo inimigo.",
		zhCN = "玩家每命中同一个敌人3次， 掀起1股<color=highlight>火龙卷</color>。 "
	},
	stat_name_num_units_impacted_by_player_ability = {
		de = "Von der Fähigkeit betroffene Einheiten",
		en = "Юниты, затронутые способностью",
		es = "Unidades afectadas por habilidad",
		fr = "Unités affectées par la capacité",
		ja = "アビリティの影響を受けるユニット",
		ko = "능력치에 영향을 받는 유닛들",
		pl = "Jednostki, na które wpływa umiejętność",
		ptBR = "Unidades afetadas pela habilidade",
		zhCN = "受能力影响的单位"
	},
	stat_description_num_units_impacted_by_player_ability = {
		de = "Anzahl der von der Fähigkeit betroffenen Einheiten",
		en = "Количество юнитов, затрагиваемых вашей особой способностью.",
		es = "La cantidad de unidades afectadas por tu habilidad especial.",
		fr = "Nombre d’unités affectées par votre capacité spéciale.",
		ja = "特殊アビリティの影響を受けるユニットの数。 ",
		ko = "다수의 유닛들은 플레이어의 특수 능력의 영향을 받습니다.",
		pl = "Liczba jednostek, na które wpływa twoja specjalna umiejętność.",
		ptBR = "Número de unidades afetadas pela sua habilidade especial.",
		zhCN = "受到你的特殊能力影响的单位数量。 "
	},
	stat_name_trigger_ability_when_one_unit_remains = {
		de = "Wenn nur noch eine Trupp-Einheit am Leben ist, wird die <color=highlight>Fähigkeit</color> des Spielers automatisch ausgelöst (sofern möglich).",
		en = "<color=highlight>Способность</color> игрока автоматически срабатывает (если может), когда в живых остаётся один юнит отряда.",
		es = "La <color=highlight>habilidad</color> del jugador se activa automáticamente (si se puede) cuando queda con vida una unidad del pelotón.",
		fr = "Lorsqu’il ne reste qu’une unité d’escouade en vie, la <color=highlight>capacité</color> du joueur se déclenche automatiquement (si possible).",
		ja = "部隊ユニットが1体だけ生存しているとき、 プレイヤーの<color=highlight>アビリティ</color>が（可能なら）自動で発動する。 ",
		ko = "플레이어의 <color=highlight>능력은</color> 분대 유닛 중 하나라도 생존해 있다면 자동으로 발동됩니다. (조건 충족 시)",
		pl = "Gdy przy życiu pozostaje tylko jedna jednostka oddziału, <color=highlight>umiejętność</color> gracza aktywuje się automatycznie (jeśli to możliwe).",
		ptBR = "A <color=highlight>habilidade</color> do jogador é ativada automaticamente (se possível) quando um membro da equipe estiver vivo.",
		zhCN = "仅剩一个战队存活时， 玩家<color=highlight>能力</color>会在可用时自动触发。 "
	},
	stat_name_player_damage_scaling_from_unit_damage_stats = {
		de = "Spieler übernimmt Schadenswerte des Trupps",
		en = "Игрок наследует характеристики урона отряда",
		es = "El jugador hereda las estadísticas de daño del pelotón",
		fr = "Le joueur hérite des stats de dégâts de l’escouade",
		ja = "プレイヤーが部隊のダメージ値を継承する",
		ko = "플레이어는 분대의 공격 능력을 따라갑니다.",
		pl = "Gracz przejmuje statystyki obrażeń drużyny",
		ptBR = "Atributos de dano da equipe herdados pelo jogador",
		zhCN = "玩家继承战队伤害属性"
	},
	stat_name_player_damage_scaling_per_unit_in_respawn_queue = {
		de = "Spieler-Schadensmultiplikator pro Einheit in der Wiedererweckungs-Warteschlange",
		en = "Множитель урона игрока за каждого юнита в очереди возрождения",
		es = "Multiplicador de daño del jugador por unidad en la cola de reaparición",
		fr = "Multiplicateur de dégâts du joueur par unité dans la file de réapparition",
		ja = "リスポーンキュー内のユニット1体ごとのプレイヤーダメージ倍率",
		ko = "대기열 유닛 한기 당 플레이어 공격력 배율",
		pl = "Mnożnik obrażeń gracza za każdą jednostkę w kolejce odrodzenia",
		ptBR = "Multiplicador de dano do jogador por unidade na fila de renascimento",
		zhCN = "复活队列中的每个单位提供的玩家伤害加成"
	},
	stat_name_player_attack_rate_scaling_per_unit_in_respawn_queue = {
		de = "Spieler-Angriffsrate-Multiplikator pro Einheit in der Wiedererweckungs-Warteschlange",
		en = "Множитель скорости атаки игрока за каждого юнита в очереди возрождения",
		es = "Multiplicador de frecuencia de ataque del jugador por unidad en la cola de reaparición",
		fr = "Multiplicateur de vitesse d’attaque du joueur par unité dans la file de réapparition",
		ja = "リスポーンキュー内のユニット1体ごとのプレイヤー攻撃速度倍率",
		ko = "대기열 유닛 한기 당 플레이어 공격 속도 배율",
		pl = "Mnożnik prędkości ataku gracza za każdą jednostkę w kolejce odrodzenia",
		ptBR = "Multiplicador de frequência de ataque do jogador por unidade na fila de renascimento",
		zhCN = "复活队列中的每个单位提供的玩家攻击速度加成"
	},
	stat_name_player_attack_additional_attack_on_unit_death = {
		de = "Zusätzliche Spielerangriffe pro Einheiten-Tod",
		en = "Дополнительные атаки игрока за каждую смерть юнита",
		es = "Ataques del jugador adicionales generados por muerte de unidad",
		fr = "Attaques supplémentaires du joueur générées par mort d’unité",
		ja = "ユニットの死亡1回あたりに発生する追加のプレイヤー攻撃",
		ko = "사망한 유닛 한기 당 추가 생성되는 플레이어 공격",
		pl = "Dodatkowe ataki gracza wykonywane po śmierci jednostki",
		ptBR = "Ataques adicionais do jogador gerados por morte de unidade",
		zhCN = "每个单位死亡时提供的额外玩家攻击次数"
	},
	stat_name_tag_melee = {
		de = "Nahkampf <img=unit_icons:tag_melee,icon_size/>",
		en = "Ближний бой <img=unit_icons:tag_melee,icon_size/>",
		es = "Cuerpo a cuerpo <img=unit_icons:tag_melee,icon_size/>",
		fr = "Corps-à-corps <img=unit_icons:tag_melee,icon_size/>",
		ja = "近接<img=unit_icons:tag_melee,icon_size/>",
		ko = "근접 <img=unit_icons:tag_melee,icon_size/>",
		pl = "Walka wręcz <img=unit_icons:tag_melee,icon_size/>",
		ptBR = "Corpo a Corpo <img=unit_icons:tag_melee,icon_size/>",
		zhCN = "近战 <img=unit_icons:tag_melee,icon_size/>"
	},
	stat_description_tag_melee = {
		de = "Bekämpft Gegner von ganz nah. Exponiert sie zwar, aber hält die Gegner beschäftigt.",
		en = "Сражаются с врагами вплотную. Это делает их уязвимыми, но позволяет удерживать врагов на себе.",
		es = "Ataca a los enemigos cercanos. Es vulnerable a los ataques, pero mantiene a los enemigos ocupados.",
		fr = "Attaque les ennemis au corps-à-corps. Cela les rend vulnérables aux attaques, mais présente l’avantage de maintenir les unités ennemies occupées.",
		ja = "敵に接近して交戦する。 攻撃を受けやすくなるが、 敵を引き付けることができる。 ",
		ko = "적과 근접하여 전투를 벌입니다. 적의 공격에 취약해지지만, 계속해서 적을 잡아 둘 수 있습니다.",
		pl = "Walczą z wrogami z bliska. To sprawia, że są bardzo narażeni na atak, ale z drugiej strony, odwracają uwagę wroga.",
		ptBR = "Ataca os inimigos de perto. Isso os deixará vulneráveis ao ataque, mas manterá os inimigos ocupados.",
		zhCN = "与敌人近距离战斗。 更容易遭到攻击， 但能牵制敌方。 "
	},
	stat_name_tag_ranged = {
		de = "Fernkampf <img=unit_icons:tag_ranged,icon_size/>",
		en = "Дальний бой <img=unit_icons:tag_ranged,icon_size/>",
		es = "A distancia <img=unit_icons:tag_ranged,icon_size/>",
		fr = "À distance <img=unit_icons:tag_ranged,icon_size/>",
		ja = "遠隔<img=unit_icons:tag_ranged,icon_size/>",
		ko = "원거리 <img=unit_icons:tag_ranged,icon_size/>",
		pl = "Dystansowa <img=unit_icons:tag_ranged,icon_size/>",
		ptBR = "À Distância <img=unit_icons:tag_ranged,icon_size/>",
		zhCN = "远程 <img=unit_icons:tag_ranged,icon_size/>"
	},
	stat_description_tag_ranged = {
		de = "Greift aus der Distanz an. Bevorzugen es, der Frontlinie fernzubleiben und von dort Gegner auszuschalten.",
		en = "Атакуют издалека. Обычно держатся в безопасности за первой линией и расстреливают врагов.",
		es = "Ataca desde lejos. Tiende a mantenerse a cubierto tras las primeras líneas mientras derriba a los enemigos.",
		fr = "Attaque l’ennemi à distance. Reste généralement en retrait derrière les unités de première ligne afin d’éliminer les ennemis sans courir de risques.",
		ja = "遠距離から攻撃する。 敵を木っ端みじんにしながら、 前線の後ろで安全を確保する傾向がある。 ",
		ko = "원거리에서 공격을 합니다. 적을 공격하는 동안에는 최전선의 뒤에서 안전하게 머무는 것을 선호합니다.",
		pl = "Atakują z dużej odległości. Zabijają wrogów, trzymając się bezpiecznie z daleka za innymi jednostkami.",
		ptBR = "Ataca à distância. Costuma ficar em segurança por trás das linhas frontais, eliminando os inimigos.",
		zhCN = "远距离攻击敌人。 倾向于安全地守在前线后方， 同时在敌军中打开缺口。 "
	},
	stat_name_tag_aoe = {
		de = "Flächenschaden <img=unit_icons:tag_aoe,icon_size/>",
		en = "По площади <img=unit_icons:tag_aoe,icon_size/>",
		es = "Área de efecto <img=unit_icons:tag_aoe,icon_size/>",
		fr = "Zone d’effet <img=unit_icons:tag_aoe,icon_size/>",
		ja = "範囲攻撃<img=unit_icons:tag_aoe,icon_size/>",
		ko = "범위 <img=unit_icons:tag_aoe,icon_size/>",
		pl = "Ataki obszarowe <img=unit_icons:tag_aoe,icon_size/>",
		ptBR = "Área de Efeito <img=unit_icons:tag_aoe,icon_size/>",
		zhCN = "范围 <img=unit_icons:tag_aoe,icon_size/>"
	},
	stat_description_tag_aoe = {
		de = "Schaden an mehreren Gegnern gleichzeitig. Am effektivsten gegen dicht zusammenstehende oder Gegnerschwärme.",
		en = "Поражают сразу нескольких врагов. Особенно эффективны против плотных групп и роев.",
		es = "Inflige daño a varios enemigos a la vez. Es más efectiva contra enjambres o grupos.",
		fr = "Inflige des dégâts à plusieurs ennemis simultanément. Particulièrement efficace contre les ennemis groupés.",
		ja = "一度に複数の敵にダメージを与える。 密集している敵や群れをなす敵に最も効果的。 ",
		ko = "동시에 다수의 적을 공격합니다. 무리 지어 접근하는 적들을 상대하는데 가장 효과적입니다.",
		pl = "Zadają obrażenia wielu wrogom naraz. Najskuteczniejsze przeciwko wrogom zbitym razem lub atakującym całą chmarą.",
		ptBR = "Danifica diversos inimigos de uma vez. É mais eficaz contra inimigos agrupados ou contra um grande grupo deles.",
		zhCN = "一次伤害多个敌人。 对付成群结队的敌人效果最佳。 "
	},
	stat_name_tag_magic = {
		de = "Magie <img=unit_icons:tag_magic,icon_size/>",
		en = "Магия <img=unit_icons:tag_magic,icon_size/>",
		es = "Magia <img=unit_icons:tag_magic,icon_size/>",
		fr = "Magie <img=unit_icons:tag_magic,icon_size/>",
		ja = "魔法<img=unit_icons:tag_magic,icon_size/>",
		ko = "마법 <img=unit_icons:tag_magic,icon_size/>",
		pl = "Magia <img=unit_icons:tag_magic,icon_size/>",
		ptBR = "Magia <img=unit_icons:tag_magic,icon_size/>",
		zhCN = "魔法 <img=unit_icons:tag_magic,icon_size/>"
	},
	stat_description_tag_magic = {
		de = "Verwendet Zaubersprüche anstelle von Waffen. Effekte variieren von Einheit zu Einheit.",
		en = "Используют заклинания вместо оружия. Эффекты зависят от конкретного юнита.",
		es = "Usa hechizos en vez de armas. Los efectos varían de una unidad a otra.",
		fr = "Utilisent des sorts en guise d’armes. Les effets varient en fonction du type d’unité.",
		ja = "武器の代わりに魔法を使う。 効果はユニットによって異なる。 ",
		ko = "무기대신 주문을 사용합니다. 유닛에 따라서 효율이 각각 다릅니다.",
		pl = "Używają zaklęć zamiast broni. Efekty różnią się w zależności od jednostki.",
		ptBR = "Utiliza feitiços em vez de armas. Os efeitos poderão variar de uma unidade a outra.",
		zhCN = "使用魔法， 而非武器。 效果因单位而异。 "
	},
	stat_name_tag_behemoth = {
		de = "Koloss <img=unit_icons:tag_behemoth,icon_size/>",
		en = "Исполин <img=unit_icons:tag_behemoth,icon_size/>",
		es = "Mastodonte <img=unit_icons:tag_behemoth,icon_size/>",
		fr = "Mastodonte <img=unit_icons:tag_behemoth,icon_size/>",
		ja = "巨人<img=unit_icons:tag_behemoth,icon_size/>",
		ko = "베히모스 <img=unit_icons:tag_behemoth,icon_size/>",
		pl = "Behemot <img=unit_icons:tag_behemoth,icon_size/>",
		ptBR = "Gigante <img=unit_icons:tag_behemoth,icon_size/>",
		zhCN = "巨人 <img=unit_icons:tag_behemoth,icon_size/>"
	},
	stat_description_tag_behemoth = {
		de = "Schwerfällige Titanen, die große Wirkung zeigen. Bestückt mit Leben und Rüstung.",
		en = "Громадные титаны, созданные для лобового натиска. Обладают огромным запасом здоровья и брони.",
		es = "Un titán enorme, con mucha salud y armadura.",
		fr = "Avec leurs valeurs de PV et d’armure élevées, ces titans ne craignent pas d’être en première ligne.",
		ja = "衝撃重視で創造された、 重々しく動く巨人。 HPとアーマーに恵まれている。 ",
		ko = "충격을 주기 위해 만들어진 느릿한 거인으로 강력한 체력과 방어력을 가지고 있습니다.",
		pl = "Potężni tytani, którzy są w stanie przetrwać niezliczone ciosy. Mają mnóstwo zdrowia i pancerza.",
		ptBR = "Gigantes desajeitados feitos para o impacto, eles vêm com muita saúde e armadura.",
		zhCN = "体型笨重的巨人， 专为冲击力而打造， 拥有大量生命值和护甲。 "
	},
	stat_name_tag_beast = {
		de = "Bestie <img=unit_icons:tag_beast,icon_size/>",
		en = "Зверь <img=unit_icons:tag_beast,icon_size/>",
		es = "Bestia <img=unit_icons:tag_beast,icon_size/>",
		fr = "Bête <img=unit_icons:tag_beast,icon_size/>",
		ja = "獣<img=unit_icons:tag_beast,icon_size/>",
		ko = "비스트 <img=unit_icons:tag_beast,icon_size/>",
		pl = "Bestia <img=unit_icons:tag_beast,icon_size/>",
		ptBR = "Besta <img=unit_icons:tag_beast,icon_size/>",
		zhCN = "猛兽 <img=unit_icons:tag_beast,icon_size/>"
	},
	stat_description_tag_beast = {
		de = "Instinktgetrieben und unnachgiebig. Kämpfen mit Klauen, Zähnen und Wildheit.",
		en = "Ведомые инстинктом и не знающие пощады, они сражаются клыками, когтями и яростью.",
		es = "Una unidad incansable, guiada por su instinto, que lucha con uñas y dientes y una furia incontenible.",
		fr = "Ne suivant que leur instinct, ces unités combattent avec leurs crocs, leurs griffes et leur rage.",
		ja = "本能に突き動かされ、 歯と爪で怒りに任せて容赦なく戦う。 ",
		ko = "이들은 본능에 이끌려 싸우며, 이빨, 발톱, 그리고 분노를 무기로 사용합니다.",
		pl = "Dzikie, kierujące się instynktem i niezłomne istoty, które w walce wykorzystują zęby, pazury i czystą furię.",
		ptBR = "É conduzida por seu instinto e é implacável, lutam com os seus dentes, garras e fúria.",
		zhCN = "受本能驱使的愤怒猛兽， 亮出獠牙、 挥舞利爪攻击敌人， 毫不留情。 "
	},
	stat_name_tag_rogue = {
		de = "Gauner <img=unit_icons:tag_rogue,icon_size/>",
		en = "Плут <img=unit_icons:tag_rogue,icon_size/>",
		es = "Sicario <img=unit_icons:tag_rogue,icon_size/>",
		fr = "Furtif <img=unit_icons:tag_rogue,icon_size/>",
		ja = "悪党<img=unit_icons:tag_rogue,icon_size/>",
		ko = "로그 <img=unit_icons:tag_rogue,icon_size/>",
		pl = "Łotrzyk <img=unit_icons:tag_rogue,icon_size/>",
		ptBR = "Ladino <img=unit_icons:tag_rogue,icon_size/>",
		zhCN = "游侠 <img=unit_icons:tag_rogue,icon_size/>"
	},
	stat_description_tag_rogue = {
		de = "Diese Diebe und Meuchelmörder verstecken sich im Schatten, von wo sie Feinden mit Geschick Leib und Leben rauben.",
		en = "Таящиеся в тенях воры и убийцы, которые с ловкостью лишают врагов жизни и конечностей.",
		es = "Estos ladrones y asesinos atacan a los enemigos desde las sombras y con mucha sutileza.",
		fr = "Rôdant dans l’ombre, ces voleurs et assassins font preuve de finesse pour ôter la vie aux ennemis.",
		ja = "影に潜む盗賊や暗殺者。 巧妙な技で敵の命と四肢を奪う。 ",
		ko = "도둑이자 암살자인 로그들은 어둠속에 숨어 지내며 교묘한 수단을 사용해 적들을 처리합니다.",
		pl = "Ci czający się w cieniu złodzieje i skrytobójcy z niezwykłą zręcznością pozbawiają wrogów życia i kończyn.",
		ptBR = "Se escondendo nas sombras, estes ladrões e assassinos utilizam a sutileza para roubar a vida e a integridade física de seus inimigos.",
		zhCN = "埋伏在阴影中的盗贼与刺客， 玩弄诡计夺走敌人的生命。 "
	},
	stat_name_tag_slayer = {
		de = "Tyrann <img=unit_icons:tag_slayer,icon_size/>",
		en = "Палач <img=unit_icons:tag_slayer,icon_size/>",
		es = "Asesino <img=unit_icons:tag_slayer,icon_size/>",
		fr = "Exécuteur <img=unit_icons:tag_slayer,icon_size/>",
		ja = "惨殺者<img=unit_icons:tag_slayer,icon_size/>",
		ko = "슬레이어 <img=unit_icons:tag_slayer,icon_size/>",
		pl = "Zabójca <img=unit_icons:tag_slayer,icon_size/>",
		ptBR = "Carrasco <img=unit_icons:tag_slayer,icon_size/>",
		zhCN = "屠杀者 <img=unit_icons:tag_slayer,icon_size/>"
	},
	stat_description_tag_slayer = {
		de = "Rücksichtslose Henker, die für wichtige Ziele geschaffen sind. Hervorragend im Jagen von Elite-Gegnern.",
		en = "Безжалостные палачи, созданные для устранения приоритетных целей. Особенно хороши в охоте на элиту.",
		es = "Estos verdugos despiadados han sido creados para atacar a objetivos prioritarios. Son perfectos para cazar a unidades de élite.",
		fr = "Spécialement entraînés pour éliminer des cibles prioritaires, ces bourreaux impitoyables sont extrêmement efficaces contre les ennemis d’élite.",
		ja = "優先度の高い標的を仕留めるために作られた、 冷酷な処刑人。 精鋭の敵を追跡して仕留めることに長けている。 ",
		ko = "우선 순위 목표를 노리는 냉혹한 집행자. 엘리트 몬스터를 추적하는 데 특화되어 있습니다.",
		pl = "Bezlitośni mordercy specjalizujący się w eliminowaniu priorytetowych celów. Świetnie radzą sobie z elitarnymi wrogami.",
		ptBR = "Assassinos implacáveis que visam alvos de alta prioridade. Se sobressaem ao caçarem os inimigos elite.",
		zhCN = "为解决目标而生的残忍处刑人。 擅长追猎精英敌人。 "
	},
	stat_name_tag_troupe = {
		de = "Ensemble <img=unit_icons:tag_troupe,icon_size/>",
		en = "Труппа <img=unit_icons:tag_troupe,icon_size/>",
		es = "Tropa <img=unit_icons:tag_troupe,icon_size/>",
		fr = "Piétaille <img=unit_icons:tag_troupe,icon_size/>",
		ja = "劇団員<img=unit_icons:tag_troupe,icon_size/>",
		ko = "트룹 <img=unit_icons:tag_troupe,icon_size/>",
		pl = "Trupa <img=unit_icons:tag_troupe,icon_size/>",
		ptBR = "Trupe <img=unit_icons:tag_troupe,icon_size/>",
		zhCN = "剧团 <img=unit_icons:tag_troupe,icon_size/>"
	},
	stat_description_tag_troupe = {
		de = "Effektvoll choreografierte Performance der Gewalt.",
		en = "Слаженные исполнители насилия.",
		es = "Artistas de la violencia con una coordinación perfecta.",
		fr = "Exécutants coordonnés de la violence.",
		ja = "息を合わせて力を振るう演者。 ",
		ko = "조직적으로 폭력을 사용하는 이들입니다.",
		pl = "Skoordynowani artyści przemocy.",
		ptBR = "Artistas coordenados de violência.",
		zhCN = "联袂演绎暴力美学。 "
	},
	stat_name_tag_vanguard = {
		de = "Vorhut <img=unit_icons:tag_vanguard,icon_size/>",
		en = "Авангард <img=unit_icons:tag_vanguard,icon_size/>",
		es = "Vanguardia <img=unit_icons:tag_vanguard,icon_size/>",
		fr = "Avant-garde <img=unit_icons:tag_vanguard,icon_size/>",
		ja = "先鋒<img=unit_icons:tag_vanguard,icon_size/>",
		ko = "뱅가드 <img=unit_icons:tag_vanguard,icon_size/>",
		pl = "Straż przednia <img=unit_icons:tag_vanguard,icon_size/>",
		ptBR = "Vanguarda <img=unit_icons:tag_vanguard,icon_size/>",
		zhCN = "先锋 <img=unit_icons:tag_vanguard,icon_size/>"
	},
	stat_description_tag_vanguard = {
		de = "Immer bereit, sich in die Schlacht zu stürzen, sind sie robuste Frontkämpfer, die als Anker deiner Formation dienen.",
		en = "Прочные бойцы передней линии, всегда готовые ринуться в бой и удерживать строй вашего построения.",
		es = "Una unidad resistente de primera línea, siempre lista para saltar a la batalla y anclar tu formación.",
		fr = "Toujours prêts à se jeter au combat, ces unités de première ligne sont des combattants résistants qui formeront l’ossature de votre formation.",
		ja = "耐久性に優れ、 部隊の陣形を支える前線兵士。 いつでも戦いに身を投じる準備ができている。 ",
		ko = "언제라도 전선에 뛰어들 준비가 되어있으며, 진형을 유지할 수 있는 강력한 병력들입니다.",
		pl = "Ci wytrzymali wojownicy są zawsze gotowi rzucić się do walki i stanowią podstawę twojego oddziału.",
		ptBR = "Sempre prontos para mergulharem na batalha, eles ficam na linha de frente e são duráveis, onde moldam a sua formação.",
		zhCN = "皮糙肉厚的前线战士， 随时准备投身战斗， 是支撑战队的骨架。 "
	},
	stat_name_tag_siege = {
		de = "Belagerung <img=unit_icons:tag_siege,icon_size/>",
		en = "Осадный <img=unit_icons:tag_siege,icon_size/>",
		es = "Asaltante <img=unit_icons:tag_siege,icon_size/>",
		fr = "Siège <img=unit_icons:tag_siege,icon_size/>",
		ja = "包囲<img=unit_icons:tag_siege,icon_size/>",
		ko = "시즈 <img=unit_icons:tag_siege,icon_size/>",
		pl = "Oblężenie <img=unit_icons:tag_siege,icon_size/>",
		ptBR = "Cerco <img=unit_icons:tag_siege,icon_size/>",
		zhCN = "围攻 <img=unit_icons:tag_siege,icon_size/>"
	},
	stat_description_tag_siege = {
		de = "Sie sind Spezialisten für Flächenschaden und brechen jeden Angriff.",
		en = "Специалисты по урону по площади, способные остановить любой натиск.",
		es = "Especialista del daño de área que desbarata cualquier asalto.",
		fr = "Spécialistes en dégâts de zone, ils repoussent toute attaque ennemie.",
		ja = "範囲ダメージの専門家。 いかなる攻撃も打ち破る。 ",
		ko = "범위공격 전문가들이며, 어떠한 공격도 분쇄할 것입니다.",
		pl = "Specjaliści od obrażeń obszarowych, odeprą każdy atak.",
		ptBR = "São especialistas no dano em área, eles romperão qualquer assalto.",
		zhCN = "范围伤害的专家， 能让敌袭全部毁于一旦。 "
	},
	stat_name_tag_arcane = {
		de = "Arkan <img=unit_icons:tag_arcane,icon_size/>",
		en = "Тайный <img=unit_icons:tag_arcane,icon_size/>",
		es = "Arcano <img=unit_icons:tag_arcane,icon_size/>",
		fr = "Arcaniste <img=unit_icons:tag_arcane,icon_size/>",
		ja = "神秘<img=unit_icons:tag_arcane,icon_size/>",
		ko = "아케인 <img=unit_icons:tag_arcane,icon_size/>",
		pl = "Tajemne <img=unit_icons:tag_arcane,icon_size/>",
		ptBR = "Arcano <img=unit_icons:tag_arcane,icon_size/>",
		zhCN = "秘法 <img=unit_icons:tag_arcane,icon_size/>"
	},
	stat_description_tag_arcane = {
		de = "Mächtige Liche, die magische Verwüstung beschwören.",
		en = "Могущественные личи, обрушивающие разрушительную магию. ",
		es = "Una unidad poderosa que ataca con magia devastadora.",
		fr = "Puissantes liches utilisant la magie pour tisser la dévastation.",
		ja = "魔法で荒廃を生み出す、 強いリッチ。 ",
		ko = "파괴적인 마법을 다루는 강력한 마법사들입니다.",
		pl = "Potężne licze siejące zniszczenie magią.",
		ptBR = "Poderosos liches que tecem a magia da devastação. ",
		zhCN = "实力强大的巫妖， 操纵魔法夷平一切。 "
	},
	stat_name_tag_warden = {
		de = "Hüter <img=unit_icons:tag_warden,icon_size/>",
		en = "Страж <img=unit_icons:tag_warden,icon_size/>",
		es = "Guarda <img=unit_icons:tag_warden,icon_size/>",
		fr = "Gardien <img=unit_icons:tag_warden,icon_size/>",
		ja = "番人<img=unit_icons:tag_warden,icon_size/>",
		ko = "워든 <img=unit_icons:tag_warden,icon_size/>",
		pl = "Strażnik <img=unit_icons:tag_warden,icon_size/>",
		ptBR = "Vigilante <img=unit_icons:tag_warden,icon_size/>",
		zhCN = "看守 <img=unit_icons:tag_warden,icon_size/>"
	},
	stat_description_tag_warden = {
		de = "Unterstützende Einheiten, die Verbündete stärken, um für sie Chaos zu stiften.",
		en = "Поддерживающие юниты, усиливающие союзников, чтобы те сеяли хаос за них.",
		es = "Una unidad de apoyo que ayuda a los aliados a desatar el caos.",
		fr = "Unités de soutien qui renforcent les unités alliées afin qu’elles sèment le chaos à leur place.",
		ja = "味方を強化し、 代わりに破滅をもたらす支援ユニット。 ",
		ko = "아군이 자신을 대신해 전투에 나설 수 있도록 지원하는 유닛입니다.",
		pl = "Jednostki wspierające, które wzmacniają sojuszników, pozwalając im wyniszczać wrogów.",
		ptBR = "Unidades de apoio que empoderam os aliados para causarem estragos em seus nomes.",
		zhCN = "辅助单位， 强化盟友能力， 助力他们大杀四方。 "
	},
	stat_name_tag_horde = {
		de = "Horde <img=unit_icons:tag_horde,icon_size/>",
		en = "Орда <img=unit_icons:tag_horde,icon_size/>",
		es = "Horda <img=unit_icons:tag_horde,icon_size/>",
		fr = "Horde <img=unit_icons:tag_horde,icon_size/>",
		ja = "大群<img=unit_icons:tag_horde,icon_size/>",
		ko = "호드 <img=unit_icons:tag_horde,icon_size/>",
		pl = "Horda <img=unit_icons:tag_horde,icon_size/>",
		ptBR = "Horda <img=unit_icons:tag_horde,icon_size/>",
		zhCN = "部队 <img=unit_icons:tag_horde,icon_size/>"
	},
	stat_description_tag_horde = {
		de = "Schwache, entbehrliche Einheiten. Was ihnen an Fähigkeiten fehlt, machen sie durch ihre Menge wieder wett.",
		en = "Слабые расходные юниты. Недостаток силы они компенсируют числом.",
		es = "Una unidad débil prescindible; lo que le falta en habilidad le sobra en cantidad.",
		fr = "Ces unités faibles et aisément sacrifiables compensent leur efficacité limitée par leur nombre.",
		ja = "犠牲にすることが前提の、 非力なユニット。 能力不足を数で補っている。 ",
		ko = "약한 소모용 유닛입니다. 각자의 능력은 약하지만, 양으로 승부합니다.",
		pl = "Słabe, szybko ginące jednostki. Brak zdolności bojowych nadrabiają liczebnością.",
		ptBR = "Unidades fracas e dispensáveis. O que lhes faltam em habilidade, compensam em quantidade.",
		zhCN = "弱不禁风的炮灰单位。 能力微薄， 胜在人多力量大。 "
	},
	flavor_clock = {
		de = "Verringert die Wiedererweckungszeit. Stärker bei Einheiten mit langen Wiedererweckungen.",
		en = "Сокращает время возрождения. Особенно полезно для бойцов с долгим возрождением.",
		es = "Reduce el tiempo de reaparición. Es más fuerte sobre unidades con tiempos de reaparición largos.",
		fr = "Réduit le temps de réapparition. Plus efficace sur les unités à temps de réapparition long.",
		ja = "リスポーン時間を短縮する。 リスポーン時間が長いユニットほど効果が高い。 ",
		ko = "부활 시간이 감소합니다. 부활 시간이 긴 유닛일수록 더 효과적입니다.",
		pl = "Skraca czas odradzania się. Działa mocniej na jednostkach z długim czasem odradzania się.",
		ptBR = "Reduz o tempo de renascimento. É mais forte em unidades com renascimentos longos.",
		zhCN = "缩短复活时间。 对复活时间长的单位效果更佳。 "
	},
	flavor_broken_clock = {
		de = "Verringert die Wiedererweckungszeit. Stärker bei Einheiten mit kurzen Wiedererweckungen.",
		en = "Сокращает время возрождения. Особенно полезно для бойцов с быстрым возрождением.",
		es = "Reduce el tiempo de reaparición. Es más fuerte sobre unidades con tiempos de reaparición cortos.",
		fr = "Réduit le temps de réapparition. Plus efficace sur les unités à temps de réapparition court.",
		ja = "リスポーン時間を短縮する。 リスポーン時間が短いユニットほど効果が高い。 ",
		ko = "부활 시간이 감소합니다. 부활 시간이 짧은 유닛일수록 더 효과적입니다.",
		pl = "Skraca czas odradzania się. Działa mocniej na jednostkach z krótkim czasem odradzania się.",
		ptBR = "Reduz o tempo de renascimento. É mais forte em unidades com renascimentos curtos.",
		zhCN = "缩短复活时间。 对复活时间短的单位效果更佳。 "
	},
	flavor_curse_slumber = {
		de = "Einheiten, die zu früh fallen, brauchen länger zur Wiedererweckung.",
		en = "Бойцы, павшие слишком рано, будут возрождаться дольше.",
		es = "Las unidades que caen demasiado pronto tardarán más en reaparecer.",
		fr = "Les unités qui meurent trop tôt mettront plus de temps à réapparaître.",
		ja = "早く倒れたユニットほど、 次のリスポーンに時間がかかる。 ",
		ko = "빠르게 사망하는 유닛들은 부활시간이 늘어나게 됩니다.",
		pl = "Jednostki, które zginą zbyt szybko, będą odradzać się dłużej.",
		ptBR = "Unidades que caírem muito cedo irão demorar mais para renascerem.",
		zhCN = "死亡过快的单位所需的复活时间更长。 "
	},
	tag_melee = {
		de = "Nahkampf",
		en = "Ближний бой",
		es = "Cuerpo a cuerpo",
		fr = "Corps-à-corps",
		ja = "近接",
		ko = "근접",
		pl = "Walka wręcz",
		ptBR = "Corpo a Corpo",
		zhCN = "近战"
	},
	tag_ranged = {
		de = "Fernkampf",
		en = "Дальний бой",
		es = "A distancia",
		fr = "À distance",
		ja = "遠隔",
		ko = "원거리",
		pl = "Dystansowa",
		ptBR = "À Distância",
		zhCN = "远程"
	},
	tag_aoe = {
		de = "Flächenschaden",
		en = "По площади",
		es = "Área de efecto",
		fr = "Zone d’effet",
		ja = "範囲攻撃",
		ko = "범위 공격",
		pl = "Ataki obszarowe",
		ptBR = "Área de Efeito",
		zhCN = "范围"
	},
	tag_magic = {
		de = "Magie",
		en = "Магия",
		es = "Magia",
		fr = "Magie",
		ja = "魔法",
		ko = "마법",
		pl = "Magia",
		ptBR = "Magia",
		zhCN = "魔法"
	},
	tag_behemoth = {
		de = "Koloss",
		en = "Исполин",
		es = "Mastodonte",
		fr = "Mastodonte",
		ja = "巨人",
		ko = "베히모스",
		pl = "Behemot",
		ptBR = "Gigante",
		zhCN = "巨人"
	},
	tag_beast = {
		de = "Bestie",
		en = "Зверь",
		es = "Bestia",
		fr = "Bête",
		ja = "獣",
		ko = "비스트",
		pl = "Bestia",
		ptBR = "Besta",
		zhCN = "猛兽"
	},
	tag_rogue = {
		de = "Gauner",
		en = "Плут",
		es = "Sicario",
		fr = "Furtif",
		ja = "悪党",
		ko = "로그",
		pl = "Łotrzyk",
		ptBR = "Ladino",
		zhCN = "游侠"
	},
	tag_troupe = {
		de = "Ensemble",
		en = "Труппа",
		es = "Tropa",
		fr = "Piétaille",
		ja = "劇団員",
		ko = "트룹",
		pl = "Trupa",
		ptBR = "Trupe",
		zhCN = "剧团"
	},
	tag_vanguard = {
		de = "Vorhut",
		en = "Авангард",
		es = "Vanguardia",
		fr = "Avant-garde",
		ja = "先鋒",
		ko = "뱅가드",
		pl = "Straż przednia",
		ptBR = "Vanguarda",
		zhCN = "先锋"
	},
	tag_siege = {
		de = "Belagerung",
		en = "Осадный",
		es = "Asaltante",
		fr = "Siège",
		ja = "包囲",
		ko = "시즈",
		pl = "Oblężenie",
		ptBR = "Cerco",
		zhCN = "围攻"
	},
	tag_arcane = {
		de = "Arkan",
		en = "Тайный",
		es = "Arcano",
		fr = "Arcaniste",
		ja = "神秘",
		ko = "아케인",
		pl = "Tajemne",
		ptBR = "Arcano",
		zhCN = "秘法"
	},
	tag_warden = {
		de = "Wächter",
		en = "Страж",
		es = "Guarda",
		fr = "Gardien",
		ja = "番人",
		ko = "워든",
		pl = "Strażnik",
		ptBR = "Vigilante",
		zhCN = "看守"
	},
	tag_horde = {
		de = "Horde",
		en = "Орда",
		es = "Horda",
		fr = "Horde",
		ja = "大群",
		ko = "호드",
		pl = "Horda",
		ptBR = "Horda",
		zhCN = "部队"
	},
	tag_slayer = {
		de = "Tyrann",
		en = "Палач",
		es = "Asesino",
		fr = "Exécuteur",
		ja = "惨殺者",
		ko = "슬레이어",
		pl = "Zabójca",
		ptBR = "Carrasco",
		zhCN = "屠杀者"
	},
	item_potion = {
		de = "Trank",
		en = "Зелье",
		es = "Poción",
		fr = "Potion",
		ja = "ポーション",
		ko = "포션",
		pl = "Mikstura",
		ptBR = "Poção",
		zhCN = "药水"
	},
	potion_disclaimer = {
		de = "Tränke sind verbrauchbare Buffs, die vor einem Lauf angewendet werden können.\nDieser Trank wirkt sich nicht auf deinen aktuellen Lauf aus.",
		en = "Зелья - расходуемые усиления, которые можно применить перед забегом.\nЭто зелье не повлияет на текущий забег.",
		es = "Las pociones son potenciadores consumibles que se pueden aplicar antes de una partida.\nEsta no afectará a tu partida actual.",
		fr = "Les potions sont des bonus à usage unique que vous pouvez appliquer avant une partie.\nCette potion n’affectera pas votre partie actuelle.",
		ja = "ポーションは、 プレイ前に使用できる消耗型のバフだ。 \nこのポーションは現在のランには影響しない。 ",
		ko = "포션은 회차를 시작하기 전에 사용할 수 있는 소모형 버프입니다. \n이 포션은 현재 진행 중인 게임에 영향을 주지 않습니다.",
		pl = "Mikstury to zużywalne wzmocnienia, które można zastosować przed rozpoczęciem podejścia.\nTa mikstura nie wpłynie na twoje obecne podejście.",
		ptBR = "As poções são efeitos positivos consumíveis que poderão ser aplicados antes de uma partida.\nEsta poção não afetará a sua partida atual.",
		zhCN = "药水是一种可消耗的增益物品， 可以在每局游戏开始前使用。 \n该药水不会影响本局游戏。 "
	},
	item_unholy_hymn = {
		de = "Unheilige Hymne",
		en = "Нечестивый гимн",
		es = "Himno impío",
		fr = "Hymne impie",
		ja = "不浄な賛美歌",
		ko = "위험한 찬가",
		pl = "Przeklęty hymn",
		ptBR = "Hino Profano",
		zhCN = "渎神赞美诗"
	},
	item_rusty_dagger = {
		de = "Rostiger Dolch",
		en = "Ржавый кинжал",
		es = "Daga oxidada",
		fr = "Dague rouillée",
		ja = "錆びた短剣",
		ko = "녹슨 단검",
		pl = "Zardzewiały sztylet",
		ptBR = "Adaga Enferrujada",
		zhCN = "生锈匕首"
	},
	item_bracers = {
		de = "Armschienen",
		en = "Наручи",
		es = "Brazales",
		fr = "Brassards",
		ja = "腕甲",
		ko = "브레이서",
		pl = "Naramienniki",
		ptBR = "Braçadeiras",
		zhCN = "护腕"
	},
	item_leather_armor = {
		de = "Lederrüstung",
		en = "Кожаная броня",
		es = "Armadura de cuero",
		fr = "Armure de cuir",
		ja = "レザーアーマー",
		ko = "가죽 갑옷",
		pl = "Skórzany pancerz",
		ptBR = "Armadura de Couro",
		zhCN = "皮甲"
	},
	item_dancers_shoes = {
		de = "Tanzschuhe",
		en = "Туфли танцовщицы",
		es = "Zapatillas de baile",
		fr = "Ballerines",
		ja = "踊り子の靴",
		ko = "무희의 신발",
		pl = "Buty tancerki",
		ptBR = "Sapatos do Dançarino",
		zhCN = "舞鞋"
	},
	item_chunk_of_flesh = {
		de = "Fleischbrocken",
		en = "Кусок плоти",
		es = "Trozo de carne",
		fr = "Morceau de chair",
		ja = "肉の塊",
		ko = "살점 조각",
		pl = "Kawałek mięsa",
		ptBR = "Pedaço de Carne",
		zhCN = "肉块"
	},
	item_pair_of_dice = {
		de = "Ein Paar Würfel",
		en = "Пара костей",
		es = "Par de dados",
		fr = "Dés",
		ja = "一組のダイス",
		ko = "주사위 한 쌍",
		pl = "Kości",
		ptBR = "Par de Dados",
		zhCN = "一对骰子"
	},
	item_plate_mail = {
		de = "Plattenpanzer",
		en = "Латный доспех",
		es = "Armadura",
		fr = "Armure de plaques",
		ja = "プレートメイル",
		ko = "플레이트 메일",
		pl = "Zbroja płytowa",
		ptBR = "Cota de Malha",
		zhCN = "板甲"
	},
	item_ossification = {
		de = "Verknöcherung",
		en = "Окостенение",
		es = "Osificación",
		fr = "Ossification",
		ja = "骨化",
		ko = "경화",
		pl = "Skostnienie",
		ptBR = "Ossificação",
		zhCN = "骨化"
	},
	item_flensed_hide = {
		de = "Gehäutetes Fleisch",
		en = "Освежеванная шкура",
		es = "Piel desollada",
		fr = "Peau d’animal",
		ja = "剥皮の衣",
		ko = "공개된 은신처",
		pl = "Zdarta skóra",
		ptBR = "Pele Descarnada",
		zhCN = "剥下的兽皮"
	},
	item_mutated_growth = {
		de = "Mutierte Wucherung",
		en = "Мутировавший нарост",
		es = "Bulto mutado",
		fr = "Excroissance mutée",
		ja = "変異成長",
		ko = "뮤턴트 증식",
		pl = "Zmutowana narośl",
		ptBR = "Crescimento Mutado",
		zhCN = "癌变"
	},
	item_rabbits_foot = {
		de = "Hasenpfote",
		en = "Кроличья лапка",
		es = "Pata de conejo",
		fr = "Patte de lapin",
		ja = "ウサギの足",
		ko = "토끼의 발",
		pl = "Królicza łapka",
		ptBR = "Pé de Coelho",
		zhCN = "兔子脚"
	},
	item_diplomats_signet = {
		de = "Siegel des Diplomaten",
		en = "Печатка дипломата",
		es = "Sello de diplomático",
		fr = "Chevalière de diplomate",
		ja = "外交官の指輪",
		ko = "외교관의 인감",
		pl = "Sygnet dyplomaty",
		ptBR = "Sinete do Diplomata",
		zhCN = "外交官戒指"
	},
	item_four_leaf_clover = {
		de = "Vierblättriges Kleeblatt",
		en = "Четырехлистный клевер",
		es = "Trébol de cuatro hojas",
		fr = "Trèfle à quatre feuilles",
		ja = "四つ葉のクローバー",
		ko = "네잎클로버",
		pl = "Czterolistna koniczyna",
		ptBR = "Trevo de Quatro-Folhas",
		zhCN = "四叶草"
	},
	item_hourglass = {
		de = "Sanduhr",
		en = "Песочные часы",
		es = "Reloj de arena",
		fr = "Sablier",
		ja = "砂時計",
		ko = "모래시계",
		pl = "Klepsydra",
		ptBR = "Ampulheta",
		zhCN = "沙漏"
	},
	item_rotten_berries = {
		de = "Faule Beeren",
		en = "Гнилые ягоды",
		es = "Bayas podridas",
		fr = "Baies pourries",
		ja = "腐った果実",
		ko = "썩은 열매",
		pl = "Zgniłe jagody",
		ptBR = "Frutos Apodrecidos",
		zhCN = "腐烂浆果"
	},
	item_broadsword = {
		de = "Breitschwert",
		en = "Палаш",
		es = "Sable",
		fr = "Épée large",
		ja = "広刃剣",
		ko = "브로드 소드",
		pl = "Pałasz",
		ptBR = "Espada Larga",
		zhCN = "阔剑"
	},
	item_professional_training = {
		de = "Professionelle Ausbildung",
		en = "Профессиональная подготовка",
		es = "Entrenamiento profesional",
		fr = "Entraînement professionnel",
		ja = "本格訓練",
		ko = "전문 트레이닝",
		pl = "Fachowy trening",
		ptBR = "Treinamento Profissional",
		zhCN = "专业训练"
	},
	item_squad_tactics = {
		de = "Truppentaktiken",
		en = "Тактика отряда",
		es = "Estrategia de pelotón",
		fr = "Tactiques d’escouade",
		ja = "部隊の戦術",
		ko = "분대 전략",
		pl = "Strategia oddziału",
		ptBR = "Táticas da Equipe",
		zhCN = "战队策略"
	},
	item_phalanx = {
		de = "Phalanx",
		en = "Фаланга",
		es = "Falange",
		fr = "Phalange",
		ja = "密集軍",
		ko = "팔랑크스",
		pl = "Falanga",
		ptBR = "Falange",
		zhCN = "方阵"
	},
	item_last_stand = {
		de = "Letztes Gefecht",
		en = "Последний рубеж",
		es = "Resistencia",
		fr = "Baroud d’honneur",
		ja = "背水の陣",
		ko = "최후의 보루",
		pl = "Ostatni bastion",
		ptBR = "Último Sobrevivente",
		zhCN = "破釜沉舟"
	},
	item_grit = {
		de = "Mumm",
		en = "Стойкость",
		es = "Tesón",
		fr = "Fortitude",
		ja = "気概",
		ko = "투지",
		pl = "Męstwo",
		ptBR = "Coragem",
		zhCN = "百折不挠"
	},
	item_unfinished_business = {
		de = "Offene Rechnung",
		en = "Неоконченное дело",
		es = "Asuntos sin terminar",
		fr = "Dernières forces",
		ja = "未練",
		ko = "끝나지 않은 임무",
		pl = "Niezałatwione sprawy",
		ptBR = "Negócios Inacabados",
		zhCN = "未竟之业"
	},
	item_infested_nest = {
		de = "Befallenes Nest",
		en = "Зараженное гнездо",
		es = "Nido infestado",
		fr = "Nid infesté",
		ja = "ネズミはびこる巣",
		ko = "감염된 둥지",
		pl = "Zainfekowane gniazdo",
		ptBR = "Ninho Infestado",
		zhCN = "鼠疫"
	},
	item_gravestone = {
		de = "Grabstein",
		en = "Надгробие",
		es = "Tumba",
		fr = "Pierre tombale",
		ja = "墓石",
		ko = "묘비",
		pl = "Nagrobek",
		ptBR = "Lápide",
		zhCN = "墓碑"
	},
	item_pile_of_junk = {
		de = "Schrotthaufen",
		en = "Куча хлама",
		es = "Montón de basura",
		fr = "Tas de déchets",
		ja = "がらくたの山",
		ko = "잡동사니 더미",
		pl = "Sterta śmieci",
		ptBR = "Pilha de Lixo",
		zhCN = "垃圾堆"
	},
	item_shovel = {
		de = "Schaufel",
		en = "Лопата",
		es = "Pala",
		fr = "Pelle",
		ja = "シャベル",
		ko = "삽",
		pl = "Łopata",
		ptBR = "Pá",
		zhCN = "铲子"
	},
	item_spring_lever = {
		de = "Federhebel",
		en = "Пружинный рычаг",
		es = "Palanca con muelle",
		fr = "Levier à ressort",
		ja = "スプリングレバー",
		ko = "스프링 레버",
		pl = "Dźwignia",
		ptBR = "Alavanca",
		zhCN = "触底反弹"
	},
	item_understudy = {
		de = "Zweitbesetzung",
		en = "Дублер",
		es = "Suplente",
		fr = "Doublure",
		ja = "代役",
		ko = "대역",
		pl = "Dubler",
		ptBR = "Substituto",
		zhCN = "替补演员"
	},
	item_ergot = {
		de = "Mutterkorn",
		en = "Спорынья",
		es = "Cornezuelo",
		fr = "Ergot",
		ja = "麦角",
		ko = "맥각",
		pl = "Sporysz",
		ptBR = "Ergot",
		zhCN = "麦角菌"
	},
	item_siphon = {
		de = "Abschöpfer",
		en = "Сифон",
		es = "Apropiación",
		fr = "Siphon",
		ja = "サイフォン",
		ko = "사이펀",
		pl = "Wyssanie",
		ptBR = "Sifão",
		zhCN = "虹吸管"
	},
	item_ritual_components = {
		de = "Ritualingredienzien",
		en = "Ритуальные компоненты",
		es = "Componentes de ritual",
		fr = "Composants rituels",
		ja = "儀式の道具",
		ko = "의식 재료",
		pl = "Składniki do rytuału",
		ptBR = "Componentes do Ritual",
		zhCN = "仪式材料"
	},
	item_sharpened_fangs = {
		de = "Geschärfte Reißzähne",
		en = "Заточенные клыки",
		es = "Colmillos afilados",
		fr = "Crocs aiguisés",
		ja = "研ぎ澄まされた牙",
		ko = "날카로운 송곳니",
		pl = "Naostrzone kły",
		ptBR = "Presas Afiadas",
		zhCN = "锋利獠牙"
	},
	item_stimulating_salts = {
		de = "Anregende Salze",
		en = "Бодрящие соли",
		es = "Sales estimulantes",
		fr = "Sels stimulants",
		ja = "刺激的な塩",
		ko = "자극적인 소금",
		pl = "Sole pobudzające",
		ptBR = "Sais Estimulantes",
		zhCN = "嗅盐"
	},
	item_smoke = {
		de = "Geräusch",
		en = "Дым",
		es = "Humo",
		fr = "Fumée",
		ja = "煙",
		ko = "연기",
		pl = "Dym",
		ptBR = "Fumaça",
		zhCN = "烟雾"
	},
	item_mace = {
		de = "Streitkolben",
		en = "Булава",
		es = "Maza",
		fr = "Masse",
		ja = "棍棒",
		ko = "메이스",
		pl = "Buzdygan",
		ptBR = "Maça",
		zhCN = "钉头锤"
	},
	item_glass_blade = {
		de = "Glasklinge",
		en = "Стеклянный клинок",
		es = "Hoja de cristal",
		fr = "Lame cristalline",
		ja = "ガラスの刃",
		ko = "유리 검",
		pl = "Szklane ostrze",
		ptBR = "Lâmina de Vidro",
		zhCN = "玻璃之刃"
	},
	item_buckler = {
		de = "Schild",
		en = "Баклер",
		es = "Broquel",
		fr = "Bocle",
		ja = "円盾",
		ko = "버클러",
		pl = "Puklerz",
		ptBR = "Broquel",
		zhCN = "小圆盾"
	},
	item_scabbard = {
		de = "Scheide",
		en = "Ножны",
		es = "Vaina",
		fr = "Fourreau",
		ja = "鞘",
		ko = "칼집",
		pl = "Pochwa",
		ptBR = "Bainha",
		zhCN = "剑鞘"
	},
	item_appraisers_loupe = {
		de = "Schätzerlupe",
		en = "Лупа оценщика",
		es = "Lente de tasador",
		fr = "Loupe d’expertise",
		ja = "鑑定士のルーペ",
		ko = "감정인의 루페",
		pl = "Lupa rzeczoznawcy",
		ptBR = "Lupa do Avaliador",
		zhCN = "鉴定师的放大镜"
	},
	item_tuning_fork = {
		de = "Stimmgabel",
		en = "Камертон",
		es = "Diapasón",
		fr = "Diapason",
		ja = "音叉",
		ko = "소리굽쇠",
		pl = "Kamerton",
		ptBR = "Diapasão",
		zhCN = "音叉"
	},
	item_sodden_gauze = {
		de = "Durchnässter Verband",
		en = "Промокшая марля",
		es = "Gasa empapada",
		fr = "Bandages sanglants",
		ja = "湿った包帯",
		ko = "축축한 거즈",
		pl = "Namoczona gaza",
		ptBR = "Gaze Ensanguentada",
		zhCN = "湿纱布"
	},
	item_stage_mentor = {
		de = "Bühnenmentor",
		en = "Сценический наставник",
		es = "Mentor de fase",
		fr = "Mentor de scène",
		ja = "舞台監督",
		ko = "감독관",
		pl = "Mentor artystyczny",
		ptBR = "Mentor de Atuação",
		zhCN = "舞台教师"
	},
	item_rending_swipe = {
		de = "Zerfleischender Hieb",
		en = "Рвущий удар",
		es = "Golpe desgarrador",
		fr = "Coup déchirant",
		ja = "引き裂きの斬撃",
		ko = "강력한 베기",
		pl = "Rozdzierający cios",
		ptBR = "Golpe Dilacerante",
		zhCN = "撕裂劈斩"
	},
	item_map = {
		de = "Karte",
		en = "Карта",
		es = "Mapa",
		fr = "Carte",
		ja = "地図",
		ko = "지도",
		pl = "Mapa",
		ptBR = "Mapa",
		zhCN = "地图"
	},
	item_grisly_trophy = {
		de = "Grausige Trophäe",
		en = "Жуткий трофей",
		es = "Trofeo espeluznante",
		fr = "Trophée macabre",
		ja = "不気味な戦利品",
		ko = "소름 끼치는 전리품",
		pl = "Makabryczne trofeum",
		ptBR = "Troféu Horripilante",
		zhCN = "诡异战利品"
	},
	item_hand_wraps = {
		de = "Handbandagen",
		en = "Кистевые бинты",
		es = "Vendajes para manos",
		fr = "Bandages de mains",
		ja = "ハンドラップ",
		ko = "손목 싸개",
		pl = "Owijki na ręce",
		ptBR = "Bandagens de Mão",
		zhCN = "手绑带"
	},
	item_crouch = {
		de = "Ducken",
		en = "Пригнуться",
		es = "De rodillas",
		fr = "Génuflexion",
		ja = "しゃがみ",
		ko = "웅크리기",
		pl = "Kucnięcie",
		ptBR = "Agachar",
		zhCN = "下蹲"
	},
	item_bloody_quill = {
		de = "Blutiger Federkiel",
		en = "Кровавое перо",
		es = "Pluma sangrienta",
		fr = "Plume ensanglantée",
		ja = "血まみれの羽ペン",
		ko = "피 묻은 깃펜",
		pl = "Krwawe pióro",
		ptBR = "Pena Sangrenta",
		zhCN = "染血羽毛笔"
	},
	item_forbidden_scroll = {
		de = "Verbotene Schriftrolle",
		en = "Запретный свиток",
		es = "Pergamino prohibido",
		fr = "Parchemin interdit",
		ja = "禁断の巻物",
		ko = "금지된 두루마리",
		pl = "Zakazany zwój",
		ptBR = "Pergaminho Proibido",
		zhCN = "禁忌卷轴"
	},
	item_lost_tome = {
		de = "Verschollener Foliant",
		en = "Утерянный фолиант",
		es = "Libro perdido",
		fr = "Tome perdu",
		ja = "失われた書物",
		ko = "잊혀진 책",
		pl = "Zaginiony tom",
		ptBR = "Tomo Perdido",
		zhCN = "失落之书"
	},
	item_mage_armor = {
		de = "Magierrüstung",
		en = "Магическая броня",
		es = "Armadura de mago",
		fr = "Armure de mage",
		ja = "魔術師の鎧",
		ko = "마법사의 갑옷",
		pl = "Zbroja maga",
		ptBR = "Armadura de Mago",
		zhCN = "法师护甲"
	},
	item_blood_bond = {
		de = "Blutsband",
		en = "Кровная связь",
		es = "Vínculo de sangre",
		fr = "Lien de sang",
		ja = "血の契約",
		ko = "피의 계약",
		pl = "Więź krwi",
		ptBR = "Vínculo Sanguíneo",
		zhCN = "血之契约"
	},
	item_empty_bowl = {
		de = "Leere Schale",
		en = "Пустая чаша",
		es = "Recipiente vacío",
		fr = "Bol vide",
		ja = "空の器",
		ko = "빈 그릇",
		pl = "Pusta miska",
		ptBR = "Tigela Vazia",
		zhCN = "空碗"
	},
	item_rampage = {
		de = "Wüten",
		en = "Неистовство",
		es = "Desenfreno",
		fr = "Folie furieuse",
		ja = "暴走",
		ko = "광란",
		pl = "Szał",
		ptBR = "Fúria",
		zhCN = "狂暴"
	},
	item_cheap_rations = {
		de = "Billige Verpflegung",
		en = "Дешевый паек",
		es = "Raciones baratas",
		fr = "Rations bon marché",
		ja = "粗末な配給",
		ko = "저렴한 식량",
		pl = "Tanie racje",
		ptBR = "Rações Baratas",
		zhCN = "廉价军粮"
	},
	item_conscription_order = {
		de = "Einberufungsbefehl",
		en = "Приказ о призыве",
		es = "Orden de reclutamiento",
		fr = "Ordre de conscription",
		ja = "徴兵令",
		ko = "징집 명령",
		pl = "Pobór",
		ptBR = "Ordem de Recrutamento",
		zhCN = "征兵令"
	},
	item_coup_de_grace = {
		de = "Gnadenstoß",
		en = "Добивающий удар",
		es = "Golpe de gracia",
		fr = "Coup de grâce",
		ja = "とどめの一撃",
		ko = "결정적 한방",
		pl = "Coup de grace",
		ptBR = "Golpe de Misericórdia",
		zhCN = "剜心一击"
	},
	item_weakness_identified = {
		de = "Schwäche erkannt",
		en = "Выявленная слабость",
		es = "Debilidad identificada",
		fr = "Identification des faiblesses",
		ja = "弱点特定",
		ko = "약점 확인",
		pl = "Odkryta słabość",
		ptBR = "Fraqueza Identificada",
		zhCN = "知己知彼"
	},
	item_coin_pouch = {
		de = "Münzbeutel",
		en = "Кошель с монетами",
		es = "Bolsa de monedas",
		fr = "Bourse de pièces",
		ja = "小銭入れ",
		ko = "동전 주머니",
		pl = "Sakiewka",
		ptBR = "Bolsa de Moedas",
		zhCN = "零钱袋"
	},
	item_syringe = {
		de = "Spritze",
		en = "Шприц",
		es = "Jeringuilla",
		fr = "Seringue",
		ja = "注射器",
		ko = "주사",
		pl = "Strzykawka",
		ptBR = "Seringa",
		zhCN = "注射器"
	},
	item_brotherly_sacrifice = {
		de = "Brüderliche Aufopferung",
		en = "Братская жертва",
		es = "Sacrificio fraternal",
		fr = "Sacrifice fraternel",
		ja = "同胞の犠牲",
		ko = "형제의 희생",
		pl = "Braterskie poświęcenie",
		ptBR = "Sacrifício Fraternal",
		zhCN = "两肋插刀"
	},
	item_flailing_swipes = {
		de = "Dreschende Hiebe",
		en = "Беспорядочные взмахи",
		es = "Mangual",
		fr = "Frappes allégées",
		ja = "無茶な強打",
		ko = "마구잡이 공격",
		pl = "Zamaszyste ciosy",
		ptBR = "Golpes Inquietos",
		zhCN = "疯狂乱挥"
	},
	item_blighted_roots = {
		de = "Verdorbene Wurzeln",
		en = "Порченые корни",
		es = "Raíces de plaga",
		fr = "Racines gangrenées",
		ja = "枯れた根",
		ko = "말라죽은 뿌리",
		pl = "Przeklęte korzenie",
		ptBR = "Raízes Frágeis",
		zhCN = "枯树根"
	},
	item_ash_husk = {
		de = "Aschehülle",
		en = "Пепельная оболочка",
		es = "Cenizas",
		fr = "Enveloppe cendreuse",
		ja = "灰の抜け殻",
		ko = "잿더미",
		pl = "Skorupa popiołu",
		ptBR = "Casca Queimada",
		zhCN = "余烬"
	},
	item_shacklevines = {
		de = "Fesselranke",
		en = "Лозы-оковы",
		es = "Cadenas de vid",
		fr = "Entraves végétales",
		ja = "束縛するツル",
		ko = "덩굴 족쇄",
		pl = "Krępujące pnącza",
		ptBR = "Videiras Aprisionadoras",
		zhCN = "藤蔓镣铐"
	},
	item_iron_shroud = {
		de = "Eisernes Tuch",
		en = "Железный саван",
		es = "Mortaja de hierro",
		fr = "Linceul de fer",
		ja = "鉄の衣",
		ko = "강철 수의",
		pl = "Żelazny całun",
		ptBR = "Mortalha de Ferro",
		zhCN = "钢铁裹尸布"
	},
	item_burial_rites = {
		de = "Bestattungsrituale",
		en = "Погребальные обряды",
		es = "Ritos funerarios",
		fr = "Rites funéraires",
		ja = "埋葬の儀式",
		ko = "장례식",
		pl = "Obrzęd pogrzebowy",
		ptBR = "Ritos de Sepultamento",
		zhCN = "埋葬仪式"
	},
	item_zealots_fury = {
		de = "Wut des Fanatikers",
		en = "Ярость фанатика",
		es = "Furia de fanático",
		fr = "Fureur du zélote",
		ja = "狂信者の憤怒",
		ko = "광신도의 분노",
		pl = "Furia fanatyka",
		ptBR = "Fúria do Fanatismo",
		zhCN = "狂信徒之怒"
	},
	item_overseers_whip = {
		de = "Peitsche des Aufsehers",
		en = "Кнут надсмотрщика",
		es = "Látigo de supervisor",
		fr = "Fouet du contremaître",
		ja = "監視者の鞭",
		ko = "감시자의 채찍",
		pl = "Bicz nadzorcy",
		ptBR = "Chicote do Capataz",
		zhCN = "监工之鞭"
	},
	item_poise = {
		de = "Gelassenheit",
		en = "Самообладание",
		es = "Aplomo",
		fr = "Assurance",
		ja = "平静",
		ko = "균형",
		pl = "Zimna krew",
		ptBR = "Estabilidade",
		zhCN = "泰然自若"
	},
	item_whetstone = {
		de = "Wetzstein",
		en = "Точильный камень",
		es = "Piedra de afilar",
		fr = "Pierre à affûter",
		ja = "砥石",
		ko = "숫돌",
		pl = "Osełka",
		ptBR = "Pedra de Amolar",
		zhCN = "磨刀石"
	},
	item_inquisitors_bounty = {
		de = "Kopfgeld des Inquisitors",
		en = "Награда инквизитора",
		es = "Botín de inquisidor",
		fr = "Générosité de l’Inquisiteur",
		ja = "尋問者の報奨",
		ko = "재판관의 하사품",
		pl = "Nagroda inkwizytora",
		ptBR = "Recompensa do Inquisidor",
		zhCN = "审判官的赏金"
	},
	item_liquid_courage = {
		de = "Flüssiger Mut",
		en = "Жидкая храбрость",
		es = "Coraje líquido",
		fr = "Courage liquide",
		ja = "勇気の液体",
		ko = "호기",
		pl = "Płynna odwaga",
		ptBR = "Coragem Líquida",
		zhCN = "液态勇气"
	},
	item_parting_gift = {
		de = "Abschiedsgeschenk",
		en = "Прощальный дар",
		es = "Regalo de despedida",
		fr = "Cadeau d’adieu",
		ja = "餞別",
		ko = "작별 선물",
		pl = "Pożegnalny podarunek",
		ptBR = "Presente de Despedida",
		zhCN = "饯别礼"
	},
	item_powder_keg = {
		de = "Pulverfass",
		en = "Пороховая бочка",
		es = "Barril de pólvora",
		fr = "Tonneau de poudre",
		ja = "火薬樽",
		ko = "화약통",
		pl = "Beczka prochu",
		ptBR = "Barril de Pólvora",
		zhCN = "火药桶"
	},
	item_clock = {
		de = "Uhr",
		en = "Часы",
		es = "Reloj",
		fr = "Horloge",
		ja = "時計",
		ko = "시계",
		pl = "Zegar",
		ptBR = "Relógio",
		zhCN = "时钟"
	},
	item_broken_clock = {
		de = "Zerbrochene Uhr",
		en = "Сломанные часы",
		es = "Reloj roto",
		fr = "Horloge brisée",
		ja = "壊れた時計",
		ko = "부서진 시계",
		pl = "Zepsuty zegar",
		ptBR = "Relógio Quebrado",
		zhCN = "坏时钟"
	},
	item_charons_obol = {
		de = "Charonspfennig",
		en = "Обол Харона",
		es = "Óbolo de Caronte",
		fr = "Obole de Charon",
		ja = "カロンの硬貨",
		ko = "나루터지기의 은화",
		pl = "Obol Charona",
		ptBR = "Donativo de Charon",
		zhCN = "卡戎的摆渡费"
	},
	item_charons_tongue = {
		de = "Charonszunge",
		en = "Язык Харона",
		es = "Lengua de Caronte",
		fr = "Langue de Charon",
		ja = "カロンの舌",
		ko = "나루터지기의 혀",
		pl = "Język Charona",
		ptBR = "Língua de Charon",
		zhCN = "卡戎之舌"
	},
	item_echoing_ward = {
		de = "Widerhallende Wache",
		en = "Эхо-оберег",
		es = "Protección con eco",
		fr = "Écho protecteur",
		ja = "木霊する守護",
		ko = "퍼져나가는 보호",
		pl = "Echa ochrony",
		ptBR = "Proteção Ecoante",
		zhCN = "守护回声"
	},
	item_conflagration = {
		de = "Feuersbrunst",
		en = "Пожарище",
		es = "Conflagración",
		fr = "Embrasement",
		ja = "大火",
		ko = "대화재",
		pl = "Pożoga",
		ptBR = "Conflagração",
		zhCN = "燃烧殆尽"
	},
	item_grasping_creepers = {
		de = "Schlingende Ranken",
		en = "Цепкие лозы",
		es = "Agarraderas firmes",
		fr = "Racines suffocantes",
		ja = "絡みつくツル",
		ko = "전이",
		pl = "Pochwycające pnącza",
		ptBR = "Videiras Agarradoras",
		zhCN = "临死挣扎"
	},
	item_desert_winds = {
		de = "Wüstenwinde",
		en = "Пустынные ветра",
		es = "Viento del desierto",
		fr = "Vents du désert",
		ja = "砂漠の風",
		ko = "사막의 바람",
		pl = "Pustynne wiatry",
		ptBR = "Ventos Desérticos",
		zhCN = "沙漠风暴"
	},
	item_glowing_brand = {
		de = "Glühendes Mal",
		en = "Раскаленное клеймо",
		es = "Hierro candente",
		fr = "Fer rouge",
		ja = "燃える焼印",
		ko = "불타는 낙인",
		pl = "Świecące piętno",
		ptBR = "Ferrete",
		zhCN = "炽热烙印"
	},
	item_effluvial_fever = {
		de = "Drüsenfieber",
		en = "Миазменная лихорадка",
		es = "Fiebre de efluvios",
		fr = "Effluves fiévreuses",
		ja = "炎上する瘴気",
		ko = "지독한 열기",
		pl = "Gorączka rozkładu",
		ptBR = "Emanação de Febre",
		zhCN = "恶臭热疫"
	},
	item_smoldering_coal = {
		de = "Schwelende Kohle",
		en = "Тлеющий уголь",
		es = "Brasas calientes",
		fr = "Charbon ardent",
		ja = "くすぶる石炭",
		ko = "불타는 석탄",
		pl = "Tlące się węgle",
		ptBR = "Carvão Ardente",
		zhCN = "闷烧煤"
	},
	item_frostbite = {
		de = "Frostbeule",
		en = "Обморожение",
		es = "Congelamiento",
		fr = "Gelure",
		ja = "凍傷",
		ko = "동상",
		pl = "Odmrożenie",
		ptBR = "Congelamento",
		zhCN = "冻伤"
	},
	item_hoarfrost = {
		de = "Raureif",
		en = "Иней",
		es = "Escarcha",
		fr = "Givre",
		ja = "白霜",
		ko = "서리",
		pl = "Szron",
		ptBR = "Geada",
		zhCN = "白霜"
	},
	item_cold_touch = {
		de = "Kalte Berührung",
		en = "Холодное касание",
		es = "Roce frío",
		fr = "Toucher glacé",
		ja = "冷たい感触",
		ko = "차가운 손길",
		pl = "Lodowaty dotyk",
		ptBR = "Toque Gélido",
		zhCN = "寒冷之触"
	},
	item_snap_blizzard = {
		de = "Blitz-Blizzard",
		en = "Резкая метель",
		es = "Ventisca brusca",
		fr = "Blizzard soudain",
		ja = "瞬間吹雪",
		ko = "급속 눈보라",
		pl = "Nagła zamieć",
		ptBR = "Nevasca Súbita",
		zhCN = "骤雪风暴"
	},
	item_hail_shards = {
		de = "Hagelsplitter",
		en = "Осколки града",
		es = "Fragmentos de granizo",
		fr = "Éclats de grêle",
		ja = "あられの欠片",
		ko = "해일 조각",
		pl = "Okruchy gradu",
		ptBR = "Estilhaços de Granizo",
		zhCN = "冰雹碎片"
	},
	item_ice_pick = {
		de = "Eispickel",
		en = "Ледоруб",
		es = "Picahielo",
		fr = "Pic à glace",
		ja = "アイスピック",
		ko = "얼음 곡괭이",
		pl = "Czekan",
		ptBR = "Picareta de Gelo",
		zhCN = "冰镐"
	},
	item_hypothermia = {
		de = "Hypothermie",
		en = "Переохлаждение",
		es = "Hipotermia",
		fr = "Hypothermie",
		ja = "低体温症",
		ko = "저체온증",
		pl = "Hipotermia",
		ptBR = "Hipotermia",
		zhCN = "失温症"
	},
	item_chilling_scream = {
		de = "Eisiger Schrei",
		en = "Леденящий крик",
		es = "Grito helador",
		fr = "Cri glaçant",
		ja = "身も凍る叫び",
		ko = "차가운 외침",
		pl = "Straszliwy krzyk",
		ptBR = "Grito Resfriante",
		zhCN = "刺骨尖啸"
	},
	item_poison_tipped_arrow = {
		de = "Giftpfeil",
		en = "Отравленная стрела",
		es = "Flecha con punta envenenada",
		fr = "Flèche à pointe empoisonnée",
		ja = "毒の矢",
		ko = "독화살",
		pl = "Zatruta strzała",
		ptBR = "Flecha Envenenada",
		zhCN = "毒箭"
	},
	item_sludge_step = {
		de = "Schlammfuß",
		en = "Шаг по жиже",
		es = "Rastro enlodado",
		fr = "Traces boueuses",
		ja = "ぬかるんだ道",
		ko = "진흙 계단",
		pl = "Oszlamiony krok",
		ptBR = "Passo de Lodo",
		zhCN = "淤泥步"
	},
	item_bed_rest = {
		de = "Bettruhe",
		en = "Постельный режим",
		es = "Reposo absoluto",
		fr = "Repos au lit",
		ja = "絶対安静",
		ko = "요양",
		pl = "Rekonwalescencja",
		ptBR = "Repouso na Cama",
		zhCN = "卧床休养"
	},
	item_virulence = {
		de = "Virulenz",
		en = "Вирулентность",
		es = "Virulencia",
		fr = "Virulence",
		ja = "毒性",
		ko = "독성",
		pl = "Zajadłość",
		ptBR = "Virulência",
		zhCN = "毒力"
	},
	item_vile_belch = {
		de = "Abscheulicher Rülpser",
		en = "Гнусная отрыжка",
		es = "Eructo asqueroso",
		fr = "Vomi infect",
		ja = "下品なげっぷ",
		ko = "불쾌한 트림",
		pl = "Paskudne beknięcie",
		ptBR = "Vômito Vil",
		zhCN = "臭嗝"
	},
	item_putrid_bloom = {
		de = "Faulige Blüte",
		en = "Гнилостный цветок",
		es = "Florecimiento pútrido",
		fr = "Bourgeon putride",
		ja = "腐敗した花",
		ko = "썩은 꽃",
		pl = "Parszywy rozkwit",
		ptBR = "Floração Pútrida",
		zhCN = "腐臭之花"
	},
	item_mercy_kill = {
		de = "Gnadenstoß",
		en = "Удар милосердия",
		es = "Asesinato piadoso",
		fr = "Souffrances abrégées",
		ja = "情けの一撃",
		ko = "자비로운 일격",
		pl = "Zabójstwo z litości",
		ptBR = "Abate Misericordioso",
		zhCN = "怜悯处决"
	},
	item_dirty_blade = {
		de = "Schmutzige Klinge",
		en = "Грязный клинок",
		es = "Hoja sucia",
		fr = "Lame souillée",
		ja = "汚れた刃",
		ko = "더러운 검",
		pl = "Nieczyste ostrze",
		ptBR = "Lâmina Suja",
		zhCN = "污秽之刃"
	},
	item_rotborn = {
		de = "Fäulnisgeboren",
		en = "Рожденный гнилью",
		es = "Calavera podrida",
		fr = "Né de la Pourriture",
		ja = "腐った頭蓋骨",
		ko = "부패의 자손",
		pl = "Zrodzony ze zgnilizny",
		ptBR = "Nascido da Putrefação",
		zhCN = "腐裔"
	},
	item_controlled_decomposition = {
		de = "Kontrollierte Zersetzung",
		en = "Контролируемое разложение",
		es = "Descomposición controlada",
		fr = "Décomposition contrôlée",
		ja = "制御された分解",
		ko = "부패 제어",
		pl = "Kontrolowany rozkład",
		ptBR = "Decomposição Controlada",
		zhCN = "可控腐烂"
	},
	item_embalming_tools = {
		de = "Einbalsamierungswerkzeuge",
		en = "Инструменты бальзамировщика",
		es = "Herramientas de embalsamado",
		fr = "Outils d’embaumement",
		ja = "防腐用具",
		ko = "방부처리 도구",
		pl = "Sprzęt do balsamacji",
		ptBR = "Ferramentas de Embalsamamento",
		zhCN = "防腐工具"
	},
	item_putrid_detonation = {
		de = "Fäulnisdetonation",
		en = "Гнилостный взрыв",
		es = "Detonación pútrida",
		fr = "Détonation putride",
		ja = "腐敗の爆発",
		ko = "부패 폭발",
		pl = "Parszywa detonacja",
		ptBR = "Detonação Pútrida",
		zhCN = "腐臭爆炸"
	},
	item_fever_fury = {
		de = "Fieberwut",
		en = "Лихорадочная ярость",
		es = "Furia febril",
		fr = "Fureur fiévreuse",
		ja = "強烈な怒り",
		ko = "열병의 분노",
		pl = "Gorączkowa furia",
		ptBR = "Fúria Febril",
		zhCN = "热病狂怒"
	},
	item_septic_rush = {
		de = "Septischer Rausch",
		en = "Септический рывок",
		es = "Ajetreo séptico",
		fr = "Frappe septique",
		ja = "汚染の猛進",
		ko = "패혈 폭주",
		pl = "Nagła infekcja",
		ptBR = "Investida Séptica",
		zhCN = "脓毒冲刺"
	},
	item_funeral_censer = {
		de = "Leichenrauchfass",
		en = "Погребальное кадило",
		es = "Incensario funerario",
		fr = "Encensoir funéraire",
		ja = "弔いの香炉",
		ko = "장례식용 향로",
		pl = "Kadzielnica pogrzebowa",
		ptBR = "Turíbulo Funerário",
		zhCN = "葬礼香炉"
	},
	item_carrion_strike = {
		de = "Aas-Schlag",
		en = "Падальный удар",
		es = "Golpe carroñero",
		fr = "Frappe charognarde",
		ja = "腐敗攻撃",
		ko = "부패 공격",
		pl = "Uderzenie rozkładu",
		ptBR = "Golpe Repugnante",
		zhCN = "腐肉突袭"
	},
	item_spoiled_meat = {
		de = "Verdorbenes Fleisch",
		en = "Тухлое мясо",
		es = "Carne podrida",
		fr = "Viande avariée",
		ja = "腐った肉",
		ko = "썩은 고기",
		pl = "Gnijące mięso",
		ptBR = "Carne Podre",
		zhCN = "变质腐肉"
	},
	item_cross_contamination = {
		de = "Kreuzkontamination",
		en = "Перекрестное заражение",
		es = "Contaminación cruzada",
		fr = "Contamination croisée",
		ja = "交差汚染",
		ko = "교차 오염",
		pl = "Skażenie krzyżowe",
		ptBR = "Contaminação Cruzada",
		zhCN = "交叉污染"
	},
	item_psychoactive_fungus = {
		de = "Psychoaktiver Fungus",
		en = "Психоактивный гриб",
		es = "Moho psicoactivo",
		fr = "Champignon psychoactif",
		ja = "幻覚キノコ",
		ko = "향정신성 균류",
		pl = "Psychoaktywny grzyb",
		ptBR = "Fungo Psicoativo",
		zhCN = "致幻蘑菇"
	},
	item_shallow_grave = {
		de = "Flachgrab",
		en = "Неглубокая могила",
		es = "Tumba poco profunda",
		fr = "Tombe peu profonde",
		ja = "浅い墓",
		ko = "얕은 무덤",
		pl = "Płytki grób",
		ptBR = "Cova Rasa",
		zhCN = "浅坟"
	},
	item_black_ledger = {
		de = "Schwarzes Register",
		en = "Черный гроссбух",
		es = "Libro oscuro",
		fr = "Registre noir",
		ja = "黒の帳簿",
		ko = "검은색 장부",
		pl = "Czarna księga",
		ptBR = "Livro-Razão Sombrio",
		zhCN = "黑色账簿"
	},
	item_concentration = {
		de = "Konzentration",
		en = "Сосредоточенность",
		es = "Concentración",
		fr = "Concentration",
		ja = "集中",
		ko = "집중력",
		pl = "Skupienie",
		ptBR = "Concentração",
		zhCN = "专注"
	},
	item_malthusian_charts = {
		de = "Malthusische Aufzeichnungen",
		en = "Мальтузианские таблицы",
		es = "Gráficas malthusianas",
		fr = "Tableaux malthusiens",
		ja = "マルサス図表",
		ko = "맬더스 차트",
		pl = "Wykresy maltuzjańskie",
		ptBR = "Teoria Malthusiana",
		zhCN = "马尔萨斯模型"
	},
	item_survivors_guilt = {
		de = "Überlebendensyndrom",
		en = "Вина выжившего",
		es = "Culpa del superviviente",
		fr = "Culpabilité du survivant",
		ja = "生存者の罪悪感",
		ko = "생존자의 죄책감",
		pl = "Poczucie winy ocalałego",
		ptBR = "Culpa do Sobrevivente",
		zhCN = "幸存者内疚"
	},
	item_stunning_blow = {
		de = "Betäubender Hieb",
		en = "Оглушающий удар",
		es = "Golpe aturdidor",
		fr = "Frappe désarmante",
		ja = "行動不能の一撃",
		ko = "강력한 한방",
		pl = "Ogłuszający cios",
		ptBR = "Golpe Esplêndido",
		zhCN = "闷棍"
	},
	item_shadow_veil = {
		de = "Schattenmantel",
		en = "Теневая завеса",
		es = "Velo de sombras",
		fr = "Voile d’ombre",
		ja = "影のベール",
		ko = "그림자 장막",
		pl = "Cienista zasłona",
		ptBR = "Véu das Sombras",
		zhCN = "暗影面纱"
	},
	item_spectacles = {
		de = "Brille",
		en = "Очки",
		es = "Gafas",
		fr = "Lunettes",
		ja = "眼鏡",
		ko = "렌즈",
		pl = "Okulary",
		ptBR = "Óculos",
		zhCN = "眼镜"
	},
	item_counter_attack = {
		de = "Konter",
		en = "Контратака",
		es = "Contrataque",
		fr = "Contre-attaque",
		ja = "報復",
		ko = "반격",
		pl = "Kontratak",
		ptBR = "Contra-Ataque",
		zhCN = "反制"
	},
	item_bloodlust = {
		de = "Blutrausch",
		en = "Кровожадность",
		es = "Sed de sangre",
		fr = "Soif de sang",
		ja = "血の渇き",
		ko = "피의 굶주림",
		pl = "Żądza krwi",
		ptBR = "Sede de Sangue",
		zhCN = "嗜血"
	},
	item_flickering_dagger = {
		de = "Flackerdolch",
		en = "Мерцающий кинжал",
		es = "Daga parpadeante",
		fr = "Dague scintillante",
		ja = "閃光の短剣",
		ko = "점멸하는 단검",
		pl = "Migoczący sztylet",
		ptBR = "Adaga Cintilante",
		zhCN = "闪光匕首"
	},
	item_disarming_slip = {
		de = "Entwaffnender Satz",
		en = "Обезоруживающий финт",
		es = "Resbalón desarmante",
		fr = "Esquive désarmante",
		ja = "武装解除技",
		ko = "무장해제 슬립",
		pl = "Rozbrajający ruch",
		ptBR = "Desarmamento Eficiente",
		zhCN = "顺手牵羊"
	},
	item_ethereal_form = {
		de = "Ätherische Form",
		en = "Эфирная форма",
		es = "Forma etérea",
		fr = "Forme éthérée",
		ja = "霊体",
		ko = "천상의 존재",
		pl = "Bezcielesna postać",
		ptBR = "Forma Etérea",
		zhCN = "灵体"
	},
	item_riposte = {
		de = "Konter",
		en = "Рипост",
		es = "Réplica",
		fr = "Riposte",
		ja = "反撃",
		ko = "대응",
		pl = "Riposta",
		ptBR = "Contra-Ataque",
		zhCN = "反击"
	},
	item_death_feint = {
		de = "Todesfinte",
		en = "Финт смерти",
		es = "Finta mortal",
		fr = "Mort feinte",
		ja = "死に際の陽動",
		ko = "거짓 죽음",
		pl = "Zwód śmierci",
		ptBR = "Enganando a Morte",
		zhCN = "濒死佯攻"
	},
	item_frayed_noose = {
		de = "Ausgefranste Schlinge",
		en = "Изношенная петля",
		es = "Soga raída",
		fr = "Nœud coulant effiloché",
		ja = "ほつれた首縄",
		ko = "해진 올가미",
		pl = "Postrzępiona pętla",
		ptBR = "Laço desgastado",
		zhCN = "磨损的绞索"
	},
	item_slippery = {
		de = "Glattschlüpfrig",
		en = "Скользкий",
		es = "Resbaladizo",
		fr = "Glissant",
		ja = "すべりやすい",
		ko = "미끄러운",
		pl = "Śliski",
		ptBR = "Escorregadio",
		zhCN = "滑溜的"
	},
	item_splinterthorns = {
		de = "Splitterdornen",
		en = "Осколочные шипы",
		es = "Espinas astilladas",
		fr = "Épines osseuses",
		ja = "トゲの破片",
		ko = "뼈 가시 파편",
		pl = "Ciernie",
		ptBR = "Lascas de Espinhos",
		zhCN = "破碎荆棘"
	},
	item_jagged_carapace = {
		de = "Stacheliger Panzer",
		en = "Зазубренный панцирь",
		es = "Caparazón dentado",
		fr = "Carapace épineuse",
		ja = "ギザギザの甲羅",
		ko = "들쭉날쭉한 껍질",
		pl = "Wyszczerbiony pancerz",
		ptBR = "Carapaça Entalhada",
		zhCN = "锯齿状的甲壳"
	},
	item_sapping_shards = {
		de = "Zerfressende Splitter",
		en = "Изнуряющие осколки",
		es = "Fragmentos debilitantes",
		fr = "Éclats affaiblissants",
		ja = "弱体化の欠片",
		ko = "굴식 조각",
		pl = "Wysysające kolce",
		ptBR = "Fragmentos de Seiva",
		zhCN = "削弱碎片"
	},
	item_bone_maiden = {
		de = "Knochige Jungfrau",
		en = "Костяная дева",
		es = "Doncella de hueso",
		fr = "Vierge d’ossements",
		ja = "ボーンメイデン",
		ko = "본 메이든",
		pl = "Kościana Dziewica",
		ptBR = "Donzela de Ossos",
		zhCN = "骨处女"
	},
	item_assassins_blade = {
		de = "Assassinenklinge",
		en = "Клинок убийцы",
		es = "Espada de asesino",
		fr = "Lame d’assassin",
		ja = "暗殺者の剣",
		ko = "암살자의 검",
		pl = "Ostrze zabójcy",
		ptBR = "Lâmina do Assassino",
		zhCN = "刺客之刃"
	},
	item_spite_barbs = {
		de = "Tückische Stacheln",
		en = "Шипы злобы",
		es = "Púas de rencor",
		fr = "Barbelures mortelles",
		ja = "怨念の矛先",
		ko = "가시 돋친 말",
		pl = "Kolce urazy",
		ptBR = "Farpas de Ódio",
		zhCN = "冷嘲热讽"
	},
	item_vulture = {
		de = "Geier",
		en = "Стервятник",
		es = "Buitre",
		fr = "Vautour",
		ja = "ハゲワシ",
		ko = "벌처",
		pl = "Sęp",
		ptBR = "Abutre",
		zhCN = "秃鹫"
	},
	item_oath_of_the_butcher = {
		de = "Eid des Schlächters",
		en = "Клятва мясника",
		es = "Juramento del carnicero",
		fr = "Serment du Boucher",
		ja = "虐殺者の誓い",
		ko = "도살자의 맹세",
		pl = "Przysięga Rzeźnika",
		ptBR = "Juramento do Açougueiro",
		zhCN = "屠夫之誓"
	},
	item_oath_of_the_myriad = {
		de = "Eid der Myriaden",
		en = "Клятва Мириады",
		es = "Juramento de la miríada",
		fr = "Serment de la Myriade",
		ja = "多衆の誓い",
		ko = "만인의 맹세",
		pl = "Przysięga Niezliczonych",
		ptBR = "Juramento do Miríade",
		zhCN = "万众之誓"
	},
	item_oath_of_the_tower = {
		de = "Eid des Turms",
		en = "Клятва Башни",
		es = "Juramento de la torre",
		fr = "Serment de la Tour",
		ja = "鉄壁の誓い",
		ko = "탑의 맹세",
		pl = "Przysięga Wieży",
		ptBR = "Juramento da Torre",
		zhCN = "高塔之誓"
	},
	item_oath_of_the_sapper = {
		de = "Eid des Pioniers",
		en = "Клятва сапера",
		es = "Juramento del zapador",
		fr = "Serment du Sapeur",
		ja = "工兵の誓い",
		ko = "공병의 맹세",
		pl = "Przysięga Wysysacza",
		ptBR = "Juramento do Sapador",
		zhCN = "工兵之誓"
	},
	item_oath_of_the_protector = {
		de = "Eid des Beschützers",
		en = "Клятва защитника",
		es = "Juramento del protector",
		fr = "Serment du Protecteur",
		ja = "守護者の誓い",
		ko = "수호자의 맹세",
		pl = "Przysięga Obrońcy",
		ptBR = "Juramento do Protetor",
		zhCN = "守护者之誓"
	},
	item_oath_of_the_brawler = {
		de = "Eid des Kettenhundes",
		en = "Клятва драчуна",
		es = "Juramento del matón",
		fr = "Serment du Bagarreur",
		ja = "乱暴者の誓い",
		ko = "싸움꾼의 맹세",
		pl = "Przysięga Awanturnika",
		ptBR = "Juramento do Brigão",
		zhCN = "地痞之誓"
	},
	item_oath_of_the_pugilist = {
		de = "Eid des Faustkämpfers",
		en = "Клятва кулачника",
		es = "Juramento del púgil",
		fr = "Serment du Pugiliste",
		ja = "拳闘士の誓い",
		ko = "권투사의 맹세",
		pl = "Przysięga Pięściarza",
		ptBR = "Juramento do Pugilista",
		zhCN = "拳斗士之誓"
	},
	item_oath_of_the_fletcher = {
		de = "Eid des Pfeilmachers",
		en = "Клятва мастера стрел",
		es = "Juramento del flechero",
		fr = "Serment du Fléchier",
		ja = "矢師の誓い",
		ko = "화살 장인의 맹세",
		pl = "Przysięga Wytwórcy Strzał",
		ptBR = "Juramento do Flecheiro",
		zhCN = "制箭人之誓"
	},
	item_oath_of_the_marksman = {
		de = "Eid des Schützen",
		en = "Клятва стрелка",
		es = "Juramento del tirador",
		fr = "Serment du Tireur d’élite",
		ja = "射手の誓い",
		ko = "명사수의 맹세",
		pl = "Przysięga Strzelca Wyborowego",
		ptBR = "Juramento do Atirador",
		zhCN = "神射手之誓"
	},
	item_oath_of_the_wizard = {
		de = "Eid des Hexers",
		en = "Клятва волшебника",
		es = "Juramento del mago",
		fr = "Serment du Magicien",
		ja = "魔術師の誓い",
		ko = "마술사의 맹세",
		pl = "Przysięga Czarodzieja",
		ptBR = "Juramento do Feiticeiro",
		zhCN = "巫师之誓"
	},
	item_oath_of_the_summoner = {
		de = "Eid des Beschwörers",
		en = "Клятва призывателя",
		es = "Juramento del invocador",
		fr = "Serment de l’Invocateur",
		ja = "召喚士の誓い",
		ko = "소환사의 맹세",
		pl = "Przysięga Wzywającego",
		ptBR = "Juramento do Invocador",
		zhCN = "召唤师之誓"
	},
	item_oath_of_eruption = {
		de = "Eid der Eruption",
		en = "Клятва извержения",
		es = "Juramento de erupción",
		fr = "Serment de l’Éruption",
		ja = "噴火の誓い",
		ko = "분출의 맹세",
		pl = "Przysięga Erupcji",
		ptBR = "Juramento da Erupção",
		zhCN = "爆发之誓"
	},
	item_oath_of_cataclysm = {
		de = "Eid der Verheerung",
		en = "Клятва катаклизма",
		es = "Juramento de cataclismo",
		fr = "Serment du Cataclysme",
		ja = "災厄の誓い",
		ko = "대재앙의 맹세",
		pl = "Przysięga Kataklizmu",
		ptBR = "Juramento do Cataclismo",
		zhCN = "天灾之誓"
	},
	item_oath_of_the_thespian = {
		de = "Eid des Mimen",
		en = "Клятва лицедея",
		es = "Juramento del actor",
		fr = "Serment de l’Artiste",
		ja = "役者の誓い",
		ko = "배우의 맹세",
		pl = "Przysięga Aktora",
		ptBR = "Juramento do Ator",
		zhCN = "演员之誓"
	},
	item_oath_of_the_brigand = {
		de = "Eid des Briganten",
		en = "Клятва разбойника",
		es = "Juramento del bandolero",
		fr = "Serment du Brigand",
		ja = "盗賊の誓い",
		ko = "도적의 맹세",
		pl = "Przysięga Bandyty",
		ptBR = "Juramento do Bandido",
		zhCN = "匪盗之誓"
	},
	item_oath_of_the_conjurer = {
		de = "Eid des Zauberers",
		en = "Клятва чародея",
		es = "Juramento del ilusionista",
		fr = "Serment du Conjurateur",
		ja = "手品師の誓い",
		ko = "마법사의 맹세",
		pl = "Przysięga Przywoływacza",
		ptBR = "Juramento do Conjurador",
		zhCN = "魔术师之誓"
	},
	item_oath_of_the_wild = {
		de = "Eid der Wildnis",
		en = "Клятва дикости",
		es = "Juramento de lo salvaje",
		fr = "Serment du Sauvage",
		ja = "野性の誓い",
		ko = "야생의 맹세",
		pl = "Przysięga Dziczy",
		ptBR = "Juramento da Natureza",
		zhCN = "荒野之誓"
	},
	item_oath_of_the_reaper = {
		de = "Eid des Sensenmanns",
		en = "Клятва жнеца",
		es = "Juramento del segador",
		fr = "Serment de la Faucheuse",
		ja = "死神の誓い",
		ko = "사신의 맹세",
		pl = "Przysięga Żniwiarza",
		ptBR = "Juramento do Ceifador",
		zhCN = "死神之誓"
	},
	unit_name_swordsman = {
		de = "Grobian",
		en = "Мужлан",
		es = "Patán",
		fr = "Sabreur",
		ja = "暴漢",
		ko = "졸병",
		pl = "Kmiotek",
		ptBR = "Camponês",
		zhCN = "暴民"
	},
	unit_description_swordsman = {
		de = "Basis-Nahkampfeinheit.",
		en = "Базовый боец ближнего боя.",
		es = "Unidad cuerpo a cuerpo básica.",
		fr = "Unité au corps-à-corps de base.",
		ja = "基本の近接ユニット。 ",
		ko = "기본적인 근접 공격 유닛입니다.",
		pl = "Podstawowa jednostka walki wręcz.",
		ptBR = "Unidade corpo a corpo básica.",
		zhCN = "基本近战单位。 "
	},
	unit_name_archer = {
		de = "Bogenschütze",
		en = "Лучник",
		es = "Arquero",
		fr = "Archer",
		ja = "弓術士",
		ko = "궁수",
		pl = "Łucznik",
		ptBR = "Arqueiro",
		zhCN = "弓兵"
	},
	unit_description_archer = {
		de = "Basis-Fernkampfeinheit.",
		en = "Базовый боец дальнего боя.",
		es = "Unidad a distancia básica.",
		fr = "Unité à distance de base.",
		ja = "基本の遠隔ユニット。 ",
		ko = "기본적인 원거리 공격 유닛입니다.",
		pl = "Podstawowa jednostka dystansowa.",
		ptBR = "Unidade à distância básica.",
		zhCN = "基本远程单位。 "
	},
	unit_description_archer3 = {
		de = "Unscheinbare Fernkampfeinheit. Schießt drei Pfeile ab.",
		en = "Базовый боец дальнего боя. Выпускает три стрелы.",
		es = "Unidad a distancia básica. Dispara 3 flechas.",
		fr = "Unité à distance de base. Tire trois flèches.",
		ja = "基本の遠隔ユニット。 弓を3本発射する。 ",
		ko = "기본적인 원거리 공격 유닛입니다. 3발의 화살을 발사합니다.",
		pl = "Podstawowa jednostka dystansowa. Wystrzeliwuje trzy strzały.",
		ptBR = "Unidade à distância básica. Dispara três flechas.",
		zhCN = "基本远程单位。 一次射3支箭。 "
	},
	unit_name_pikeman = {
		de = "Pikenier",
		en = "Пикинер",
		es = "Piquero",
		fr = "Lancier",
		ja = "槍兵",
		ko = "창병",
		pl = "Włócznik",
		ptBR = "Lanceiro",
		zhCN = "枪兵"
	},
	unit_description_pikeman = {
		de = "Nahkampfeinheit mit großer Reichweite und hohem Rückstoß. Fügt bei einem Treffer einen Stapel <color=highlight>Verwurzelt</color> <img=stack_icons:rooted,icon_size/> hinzu.",
		en = "Боец ближнего боя с большой досягаемостью и мощным отбрасыванием. При попадании накладывает один эффект <color=highlight>Обездвиживания</color> <img=stack_icons:rooted,icon_size/>.",
		es = "Unidad cuerpo a cuerpo de largo alcance con mucho retroceso. Al golpear, añade una acumulación de <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/>.",
		fr = "Unité au corps-à-corps à longue portée infligeant un recul important. À l’impact, ajoute un cumul d’<color=highlight>Immobilisation</color> <img=stack_icons:rooted,icon_size/>.",
		ja = "高いノックバック能力を持つ、 長距離の近接ユニット。 命中時、 <color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>のスタックを追加する。 ",
		ko = "원거리에서 싸우는 근접 공격 유닛이며 높은 넉백효과를 갖고 있습니다. 공격 시, <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 스택이 추가됩니다.",
		pl = "Dalekozasięgowa jednostka walki wręcz o wysokim odrzucie. Przy trafieniu zadaje punkt efektu <color=highlight>zakorzenienie</color> <img=stack_icons:rooted,icon_size/>.",
		ptBR = "Unidade corpo a corpo de longo alcance com um grande empurrão. Ao acertar, adiciona um ponto acumulado de <color=highlight>Enraizado</color> <img=stack_icons:rooted,icon_size/>.",
		zhCN = "长距离近战单位， 高概率击退敌人。 命中时， 施加1层<color=highlight>定身</color> <img=stack_icons:rooted,icon_size/> 状态。 "
	},
	unit_name_retiarius = {
		de = "Retiarius",
		en = "Ретиарий",
		es = "Reciario",
		fr = "Rétiaire",
		ja = "網闘士",
		ko = "레티아리우스",
		pl = "Sieciarz",
		ptBR = "Reciário",
		zhCN = "网斗士"
	},
	unit_description_retiarius = {
		de = "Fernkampfeinheit mit geringer Rüstung, aber hoher Ausweich-Chance. Bei Treffern fügt sie einen Stapel <color=highlight>Verwurzelt</color> <img=stack_icons:rooted,icon_size/> zu.",
		en = "Боец дальнего боя с низкой бронёй, но высокой вероятностью уклонения. При попадании накладывает один эффект <color=highlight>Обездвиживания</color> <img=stack_icons:rooted,icon_size/>.",
		es = "Unidad a distancia con poca armadura pero una alta probabilidad de esquiva. Al golpear, añade una acumulación de <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/>.",
		fr = "Unité à distance disposant de peu d’armure mais d’une probabilité d’esquive élevée. Lorsqu’il touche sa cible, applique un cumul d’<color=highlight>Immobilisation</color> <img=stack_icons:rooted,icon_size/>.",
		ja = "アーマーは少ないが、 回避率に優れている遠隔ユニット。 命中時、 <color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>のスタックを追加する。 ",
		ko = "낮은 방어력을 가진 원거리 유닛이지만 높은 회피 능력을 가졌습니다. 공격 명중 시, <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 스택이 추가됩니다.",
		pl = "Jednostka dystansowa z niskim pancerzem, ale wysoką szansą na unik. Przy trafieniu zadaje punkt efektu <color=highlight>zakorzenienie</color> <img=stack_icons:rooted,icon_size/>.",
		ptBR = "Unidade à distância com pouca armadura, mas com uma alta chance de esquiva. Ao acertar, adiciona um ponto de <color=highlight>Enraizado</color> <img=stack_icons:rooted,icon_size/>.",
		zhCN = "远程单位， 低护甲， 但闪避率高。 命中时， 施加1层<color=highlight>定身</color> <img=stack_icons:rooted,icon_size/> 状态。 "
	},
	unit_description_retiarius3 = {
		de = "Fernkampfeinheit mit geringer Rüstung, aber hoher Ausweich-Chance. Bei Treffern fügt sie einen Stapel <color=highlight>Verwurzelt</color> <img=stack_icons:rooted,icon_size/> und <color=highlight>Schwäche</color> <img=stack_icons:feeble,icon_size/> zu.",
		en = "Боец дальнего боя с низкой бронёй, но высокой вероятностью уклонения. При попадании накладывает один эффект <color=highlight>Обездвиживания</color> <img=stack_icons:rooted,icon_size/> и <color=highlight>Слабости</color> <img=stack_icons:feeble,icon_size/>.",
		es = "Unidad a distancia con poca armadura pero una alta probabilidad de esquiva. Al golpear, añade una acumulación de <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/> y de <color=highlight>debilidad</color> <img=stack_icons:feeble,icon_size/>.",
		fr = "Unité à distance disposant de peu d’armure mais d’une probabilité d’esquive élevée. Lorsqu’il touche sa cible, applique un cumul d’<color=highlight>Immobilisation</color> <img=stack_icons:rooted,icon_size/> et d’<color=highlight>Affaiblissement</color> <img=stack_icons:feeble,icon_size/>.",
		ja = "アーマーは少ないが、 回避率に優れている遠隔ユニット。 命中時、 <color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>と<color=highlight>非力</color> <img=stack_icons:feeble,icon_size/>のスタックを追加する。 ",
		ko = "낮은 방어력을 가진 원거리 유닛이지만 높은 회피 능력을 가졌습니다. 공격 명중 시, <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 및 <color=highlight>취약</color> <img=stack_icons:feeble,icon_size/> 스택이 추가됩니다.",
		pl = "Jednostka dystansowa z niskim pancerzem, ale wysoką szansą na unik. Przy trafieniu zadaje punkt efektu <color=highlight>zakorzenienie</color> <img=stack_icons:rooted,icon_size/> i <color=highlight>bezsilność</color> <img=stack_icons:feeble,icon_size/>.",
		ptBR = "Unidade à distância com pouca armadura, mas com uma alta chance de esquiva. Ao acertar, adiciona um ponto de <color=highlight>Enraizado</color> <img=stack_icons:rooted,icon_size/> e <color=highlight>Fracote</color> <img=stack_icons:feeble,icon_size/>.",
		zhCN = "远程单位， 低护甲， 但闪避率高。 命中时， 施加1层<color=highlight>定身</color> <img=stack_icons:rooted,icon_size/> 和<color=highlight>虚弱</color> <img=stack_icons:feeble,icon_size/> 状态。 "
	},
	unit_name_cleric = {
		de = "Kleriker",
		en = "Клирик",
		es = "Clérigo",
		fr = "Clerc",
		ja = "聖職者",
		ko = "성직자",
		pl = "Kapłan",
		ptBR = "Clérigo",
		zhCN = "祭司"
	},
	unit_description_cleric = {
		de = "Heilt die nächstgelegene verwundete, verbündete Einheit. Die Meng der Heilung skaliert mit dem Schaden.",
		en = "Исцеляет ближайшего раненого союзника. Сила исцеления зависит от урона.",
		es = "Cura al aliado herido más cercano. La cantidad de curación aumenta con el daño.",
		fr = "Soigne l’unité alliée blessée la plus proche. La quantité de soins dépend des dégâts reçus.",
		ja = "負傷した味方ユニットを回復する。 回復量はダメージに比例する。 ",
		ko = "가장 가까이에 있는 다친 아군을 치료합니다. 치료하는 수치는 공격력에 비례합니다.",
		pl = "Leczy najbliższą ranną jednostkę. Stopień wyleczenia skaluje się wraz z obrażeniami.",
		ptBR = "Cura a unidade aliada ferida mais próxima. A quantidade de cura se escala com o dano.",
		zhCN = "治疗最近的受伤友军单位。 治疗量与伤害成正比。 "
	},
	unit_description_cleric3 = {
		de = "Heilt mehrere verbündete Einheiten in der Nähe. Die Menge der Heilung skaliert mit dem Schaden. <color=crit>Krit- Treffer</color> <img=damage_icon:icon_crit,icon_size/> gewähren 1 Stapel <color=highlight>Unverwundbarkeit</color> <img=stack_icons:invulnerability,icon_size/>.",
		en = "Исцеляет нескольких ближайших союзников. Сила исцеления зависит от урона. <color=crit>Криты</color> <img=damage_icon:icon_crit,icon_size/> даруют цели один эффект <color=highlight>Неуязвимости</color> <img=stack_icons:invulnerability,icon_size/>.",
		es = "Cura a varios aliados heridos cercanos. La cantidad de curación aumenta con el daño. Los <color=crit>críticos</color> <img=damage_icon:icon_crit,icon_size/> otorgan 1 acumulación de <color=highlight>invulnerabilidad</color> <img=stack_icons:invulnerability,icon_size/> a la unidad objetivo.",
		fr = "Soigne plusieurs unités alliées blessées à proximité. La quantité de soins dépend des dégâts reçus. Les <color=crit>coups critiques</color> <img=damage_icon:icon_crit,icon_size/> confèrent 1 cumul d’<color=highlight>Invulnérabilité</color> <img=stack_icons:invulnerability,icon_size/> à l’unité ciblée.",
		ja = "近くの味方ユニット複数体を回復する。 回復量はダメージに比例する。 <color=crit>クリティカル</color> <img=damage_icon:icon_crit,icon_size/>の場合、 対象のユニットに<color=highlight>無敵</color> <img=stack_icons:invulnerability,icon_size/>を1スタック与える。 ",
		ko = "가장 가까이에 있는 복수의 다친 아군을 치료합니다. 치료하는 수치는 공격력에 비례합니다. <color=crit>치명</color> <img=damage_icon:icon_crit,icon_size/>은 대상 유닛에게 1개의 <color=highlight>무적</color> <img=stack_icons:invulnerability,icon_size/>스택을 부여합니다.",
		pl = "Leczy pobliskie jednostki sojusznicze. To, w jakim stopniu je uleczy, skaluje się wraz z obrażeniami. <color=crit>Ciosy kryt.</color> <img=damage_icon:icon_crit,icon_size/> dają 1 pkt efektu <color=highlight>niewrażliwość</color> <img=stack_icons:invulnerability,icon_size/> celowi.",
		ptBR = "Cura diversas unidades aliadas nas proximidades. A quantidade de cura se escala com o dano. Os <color=crit>críticos</color> <img=damage_icon:icon_crit,icon_size/> concedem 1 ponto acumulado de <color=highlight>Invulnerabilidade</color> <img=stack_icons:invulnerability,icon_size/> para a unidade-alvo.",
		zhCN = "治疗附近多个友方单位。 治疗量与伤害成正比。 <color=crit>暴击</color> <img=damage_icon:icon_crit,icon_size/> 向目标单位施加1层<color=highlight>无敌</color> <img=stack_icons:invulnerability,icon_size/> 状态。 "
	},
	unit_name_tower_shield = {
		de = "Bollwerk",
		en = "Оплот",
		es = "Bastión",
		fr = "Rempart",
		ja = "防護兵",
		ko = "중갑병",
		pl = "Bastion",
		ptBR = "Baluarte",
		zhCN = "盾兵"
	},
	unit_description_tower_shield = {
		de = "Stark gepanzerte Nahkampfeinheit. Verursacht geringen Schaden mit dem Schildhieb-Angriff.",
		en = "Тяжело бронированный боец ближнего боя. Бьёт щитом и наносит немного урона.",
		es = "Unidad cuerpo a cuerpo con mucha armadura. Inflige poco daño con el ataque de golpe con escudo.",
		fr = "Unité au corps-à-corps lourdement blindée. Inflige des dégâts modérés en frappant avec son bouclier.",
		ja = "重武装の近接ユニット。 盾を叩きつける攻撃で、 小ダメージを与える。 ",
		ko = "중갑을 두른 근접 유닛입니다. 방패를 휘둘러 낮은 대미지를 줍니다.",
		pl = "Jednostka walki wręcz w ciężkiej zbroi. Zadaje niskie obrażenia, uderzając tarczą.",
		ptBR = "Unidade corpo a corpo muito blindada. Causa um baixo dano com um ataque de escudo.",
		zhCN = "重甲近战单位。 用盾牌猛击敌人， 造成少量伤害。 "
	},
	unit_description_tower_shield3 = {
		de = "Stark gepanzerte Nahkampfeinheit. Verursacht geringen Schaden mit dem Schildhieb-Angriff. Gewährt beim Tod allen verbündeten Einheiten 3 Stapel <color=highlight>Gepanzert</color> <img=stack_icons:shielded,icon_size/>.",
		en = "Тяжело бронированный боец ближнего боя. Бьёт щитом и наносит немного урона. При смерти дарует всем союзникам 3 эффекта <color=highlight>Защиты</color> <img=stack_icons:shielded,icon_size/>.",
		es = "Unidad cuerpo a cuerpo con mucha armadura. Inflige poco daño con el ataque de golpe con escudo. Al morir, otorga 3 acumulaciones de <color=highlight>escudo</color> <img=stack_icons:shielded,icon_size/> a todos los aliados.",
		fr = "Unité au corps-à-corps lourdement blindée. Inflige des dégâts modérés en frappant avec son bouclier. Lorsqu’il meurt, confère 3 cumuls de <color=highlight>Protégé</color> <img=stack_icons:shielded,icon_size/> à toutes les unités alliées.",
		ja = "重武装の近接ユニット。 盾を叩きつける攻撃で、 小ダメージを与える。 死亡時、 味方ユニット全員に<color=highlight>防護</color> <img=stack_icons:shielded,icon_size/>を3スタック与える。 ",
		ko = "중갑을 두른 근접 유닛입니다. 방패를 휘둘러 낮은 대미지를 줍니다. 사망 시, 모든 아군 유닛에게 <color=highlight>보호막</color> <img=stack_icons:shielded,icon_size/> 3 스택을 부여합니다.",
		pl = "Jednostka walki wręcz w ciężkiej zbroi. Zadaje niskie obrażenia, uderzając tarczą. Gdy ginie, daje 3 pkt efektu <color=highlight>tarcza</color> <img=stack_icons:shielded,icon_size/> wszystkim jednostkom sojuszniczym.",
		ptBR = "Unidade corpo a corpo muito blindada. Causa um baixo dano com um ataque de escudo. Ao morrer, concede 3 pontos acumulativos de <color=highlight>Blindado</color> <img=stack_icons:shielded,icon_size/> para todas as unidades aliadas.",
		zhCN = "重甲近战单位。 用盾牌猛击敌人， 造成少量伤害。 死亡时， 向所有友方单位施加3层<color=highlight>防护</color> <img=stack_icons:shielded,icon_size/> 状态。 "
	},
	unit_name_hurler = {
		de = "Schleuderer",
		en = "Метатель",
		es = "Lanzador",
		fr = "Caillasseur",
		ja = "投石者",
		ko = "돌팔매꾼",
		pl = "Miotacz",
		ptBR = "Arremessador",
		zhCN = "投手"
	},
	unit_description_hurler = {
		de = "Kleiner und schwacher Steinschleuderer. Hat nur zwei Stufen.",
		en = "Мелкий и слабый камнемёт. Имеет лишь два ранга.",
		es = "Unidad pequeña y débil que lanza piedras. Solo tiene 2 rangos.",
		fr = "Lanceur de pierres faible et de petite stature. N’évolue que sur deux niveaux.",
		ja = "石を投げる、 体が小さく虚弱なユニット。 ティアは2つしかない。 ",
		ko = "작고 약한 돌팔매꾼입니다. 2개의 티어만 존재합니다.",
		pl = "Mała i słaba jednostka rzucająca kamieniami. Ma tylko dwa poziomy.",
		ptBR = "Pequeno e fraco arremessador de pedras. Só tem dois níveis.",
		zhCN = "弱小无力的投石手。 最高升至2级。 "
	},
	unit_name_ballista = {
		de = "Balliste",
		en = "Баллиста",
		es = "Ballestero",
		fr = "Baliste",
		ja = "バリスタ兵",
		ko = "발리스타",
		pl = "Balista",
		ptBR = "Balista",
		zhCN = "弩炮手"
	},
	unit_description_ballista = {
		de = "Schwere Fernkampfeinheit, feuert langsam, richtet aber viel Schaden an.",
		en = "Тяжёлый боец дальнего боя: стреляет медленно, но наносит огромный урон.",
		es = "Unidad a distancia pesada. Sus ataques son lentos, pero infligen mucho daño.",
		fr = "Unité à distance lourde à la cadence de tir lente mais infligeant d’importants dégâts.",
		ja = "重装備の遠隔ユニット。 発射速度は遅いが、 大ダメージを与える。 ",
		ko = "강력한 원거리 공격 유닛으로, 발사속도는 느리지만 매우 강력한 대미지를 줍니다.",
		pl = "Ciężka jednostka dystansowa, strzela powoli, ale zadaje olbrzymie obrażenia.",
		ptBR = "Unidade à distância pesada, é lenta para disparar, mas causa muito dano.",
		zhCN = "重装远程单位， 射击速度慢， 但能造成大量伤害。 "
	},
	unit_description_ballista3 = {
		de = "Schwere Fernkampfeinheit, feuert langsam, richtet aber viel Schaden an. Geschosse <color=highlight>durchschlagen</color> gegnerische Einheiten.",
		en = "Тяжёлый боец дальнего боя: стреляет медленно, но наносит огромный урон. Его снаряды <color=highlight>пробивают</color> врагов насквозь.",
		es = "Unidad a distancia pesada. Sus ataques son lentos, pero infligen mucho daño. Los proyectiles <color=highlight>perforan</color> a los enemigos.",
		fr = "Unité à distance lourde à la cadence de tir lente mais infligeant d’importants dégâts. Les projectiles <color=highlight>transpercent</color> les unités ennemies.",
		ja = "重装備の遠隔ユニット。 発射速度は遅いが、 大ダメージを与える。 投射物は敵ユニットを<color=highlight>貫通</color>する。 ",
		ko = "강력한 원거리 공격 유닛으로, 발사속도는 느리지만 매우 강력한 대미지를 줍니다. 노포의 탄은 적 유닛들을 <color=highlight>관통</color>합니다.",
		pl = "Ciężka jednostka dystansowa, strzela powoli, ale zadaje olbrzymie obrażenia. Jej pociski <color=highlight>przebijają</color> jednostki wroga.",
		ptBR = "Unidade à distância pesada, é lenta para disparar, mas causa muito dano. Os projéteis <color=highlight>perfuram</color> as unidades inimigas.",
		zhCN = "重装远程单位， 射击速度慢， 但造成大量伤害。 弹药能使敌方单位<color=highlight>破甲</color>。 "
	},
	unit_name_petard = {
		de = "Petarde",
		en = "Подрывник",
		es = "Petardo",
		fr = "Bombie",
		ja = "爆破兵",
		ko = "자폭병",
		pl = "Petarda",
		ptBR = "Bombinha",
		zhCN = "炸药兵"
	},
	unit_description_petard = {
		de = "Explodiert in der Nähe eines Gegners und verursacht Flächenschaden.",
		en = "Взрывается рядом с врагом, нанося урон по площади.",
		es = "Explota cuando está cerca de un enemigo e inflige daño de área.",
		fr = "Explose à proximité d’un ennemi, infligeant des dégâts d’effet de zone.",
		ja = "敵の近くで爆発し、 範囲ダメージを与える。 ",
		ko = "적 근처에서 폭발하며, 범위 대미지를 줍니다.",
		pl = "Wybucha, gdy znajdzie się w pobliżu wroga, zadając obrażenia obszarowe.",
		ptBR = "Explode quando se aproximar de um inimigo, causando dano em sua área de efeito.",
		zhCN = "靠近敌方时爆炸， 造成范围伤害。 "
	},
	unit_description_petard2 = {
		de = "Explodiert in der Nähe eines Gegners und verursacht Flächenschaden. Betroffene Einheiten erhalten 1 Stapel <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/>",
		en = "Взрывается рядом с врагом, нанося урон по площади. Задетые цели получают 1 эффект <color=highlight>Горения</color> <img=stack_icons:burn,icon_size/>",
		es = "Explota cuando está cerca de un enemigo e inflige daño de área. Las unidades golpeadas sufren 1 acumulación de <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/>.",
		fr = "Explose à proximité d’un ennemi, infligeant des dégâts d’effet de zone. Les unités touchées obtiennent 1 cumul de <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/>.",
		ja = "敵の近くで爆発し、 範囲ダメージを与える。 衝撃を受けたユニットは、 <color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を1スタック獲得する。 ",
		ko = "적 근처에서 폭발하며, 범위 대미지를 눕니다. 폭발 범위에 있던 유닛들은 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 스택이 1 추가됩니다.",
		pl = "Wybucha, gdy znajdzie się w pobliżu wroga, zadając obrażenia obszarowe. Dotknięte jednostki otrzymują 1 pkt efektu <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/>",
		ptBR = "Explode quando se aproximar de um inimigo, causando dano em sua área de efeito. As unidades impactadas ganham 1 ponto acumulativo de <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/>",
		zhCN = "靠近敌方时爆炸， 造成范围伤害。 受到冲击的单位叠加1层<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 "
	},
	unit_name_carver = {
		de = "Schlitzer",
		en = "Резчик",
		es = "Trinchador",
		fr = "Trancheur",
		ja = "肉職人",
		ko = "조각가",
		pl = "Siepacz",
		ptBR = "Entalhador",
		zhCN = "切肉人"
	},
	unit_description_carver = {
		de = "Kleine und schwache Nahkampfeinheit. Hat nur zwei Stufen.",
		en = "Мелкий и слабый боец ближнего боя. Имеет лишь два ранга.",
		es = "Unidad cuerpo a cuerpo pequeña y débil. Solo tiene 2 rangos.",
		fr = "Unité au corps-à-corps faible et de petite stature. N’évolue que sur deux niveaux.",
		ja = "体が小さく、 虚弱な近接ユニット。 ティアは2つしかない。 ",
		ko = "작고 약한 근접 유닛입니다. 2개의 티어만 존재합니다.",
		pl = "Mała i słaba jednostka walki wręcz. Ma tylko dwa poziomy.",
		ptBR = "Unidade corpo a corpo pequena e fraca. Só tem dois níveis.",
		zhCN = "弱小无力的近战单位。 最高升至2级。 "
	},
	unit_name_juggernaut = {
		de = "Schreckensschlägel",
		en = "Жутомолот",
		es = "Gigante",
		fr = "Colosse",
		ja = "棍棒使い",
		ko = "공포의 망치",
		pl = "Bydlak",
		ptBR = "Brutamonte",
		zhCN = "蛮兵"
	},
	unit_description_juggernaut = {
		de = "Hohes Leben und hoher Schaden, aber sehr langsame Angriffsrate.",
		en = "Обладает большим запасом здоровья и сокрушительным уроном, но атакует очень медленно.",
		es = "Unidad con mucha salud y mucho daño, pero con ataques muy lentos.",
		fr = "PV et dégâts élevés, mais vitesse d’attaque très lente.",
		ja = "HPと与ダメージが多いが、 攻撃速度は非常に遅い。 ",
		ko = "높은 체력과 높은 공격력을 가졌지만, 공격 속도가 느립니다.",
		pl = "Ma dużo zdrowia i zadaje imponujące obrażenia, ale atakuje bardzo wolno.",
		ptBR = "Saúde e dano são altos, mas tem uma frequência de ataque muito lenta.",
		zhCN = "高生命值， 高伤害， 但攻击速度极慢。 "
	},
	unit_description_juggernaut3 = {
		de = "Hohes Leben und hoher Schaden, aber sehr langsame Angriffsrate. Angriffe verursachen Flächenschaden.",
		en = "Обладает большим запасом здоровья и сокрушительным уроном, но атакует очень медленно. Его удары наносят урон по площади.",
		es = "Unidad con mucha salud y mucho daño, pero con ataques muy lentos. Sus ataques infligen daño de área.",
		fr = "PV et dégâts élevés, mais vitesse d’attaque très lente. Les attaques infligent des dégâts d’effet de zone.",
		ja = "HPと与ダメージが多いが、 攻撃速度は非常に遅い。 範囲ダメージを与える。 ",
		ko = "높은 체력과 높은 공격력을 가졌지만, 공격 속도가 느립니다. 범위 대미지를 줍니다..",
		pl = "Ma dużo zdrowia i zadaje imponujące obrażenia, ale atakuje bardzo wolno. Jego ataki zadają obrażenia obszarowe.",
		ptBR = "Saúde e dano são altos, mas tem uma frequência de ataque muito lenta. Os ataques causam dano na sua área de efeito.",
		zhCN = "高生命值， 高伤害， 但攻击速度极慢。 攻击造成范围伤害。 "
	},
	unit_name_war_drummer = {
		de = "Kriegstrommler",
		en = "Боевой барабанщик",
		es = "Tambor de guerra",
		fr = "Tambour de guerre",
		ja = "戦の鼓手",
		ko = "전장의 고수",
		pl = "Dobosz",
		ptBR = "Tambor de Guerra",
		zhCN = "战鼓手"
	},
	unit_description_war_drummer = {
		de = "Führt einen einzelnen Nahkampfangriff mit Flächenschaden aus.",
		en = "Совершает одну атаку ближнего боя по площади.",
		es = "Realiza un único ataque de área cuerpo a cuerpo.",
		fr = "Lance une attaque au corps-à-corps unique avec zone d’effet.",
		ja = "近接範囲攻撃を1回行う。 ",
		ko = "한번의 근접 범위 대미지 공격을 시전합니다.",
		pl = "Wykonuje pojedynczy atak obszarowy walki wręcz.",
		ptBR = "Realiza um ataque único em sua área de efeito.",
		zhCN = "施加1次近战范围攻击。 "
	},
	unit_description_war_drummer2 = {
		de = "Führt eine Folge von drei Nahkampfangriffen mit Flächenschaden aus.",
		en = "Совершает серию из трёх атак ближнего боя по площади.",
		es = "Realiza una secuencia de 3 ataques de área cuerpo a cuerpo.",
		fr = "Lance une série de trois attaques au corps-à-corps avec zone d’effet.",
		ja = "近接範囲攻撃を3回連続で行う。 ",
		ko = "세번의 근접 범위 대미지 공격을 시전합니다.",
		pl = "Wykonuje sekwencję trzech ataków obszarowych walki wręcz.",
		ptBR = "Realiza uma sequência de três ataques em sua área de efeito.",
		zhCN = "连续施加3次近战范围攻击。 "
	},
	unit_description_war_drummer3 = {
		de = "Führt eine Folge von drei Nahkampfangriffen mit Flächenschaden aus. Gewährt bei einem Kill 1 Stapel <color=highlight>Raserei</color> <img=stack_icons:frenzy,icon_size/> an bis zu 3 Verbündete in der Nähe.",
		en = "Совершает серию из четырёх атак ближнего боя по площади. При убийстве дарует до 3 ближайшим союзникам 1 эффект <color=highlight>Ярости</color> <img=stack_icons:frenzy,icon_size/>.",
		es = "Realiza una secuencia de 4 ataques de área cuerpo a cuerpo. Al matar, otorga 1 acumulación de <color=highlight>frenesí</color> <img=stack_icons:frenzy,icon_size/> hasta a 3 aliados cercanos.",
		fr = "Lance une série de quatre attaques au corps-à-corps avec zone d’effet. Lorsque l’unité est tuée, confère 1 cumul de <color=highlight>Frénésie</color> <img=stack_icons:frenzy,icon_size/> à jusqu’à 3 unités alliées proches.",
		ja = "近接範囲攻撃を4回連続で行う。 キル時、 近くの味方最大3体に<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/>を1スタック与える。 ",
		ko = "일정 범위에 네 번의 근접 범위 공격을 시전합니다. 사망 시, 최대 3명 아군 유닛에게 <color=highlight>광란</color> <img=stack_icons:frenzy,icon_size/> 1 스택을 부여합니다.",
		pl = "Wykonuje sekwencję czterech ataków obszarowych walki wręcz. Po zabiciu wroga daje 1 punkt efektu <color=highlight>szał</color> <img=stack_icons:frenzy,icon_size/> maks. 3 pobliskim jednostkom.",
		ptBR = "Realiza uma sequência de quatro ataques em sua área de efeito. Ao morrer, concede 1 ponto acumulativo de <color=highlight>Frenesi</color> <img=stack_icons:frenzy,icon_size/> para até 3 aliados nas proximidades.",
		zhCN = "连续施加4次近战范围攻击。 击杀敌方时， 向附近最多3个友方单位叠加1层<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/> 状态。 "
	},
	unit_name_dancer = {
		de = "Tänzer",
		en = "Плясун",
		es = "Bailarín",
		fr = "Danseur",
		ja = "踊り手",
		ko = "무희",
		pl = "Tancerz",
		ptBR = "Dançarino",
		zhCN = "舞者"
	},
	unit_description_dancer = {
		de = "Unbewaffnete Nahkampfeinheit. Kaum Schaden und Rüstung, gleicht dies jedoch mit sehr hoher Angriffsgeschwindigkeit und Ausweichchance aus.",
		en = "Безоружный боец ближнего боя. Ему недостаёт урона и брони, но он восполняет это бешеной скоростью атак и высокой вероятностью уклонения.",
		es = "Unidad cuerpo a cuerpo sin armas. Inflige poco daño y no tiene armadura, pero lo compensa con su alta frecuencia de ataque y su probabilidad de esquiva.",
		fr = "Unité au corps-à-corps combattant à mains nues. Manque de dégâts et d’armure, mais compense par une vitesse d’attaque et une probabilité d’esquive très élevées.",
		ja = "武装していない近接ユニット。 ダメージとアーマーは不十分だが、 攻撃速度の速さと回避率の高さで補っている。 ",
		ko = "비무장 근접 유닛. 공격력과 방어력은 낮지만, 매우 빠른 공격 속도와 회피 확률로 단점을 보완합니다.",
		pl = "Nieuzbrojona jednostka walki wręcz. Ma niewiele pancerza i nie zadaje dużo obrażeń, ale nadrabia to bardzo wysoką prędkością ataku i szansą na unik.",
		ptBR = "Unidade corpo a corpo desarmada. Com baixo dano e armadura, mas compensando com uma taxa de ataque muito alta e a sua chance de esquiva.",
		zhCN = "徒手的近战单位。 低伤害， 低护甲， 但胜在身手矫健， 攻击速度和闪避率极高。 "
	},
	unit_description_dancer2 = {
		de = "Führt eine schnelle Abfolge von zwei Nahkampfangriffen aus.",
		en = "Проводит быструю серию из двух атак ближнего боя.",
		es = "Realiza una secuencia rápida de 2 ataques cuerpo a cuerpo.",
		fr = "Lance une séquence rapide de deux attaques au corps-à-corps.",
		ja = "近接攻撃を素早く2回連続で行う。 ",
		ko = "빠른 근접 공격을 두 번 연속으로 시전합니다.",
		pl = "Wykonuje szybką sekwencję dwóch ataków wręcz.",
		ptBR = "Realiza uma rápida sequência de dois ataques corpo a corpo.",
		zhCN = "连续施加2次快速的近战攻击。 "
	},
	unit_description_dancer3 = {
		de = "Führt eine schnelle Abfolge von drei Nahkampfangriffen aus.",
		en = "Проводит быструю серию из трёх атак ближнего боя.",
		es = "Realiza una secuencia rápida de 3 ataques cuerpo a cuerpo.",
		fr = "Lance une séquence rapide de trois attaques au corps-à-corps.",
		ja = "近接攻撃を素早く3回連続で行う。 ",
		ko = "빠른 근접 공격을 세 번 연속으로 시전합니다.",
		pl = "Wykonuje szybką sekwencję trzech ataków wręcz.",
		ptBR = "Realiza uma rápida sequência de três ataques corpo a corpo.",
		zhCN = "连续施加3次快速的近战攻击。 "
	},
	unit_name_jester = {
		de = "Narr",
		en = "Шут",
		es = "Bufón",
		fr = "Bouffon",
		ja = "道化師",
		ko = "광대",
		pl = "Błazen",
		ptBR = "Bobo da Corte",
		zhCN = "小丑"
	},
	unit_description_jester = {
		de = "Führt einen schwachen Flächenangriff aus, der alle <color=bad_red>negativen Stapel</color> bei Gegnern um 1 erhöht.",
		en = "Наносит слабый удар по площади, увеличивая все <color=bad_red>отрицательные эффекты</color> на врагах на 1.",
		es = "Inflige un ataque de área débil que aumenta en 1 todas las <color=bad_red>acumulaciones negativas</color> de los enemigos.",
		fr = "Lance une faible attaque de zone qui augmente de 1 tous les <color=bad_red>cumuls négatifs</color> sur les ennemis.",
		ja = "弱い範囲攻撃を行い、 敵の<color=bad_red>悪性スタック</color>をすべて1増加する。 ",
		ko = "약한 범위 공격을 가하여 적의 모든 <color=bad_red>디버프</color> 스택을 1 증가시킵니다.",
		pl = "Wykonuje słaby atak obszarowy, który dodaje wrogom 1 punkt każdego posiadanego <color=bad_red>negatywnego efektu</color>.",
		ptBR = "Causa um ataque fraco na área de efeito que aumenta todos os <color=bad_red>acúmulos negativos</color> nos inimigos em 1.",
		zhCN = "施加一次低伤害的范围攻击， 使敌方身上的所有<color=bad_red>负面状态层数</color>增加1层。 "
	},
	unit_description_jester3 = {
		de = "Führt einen schwachen Flächenangriff aus, der alle <color=bad_red>negativen Stapel</color> bei Gegnern um 1 erhöht. Bei einem Kill werden die <color=good_green>positiven Stapel</color> aller verbündeten Einheiten in der Nähe um 1 erhöht.",
		en = "Наносит слабый удар по площади, увеличивая все <color=bad_red>отрицательные эффекты</color> на врагах на 1. При убийстве все ближайшие союзники получают +1 ко всем своим <color=good_green>положительным эффектам</color>.",
		es = "Inflige un ataque de área débil que aumenta en 1 todas las <color=bad_red>acumulaciones negativas</color> de los enemigos. Al matar, aumenta en 1 todas las <color=good_green>acumulaciones positivas</color> de las unidades aliadas cercanas.",
		fr = "Lance une faible attaque de zone qui augmente de 1 tous les <color=bad_red>cumuls négatifs</color> sur les ennemis. Lors d’une élimination, toutes les unités alliées proches voient leurs <color=good_green>cumuls positifs</color> augmentés de 1.",
		ja = "弱い範囲攻撃を行い、 敵の<color=bad_red>悪性スタック</color>をすべて1増加する。 キル時、 近くの味方ユニット全員の<color=good_green>良性スタック</color>が1増加する。 ",
		ko = "약한 범위 공격을 가하여 적의 모든 <color=bad_red>디버프 스택</color>을 1 증가시킵니다. 적 처치 시, 주변의 아군 모두는 <color=good_green>버프 스택</color>을 1 획득합니다.",
		pl = "Wykonuje słaby atak obszarowy, który dodaje wrogom 1 punkt każdego posiadanego <color=bad_red>negatywnego efektu</color>. Przy zabiciu wszystkie pobliskie jednostki sojusznicze otrzymują 1 punkt <color=good_green>pozytywnego efektu</color>.",
		ptBR = "Causa um ataque fraco na área de efeito que aumenta todos os <color=bad_red>acúmulos negativos</color> nos inimigos em 1. Ao abater o inimigo, todas as unidades aliadas nas proximidades têm os seus <color=good_green>acúmulos positivos</color> aumentados em 1.",
		zhCN = "施加一次低伤害的范围攻击， 使敌方身上的所有<color=bad_red>负面状态</color>叠加1层。 击杀时， 附近的所有友方单位<color=good_green>正面状态</color>叠加1层。 "
	},
	unit_name_grenadier = {
		de = "Grenadier",
		en = "Гренадер",
		es = "Granadero",
		fr = "Grenadier",
		ja = "擲弾兵",
		ko = "척탄병",
		pl = "Grenadier",
		ptBR = "Granadeiro",
		zhCN = "掷弹兵"
	},
	unit_description_grenadier = {
		de = "Wirft eine Granate, die Flächenschaden verursacht.",
		en = "Бросает гранату, наносящую урон по площади.",
		es = "Lanza una granada que inflige daño de área.",
		fr = "Lance une grenade infligeant des dégâts de zone.",
		ja = "範囲ダメージを与える手榴弾を投げる。 ",
		ko = "범위 대미지를 주는 수류탄을 던집니다.",
		pl = "Rzuca granatem, który zadaje obrażenia obszarowe.",
		ptBR = "Lança uma granada que causará dano em sua área de efeito.",
		zhCN = "投掷1枚手榴弹， 造成范围伤害。 "
	},
	unit_description_grenadier2 = {
		de = "Wirft eine Granate, die Flächenschaden verursacht und bei einem Treffer 1 Stapel <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> hinzufügt.",
		en = "Бросает гранату, наносящую урон по площади и накладывающую 1 эффект <color=highlight>Горения</color> <img=stack_icons:burn,icon_size/>.",
		es = "Lanza una granada que inflige daño de área y otorga 1 acumulación de <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/> al golpear.",
		fr = "Lance une grenade infligeant des dégâts de zone et appliquant 1 cumul de <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/> à l’impact.",
		ja = "範囲ダメージを与える手榴弾を投げ、 命中時、 <color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を1スタック与える。 ",
		ko = "범위 대미지를 주는 수류탄을 던지며, 적에게 명중 시 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 1 스택을 부여합니다.",
		pl = "Rzuca granatem, który zadaje obrażenia obszarowe, zadając 1 pkt efektu <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/> przy trafieniu.",
		ptBR = "Lança uma granada que causará dano em sua área de efeito, aplicando 1 ponto acumulativo de <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/> ao atingir.",
		zhCN = "投掷1枚手榴弹， 造成范围伤害。 命中时， 叠加1层<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 "
	},
	unit_description_grenadier3 = {
		de = "Wirft eine Granate, die Flächenschaden verursacht und sich in mehrere Granaten aufspaltet. Alle fügen bei einem Treffer 1 Stapel <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> zu.",
		en = "Бросает гранату, наносящую урон по площади и распадающуюся на несколько мелких гранат. Каждая из них накладывает 1 эффект <color=highlight>Горения</color> <img=stack_icons:burn,icon_size/>.",
		es = "Lanza una granada que inflige daño de área y se divide en varias granadas más pequeñas. Todas otorgan 1 acumulación de <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/> al golpear.",
		fr = "Lance une grenade infligeant des dégâts de zone et se divisant en plusieurs grenades de plus petite taille. Chacune applique 1 cumul de <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/> à l’impact.",
		ja = "範囲ダメージを与える手榴弾を投げ、 複数の手榴弾に分裂させる。 命中時、 すべてに<color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を1スタック与える。 ",
		ko = "범위 대미지를 주는 수류탄을 던지며, 해당 수류탄은 작은 여러 개의 수류탄으로 쪼개집니다. 폭발 범위에 있던 모든 유닛들은 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 스택이 1 추가됩니다.",
		pl = "Rzuca granatem, który zadaje obrażenia obszarowe i rozpada się na wiele mniejszych granatów. Każdy z nich zadaje 1 pkt efektu <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/> przy trafieniu.",
		ptBR = "Lança uma granada que causará dano em sua área de efeito, e se divide em múltiplas granadas pequenas. Todas aplicarão 1 ponto acumulativo de <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/> ao atingir.",
		zhCN = "投掷1枚手榴弹， 造成范围伤害， 并分裂成多个小手榴弹。 每个手榴弹命中时， 均叠加1层<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 "
	},
	unit_name_flag_bearer = {
		de = "Herold",
		en = "Вестник",
		es = "Heraldo",
		fr = "Héraut",
		ja = "先駆者",
		ko = "전령",
		pl = "Herald",
		ptBR = "Arauto",
		zhCN = "传令官"
	},
	unit_description_flag_bearer1 = {
		de = "<color=highlight>Inspiriert</color> eine Einheit in der Nähe und gibt ihr einen Stapel Macht <img=stack_icons:power,icon_size/>.",
		en = "<color=highlight>Воодушевляет</color> одного ближайшего союзника, даруя ему 1 эффект Мощи <img=stack_icons:power,icon_size/>",
		es = "<color=highlight>Inspira</color> a 1 unidad cercana y le otorga 1 acumulación de poder <img=stack_icons:power,icon_size/>.",
		fr = "<color=highlight>Inspire</color> une unité proche, lui conférant un cumul de Puissance <img=stack_icons:power,icon_size/>.",
		ja = "近くのユニット1体を<color=highlight>鼓舞</color>し、 そのユニットに力<img=stack_icons:power,icon_size/>を1スタック与える。 ",
		ko = "근처의 유닛을 <color=highlight>고무</color>시키고, 힘 <img=stack_icons:power,icon_size/> 스택을 1개 부여합니다.",
		pl = "<color=highlight>Inspiruje</color> pobliską jednostkę, dając jej jeden punkt efektu potęga <img=stack_icons:power,icon_size/>",
		ptBR = "<color=highlight>Inspira</color> uma unidade nas proximidades, concedendo a ela um acúmulo de Força <img=stack_icons:power,icon_size/>",
		zhCN = "<color=highlight>鼓舞</color>附近1个单位， 对其施加1层力量 <img=stack_icons:power,icon_size/> 状态。 "
	},
	unit_description_flag_bearer2 = {
		de = "<color=highlight>Inspiriert</color> drei Einheiten in der Nähe und gibt ihnen einen Stapel Macht <img=stack_icons:power,icon_size/> und Gepanzert <img=stack_icons:shielded,icon_size/>.",
		en = "<color=highlight>Воодушевляет</color> трёх ближайших союзников, даруя им по 1 эффекту Мощи <img=stack_icons:power,icon_size/> и Защиты <img=stack_icons:shielded,icon_size/>",
		es = "<color=highlight>Inspira</color> a 3 unidades cercanas y les otorga 1 acumulación de poder <img=stack_icons:power,icon_size/> y de escudo <img=stack_icons:shielded,icon_size/>.",
		fr = "<color=highlight>Inspire</color> trois unités proches, leur conférant un cumul de Puissance <img=stack_icons:power,icon_size/> et Protection <img=stack_icons:shielded,icon_size/>.",
		ja = "近くのユニット3体を<color=highlight>鼓舞</color>し、 そのユニットに力<img=stack_icons:power,icon_size/>と防護<img=stack_icons:shielded,icon_size/>を1スタック与える。 ",
		ko = "근처의 세 개 유닛을 <color=highlight>고무</color>시키고, 힘 <img=stack_icons:power,icon_size/> 및 보호막 <img=stack_icons:shielded,icon_size/> 스택을 1개 부여합니다.",
		pl = "<color=highlight>Inspiruje</color> trzy pobliskie jednostki, dając im punkt efektu potęga <img=stack_icons:power,icon_size/> i punkt efektu tarcza<img=stack_icons:shielded,icon_size/>",
		ptBR = "<color=highlight>Inspira</color> três unidades nas proximidades, concedendo a elas um acúmulo de Força <img=stack_icons:power,icon_size/> e Blindado <img=stack_icons:shielded,icon_size/>",
		zhCN = "<color=highlight>鼓舞</color>附近3个单位， 对其施加1层力量 <img=stack_icons:power,icon_size/> 和防护 <img=stack_icons:shielded,icon_size/> 状态。 "
	},
	unit_description_flag_bearer3 = {
		de = "<color=highlight>Inspiriert</color> fünf Einheiten in der Nähe und gibt ihnen einen Stapel Macht <img=stack_icons:power,icon_size/>, Gepanzert <img=stack_icons:shielded,icon_size/> und Raserei <img=stack_icons:frenzy,icon_size/>. Beim Tod erhalten <shakeletters>alle</shakeletters> verbündeten Einheiten diese Stapel.",
		en = "<color=highlight>Воодушевляет</color> пятерых ближайших союзников, даруя им по 1 эффекту Мощи <img=stack_icons:power,icon_size/>, Защиты <img=stack_icons:shielded,icon_size/> и Ярости <img=stack_icons:frenzy,icon_size/>. При смерти эти дары получают <shakeletters>все</shakeletters> союзники.",
		es = "<color=highlight>Inspira</color> a 5 unidades cercanas y les otorga 1 acumulación de poder <img=stack_icons:power,icon_size/>, de escudo <img=stack_icons:shielded,icon_size/> y de frenesí <img=stack_icons:frenzy,icon_size/>. Al morir, <shakeletters>todas</shakeletters> las unidades aliadas obtienen estas acumulaciones.",
		fr = "<color=highlight>Inspire</color> cinq unités proches, leur conférant un cumul de Puissance <img=stack_icons:power,icon_size/>, Protection <img=stack_icons:shielded,icon_size/> et Frénésie <img=stack_icons:frenzy,icon_size/>. Lorsque l’unité meurt, <shakeletters>toutes</shakeletters> les unités alliées gagnent ces bonus.",
		ja = "近くのユニット5体を<color=highlight>鼓舞</color>し、 そのユニットに力<img=stack_icons:power,icon_size/>と防護<img=stack_icons:shielded,icon_size/>と狂乱<img=stack_icons:frenzy,icon_size/>を1スタック与える。 死亡時、 味方ユニット<shakeletters>全員</shakeletters>がこのスタックを獲得する。 ",
		ko = "근처의 다섯 개 유닛을 <color=highlight>고무</color>시키고, 힘 <img=stack_icons:power,icon_size/>, 보호막 <img=stack_icons:shielded,icon_size/> 및 광란 <img=stack_icons:frenzy,icon_size/> 스택을 1개 부여합니다. 사망하면 <shakeletters>모든</shakeletters> 아군 유닛들이 위의 버프들을 획득합니다.",
		pl = "<color=highlight>Inspiruje</color> pięć pobliskich jednostek, dając im po punkcie efektów potęga <img=stack_icons:power,icon_size/>, tarcza <img=stack_icons:shielded,icon_size/> i szał <img=stack_icons:frenzy,icon_size/>. Gdy ginie, <shakeletters>wszystkie</shakeletters> jednostki sojusznicze otrzymują te efekty.",
		ptBR = "<color=highlight>Inspira</color> cinco unidades nas proximidades, concedendo a elas um acúmulo de Força <img=stack_icons:power,icon_size/>, Blindado <img=stack_icons:shielded,icon_size/> e Frenesi <img=stack_icons:frenzy,icon_size/>. Ao morrerem, <shakeletters>todas</shakeletters> as unidades aliadas recebem estes pontos acumulados.",
		zhCN = "<color=highlight>鼓舞</color>附近5个单位， 对其施加1层力量 <img=stack_icons:power,icon_size/>、 防护 <img=stack_icons:shielded,icon_size/> 和狂乱 <img=stack_icons:frenzy,icon_size/> 状态。 死亡后， <shakeletters>全体</shakeletters>友方单位均获得上述状态。 "
	},
	unit_name_bone_golem = {
		de = "Knochen-Golem",
		en = "Костяной голем",
		es = "Gólem de hueso",
		fr = "Golem d’ossements",
		ja = "骨ゴーレム",
		ko = "본 골렘",
		pl = "Kościany golem",
		ptBR = "Golem de Ossos",
		zhCN = "骸骨魔像"
	},
	unit_description_bone_golem = {
		de = "Enorm widerstandsfähige Einheit mit viel Leben und hoher Rüstung. Greift nicht an.",
		en = "Невероятно живучий боец с огромным запасом здоровья и высокой бронёй. Не атакует.",
		es = "Unidad tanque con mucha salud y mucha armadura. No ataca.",
		fr = "Unité extrêmement résistante dotée de valeurs de PV et d’armure considérables. N’attaque pas.",
		ja = "HPとアーマーが多い、 非常に耐久力のあるユニット。 攻撃はしない。 ",
		ko = "매우 튼튼한 유닛으로, 체력과 방어력이 높습니다. 공격하지 않습니다.",
		pl = "Niezwykle odporna jednostka z wysokim zdrowiem i pancerzem. Nie atakuje.",
		ptBR = "Unidade extremamente resistente com muita vida e armadura. Ela não ataca.",
		zhCN = "皮糙肉厚的坦克单位， 生命值和护甲极高。 不会攻击。 "
	},
	unit_description_bone_golem3 = {
		de = "Enorm widerstandsfähige Einheit mit viel Leben und hoher Rüstung. Greift nicht an. Beim Tod wird eine <color=highlight>Knochenexplosion</color> ausgelöst, die bei nahegelegenen Einheiten 100 Schaden verursacht und einen Stapel <color=highlight>Verwurzelt</color> <img=stack_icons:rooted,icon_size/> zufügt.",
		en = "Невероятно живучий боец с огромным запасом здоровья и высокой бронёй. Не атакует. При смерти высвобождает <color=highlight>Костяную нову</color>, которая наносит 100 урона ближайшим целям и накладывает 1 эффект <color=highlight>Обездвиживания</color> <img=stack_icons:rooted,icon_size/>.",
		es = "Unidad tanque con mucha salud y mucha armadura. No ataca. Al morir, suelta una <color=highlight>explosión de hueso</color> que inflige 100 de daño a las unidades cercanas y añade una acumulación de <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/>.",
		fr = "Unité extrêmement résistante dotée de valeurs de PV et d’armure considérables. N’attaque pas. À la mort, libère une <color=highlight>Nova d’ossements</color> infligeant 100 pts de dégâts aux unités proches et appliquant un cumul d’<color=highlight>Immobilisation</color> <img=stack_icons:rooted,icon_size/>.",
		ja = "HPとアーマーが多い、 非常に耐久力のあるユニット。 攻撃はしない。 死亡時、 近くのユニットに100ダメージを与える<color=highlight>ボーンノヴァ</color>を放ち、 <color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>を1スタック追加する。 ",
		ko = "매우 튼튼한 유닛으로, 체력과 방어력이 높습니다. 공격하지 않습니다. 사망 시 <color=highlight>본 노바</color>를 발동하여 주변 유닛에게 100의 피해를 주고 <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 스택을 1개 부여합니다.",
		pl = "Niezwykle odporna jednostka z wysokim zdrowiem i pancerzem. Nie atakuje. Gdy ginie, przywołuje <color=highlight>kościaną gwiazdę</color>, która zadaje 100 pkt obrażeń pobliskim jednostkom i daje 1 punkt efektu <color=highlight>zakorzenienie</color> <img=stack_icons:rooted,icon_size/>.",
		ptBR = "Unidade extremamente resistente com muita vida e armadura. Ela não ataca. Ao morrer, ela solta uma <color=highlight>Nova de Ossos</color>, causando 100 de dano às unidades nas proximidades e aplicando um ponto de acúmulo de <color=highlight>Enraizado</color> <img=stack_icons:rooted,icon_size/>.",
		zhCN = "皮糙肉厚的坦克单位， 生命值和护甲极高。 不会攻击。 死亡时， 释放<color=highlight>骸骨新星</color>， 对附近单位造成100点伤害， 并叠加1层<color=highlight>定身</color> <img=stack_icons:rooted,icon_size/>状态。 "
	},
	unit_name_sharpshooter = {
		de = "Scharfschütze",
		en = "Меткий стрелок",
		es = "Francotirador",
		fr = "Tireur d’élite",
		ja = "狙撃兵",
		ko = "저격수",
		pl = "Strzelec wyborowy",
		ptBR = "Atirador de Elite",
		zhCN = "神射手"
	},
	unit_description_sharpshooter = {
		de = "Sehr langsame Angriffsgeschwindigkeit, aber hohe Krit. Chance und sehr hoher Krit. Schaden-Multiplikator.",
		en = "Крайне низкая скорость атаки, но высокая вероятность крита и огромный множитель критического урона.",
		es = "Tiene poca velocidad de ataque, pero una alta probabilidad de crítico y un gran multiplicador de daño crítico.",
		fr = "Vitesse d’attaque très faible, mais probabilité de coup critique élevée et multiplicateur de dégâts critiques très élevé.",
		ja = "攻撃速度は非常に遅いが、 クリティカル率が高く、 クリティカルダメージ倍率も非常に高い。 ",
		ko = "공격 속도는 매우 느리지만, 치명타 확률이 높고 치명타 피해 배율이 매우 높습니다.",
		pl = "Atakuje bardzo wolno, ale ma duże szanse na trafienie krytyczne i niezwykle wysoki mnożnik obrażeń krytycznych.",
		ptBR = "Tem uma velocidade de ataque muito baixa, mas com uma chance alta de crítico e uma chance muito alta de multiplicador de dano crítico.",
		zhCN = "攻击速度极慢， 但暴击率高， 且暴击伤害加成极高。 "
	},
	unit_description_sharpshooter3 = {
		de = "Sehr langsame Angriffsgeschwindigkeit, aber hohe Krit. Chance und sehr hoher Krit. Schaden-Multiplikator. <color=crit>Krit. Treffer</color> <img=damage_icon:icon_crit,icon_size/> verursachen <color=highlight>Sofortigen Tod</color> <img=stack_icons:instakill,icon_size/>.",
		en = "Крайне низкая скорость атаки, но высокая вероятность крита и огромный множитель критического урона. <color=crit>Криты</color> <img=damage_icon:icon_crit,icon_size/> накладывают <color=highlight>Мгновенную смерть</color> <img=stack_icons:instakill,icon_size/>.",
		es = "Tiene poca velocidad de ataque, pero una alta probabilidad de crítico y un gran multiplicador de daño crítico. Su <color=crit>daño crítico</color> <img=damage_icon:icon_crit,icon_size/> inflige <color=highlight>muerte instantánea</color> <img=stack_icons:instakill,icon_size/>.",
		fr = "Vitesse d’attaque très faible, mais probabilité de coup critique élevée et multiplicateur de dégâts critiques très élevé. Les <color=crit>coups critiques</color> <img=damage_icon:icon_crit,icon_size/> infligent <color=highlight>Mort instantanée</color> <img=stack_icons:instakill,icon_size/>.",
		ja = "攻撃速度は非常に遅いが、 クリティカル率が高く、 クリティカルダメージ倍率も非常に高い。 <color=crit>クリティカル</color> <img=damage_icon:icon_crit,icon_size/>で<color=highlight>即殺</color> <img=stack_icons:instakill,icon_size/>を与える。 ",
		ko = "공격 속도는 매우 느리지만, 치명타 확률이 높고 치명타 피해 배율이 매우 높습니다. <color=crit>치명타</color> <img=damage_icon:icon_crit,icon_size/>는 <color=highlight>즉사</color> <img=stack_icons:instakill,icon_size/>를 유발합니다.",
		pl = "Atakuje bardzo wolno, ale ma duże szanse na trafienie krytyczne i niezwykle wysoki mnożnik obrażeń krytycznych. <color=crit>Ciosy krytyczne</color> <img=damage_icon:icon_crit,icon_size/> zadają <color=highlight>natychmiastową śmierć</color> <img=stack_icons:instakill,icon_size/>.",
		ptBR = "Tem uma velocidade de ataque muito baixa, mas com uma chance alta de crítico e uma chance muito alta de multiplicador de dano crítico. Os <color=crit>críticos</color> <img=damage_icon:icon_crit,icon_size/> causam <color=highlight>Morte Instantânea</color> <img=stack_icons:instakill,icon_size/>.",
		zhCN = "但暴击率高， 且暴击伤害加成极高。 <color=crit>暴击</color> <img=damage_icon:icon_crit,icon_size/> 会<color=highlight>秒杀</color> <img=stack_icons:instakill,icon_size/> 敌人。 "
	},
	unit_name_rat = {
		de = "Knochenratte",
		en = "Костяная крыса",
		es = "Rata de hueso",
		fr = "Rat d’ossements",
		ja = "骨ネズミ",
		ko = "해골 쥐",
		pl = "Kościany szczur",
		ptBR = "Rato Esquelético",
		zhCN = "骨鼠"
	},
	unit_description_rat = {
		de = "Klein und schwach, aber mit hoher Angriffsgeschwindigkeit. Für eine Verbesserung werden 5 Einheiten benötigt.",
		en = "Мелкая и слабая, но атакует очень быстро. Для улучшения требуется 5 таких бойцов.",
		es = "Pequeña y débil, pero con mucha velocidad de ataque. Hacen falta 5 unidades para mejorarla.",
		fr = "Petit et faible, mais attaque rapidement. Nécessite 5 unités pour évoluer.",
		ja = "小さくて弱いが、 攻撃速度が速い。 アップグレードには5体のユニットが必要。 ",
		ko = "작고 약하지만 공격 속도가 빠릅니다. 업그레이드에는 동일 유닛 5마리가 필요합니다.",
		pl = "Mały i słaby, ale atakuje bardzo szybko. Potrzebujesz 5 jednostek, by go ulepszyć.",
		ptBR = "Ele é pequeno e fraco, com uma velocidade de ataque rápida. Precisa de 5 unidades para aprimorar.",
		zhCN = "瘦小羸弱， 但攻击速度快。 需要5个单位才能升级。 "
	},
	unit_description_rat3 = {
		de = "Klein und schwach, aber mit hoher Angriffsgeschwindigkeit. Teilt sich beim Tod in <color=highlight>5 Knochenratten</color>.",
		en = "Мелкая и слабая, но атакует очень быстро. При смерти распадается на <color=highlight>5 Костяных крыс</color>.",
		es = "Pequeña y débil, pero con mucha velocidad de ataque. Al morir, se divide en <color=highlight>5 ratas de hueso</color>.",
		fr = "Petit et faible, mais attaque rapidement. À la mort, se divise en <color=highlight>5 rats d’ossements</color>.",
		ja = "小さくて弱いが、 攻撃速度が速い。 死亡時、 <color=highlight>骨ネズミ5体</color>に分裂する。 ",
		ko = "작고 약하지만 공격 속도가 빠릅니다. 죽으면 <color=highlight>해골 쥐 5마리</color>로 분열합니다.",
		pl = "Mały i słaby, ale atakuje bardzo szybko. Po śmierci rozpada się na <color=highlight>5 kościanych szczurów</color>.",
		ptBR = "Ele é pequeno e fraco, com uma velocidade de ataque rápida. Ao morrer, se divide em <color=highlight>5 Ratos Esqueléticos</color>.",
		zhCN = "瘦小羸弱， 但攻击速度快。 死亡时， 分裂为<color=highlight>5只骨鼠</color>。 "
	},
	unit_name_cutpurse = {
		de = "Taschendieb",
		en = "Карманник",
		es = "Carterista",
		fr = "Coupe-bourse",
		ja = "スリ",
		ko = "소매치기",
		pl = "Kieszonkowiec",
		ptBR = "Batedor de Carteiras",
		zhCN = "扒手"
	},
	unit_description_cutpurse = {
		de = "Hat <color=highlight>bei einem Kill</color> eine 50%ige Chance, eine Dukate <img=HUD:money_icon,icon_size/> fallen zu lassen.",
		en = "С вероятностью 50% роняет дукат <img=HUD:money_icon,icon_size/> <color=highlight>при убийстве</color>.",
		es = "<color=highlight>Al matar</color>, tiene un 50 % de probabilidad de soltar un ducado <img=HUD:money_icon,icon_size/>.",
		fr = "A 50 % de probabilité de faire apparaître un ducat <img=HUD:money_icon,icon_size/> <color=highlight>lors d’une élimination</color>.",
		ja = "<color=highlight>キル</color>時、 50%の確率でダカット<img=HUD:money_icon,icon_size/>を1枚ドロップする。 ",
		ko = "<color=highlight>처치 시</color> 50% 확률로 두카트<img=HUD:money_icon,icon_size/>를 떨어뜨립니다.",
		pl = "Ma 50% szansy na upuszczenie dukata <img=HUD:money_icon,icon_size/> <color=highlight>po zabiciu</color>.",
		ptBR = "Tem 50% de chance de soltar um ducado <img=HUD:money_icon,icon_size/> <color=highlight>ao matar</color>.",
		zhCN = "<color=highlight>击杀</color>时， 有50%几率掉落一枚达卡金币<img=HUD:money_icon,icon_size/>。 "
	},
	unit_description_cutpurse3 = {
		de = "Hat <color=highlight>bei einem Kill</color> und <color=highlight>Krit. Treffer</color> <img=damage_icon:icon_crit,icon_size/> eine 50%ige Chance, eine Dukate <img=HUD:money_icon,icon_size/> fallen zu lassen.",
		en = "С вероятностью 50% роняет дукат <img=HUD:money_icon,icon_size/> <color=highlight>при убийстве</color> и <color=highlight>при крите</color> <img=damage_icon:icon_crit,icon_size/>.",
		es = "Tiene un 50 % de probabilidad de soltar un ducado <img=HUD:money_icon,icon_size/> <color=highlight>al matar</color> y <color=highlight>al infligir daño crítico</color> <img=damage_icon:icon_crit,icon_size/>.",
		fr = "A 50 % de probabilité de faire apparaître un ducat<img=HUD:money_icon,icon_size/> <color=highlight>lors d’une élimination</color> ou d’un <color=highlight>coup critique</color> <img=damage_icon:icon_crit,icon_size/>.",
		ja = "<color=highlight>キル</color>時と<color=highlight>クリティカル</color> <img=damage_icon:icon_crit,icon_size/>時、 50%の確率でダカット<img=HUD:money_icon,icon_size/>を1枚ドロップする。 ",
		ko = "<color=highlight>적 처치</color> 및 <color=highlight>치명타</color> <img=damage_icon:icon_crit,icon_size/> 를 적중시키면 50% 확률로 두카트<img=HUD:money_icon,icon_size/>를 드랍합니다.",
		pl = "Ma 50% szansy na upuszczenie dukata <img=HUD:money_icon,icon_size/> <color=highlight>po zabiciu</color> i <color=highlight>przy trafieniu krytycznym</color> <img=damage_icon:icon_crit,icon_size/>.",
		ptBR = "Tem 50% de chance de soltar um ducado <img=HUD:money_icon,icon_size/> <color=highlight>ao matar</color> e ao acertar um <color=highlight>crítico</color> <img=damage_icon:icon_crit,icon_size/>.",
		zhCN = "<color=highlight>击杀</color>和<color=highlight>暴击</color> <img=damage_icon:icon_crit,icon_size/>时， 有50%几率掉落一枚达卡金币<img=HUD:money_icon,icon_size/>。 "
	},
	unit_name_assassin = {
		de = "Meuchelmörder",
		en = "Убийца",
		es = "Asesino",
		fr = "Assassin",
		ja = "暗殺者",
		ko = "암살자",
		pl = "Asasyn",
		ptBR = "Assassino",
		zhCN = "刺客"
	},
	unit_description_assassin = {
		de = "Fügt verwundeten Gegnern mehr Schaden zu (bis zu +400 % basierend auf der fehlenden Gesundheit des Gegners).",
		en = "Наносит больше урона раненым врагам, вплоть до +400% в зависимости от недостающего им здоровья.",
		es = "Inflige más daño a los enemigos heridos (hasta un 400 % más en función de la salud que les falte).",
		fr = "Inflige davantage de dégâts aux ennemis blessés (jusqu’à +400 %, en fonction des PV manquants de l’ennemi).",
		ja = "負傷した敵に与えるダメージが多い（敵の失った体力に応じて最大+400%増加）。 ",
		ko = "부상당한 적에게 더 많은 피해를 입힙니다 (적이 잃은 체력에 따라 최대 +400% 증가).",
		pl = "Zadaje więcej obrażeń rannym wrogom (do +400%, w zależności od tego, ile stracili zdrowia).",
		ptBR = "Causa mais dano aos inimigos feridos (até +400% de aumento, baseado na vida perdida do inimigo).",
		zhCN = "对受伤的敌人造成更多伤害（根据敌方失去的生命值， 最多可提升400%伤害）。 "
	},
	unit_description_assassin3 = {
		de = "Hat <color=highlight>bei einem Kill</color> eine 50%ige Chance ein Korpuskel <img=HUD:xp_icon,icon_size/> fallen zu lassen. Fügt verwundeten Gegnern mehr Schaden zu (bis zu +400 % je nach fehlender Gesundheit).",
		en = "С вероятностью 50% роняет корпускулу <img=HUD:xp_icon,icon_size/> <color=highlight>при убийстве</color>. Наносит больше урона раненым врагам, вплоть до +400% в зависимости от недостающего им здоровья.",
		es = "<color=highlight>Al matar</color>, tiene un 50 % de probabilidad de soltar un corpúsculo <img=HUD:xp_icon,icon_size/>. Inflige más daño a los enemigos heridos (hasta un +400 % más en función de la salud que les falte).",
		fr = "A 50 % de probabilité de faire apparaître un corpuscule <img=HUD:xp_icon,icon_size/> <color=highlight>lors d’une élimination</color>. Inflige davantage de dégâts aux ennemis blessés (jusqu’à +400 %, en fonction des PV manquants de l’ennemi).",
		ja = "<color=highlight>キル</color>時、 50%の確率で血球<img=HUD:xp_icon,icon_size/>を1個ドロップする。 負傷した敵に与えるダメージが多い（敵の失った体力に応じて最大+400%増加）。 ",
		ko = "<color=highlight>처치 시</color> 50% 확률로 혈괴<img=HUD:xp_icon,icon_size/>를 떨어뜨립니다. 부상당한 적에게 더 많은 피해를 줍니다 (잃은 체력에 따라 최대 +400%).",
		pl = "Ma 50% szansy na upuszczenie kropli krwi <img=HUD:xp_icon,icon_size/> <color=highlight>zabiciu</color>. Zadaje więcej obrażeń rannym wrogom (do +400%, w zależności od tego, ile stracili zdrowia).",
		ptBR = "Tem 50% de chance de soltar um corpúsculo <img=HUD:xp_icon,icon_size/> <color=highlight>ao matar</color>. Causa mais dano aos inimigos feridos (até +400% de aumento, baseado na vida perdida do inimigo).",
		zhCN = "<color=highlight>击杀</color>时， 有50%几率掉落一个血细胞<img=HUD:xp_icon,icon_size/>。 对受伤的敌人造成更多伤害（根据敌方失去的生命值， 最多可提升400%伤害）。 "
	},
	unit_name_fire_mage = {
		de = "Feuermagier",
		en = "Огненный маг",
		es = "Mago de fuego",
		fr = "Mage de feu",
		ja = "火の魔術師",
		ko = "화염 마법사",
		pl = "Mag ognia",
		ptBR = "Mago de Fogo",
		zhCN = "火焰法师"
	},
	unit_description_fire_mage = {
		de = "Wirft einen Feuerball, der bei einem Treffer Verbrennung <img=stack_icons:burn,icon_size/> verursacht.",
		en = "Бросает огненный шар, который при попадании накладывает <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/>.",
		es = "Lanza una bola de fuego que inflige quemadura <img=stack_icons:burn,icon_size/> al golpear.",
		fr = "Lance une boule de feu qui inflige Brûlure <img=stack_icons:burn,icon_size/> à l’impact.",
		ja = "火球を1つ投げ、 命中時に火傷<img=stack_icons:burn,icon_size/>を与える。 ",
		ko = "파이어 볼을 던지며 적에게 화상 <img=stack_icons:burn,icon_size/> 대미지를 입힙니다.",
		pl = "Rzuca kulą ognia, która zadaje oparzenie <img=stack_icons:burn,icon_size/> po trafieniu.",
		ptBR = "Lança uma bola de fogo que causa a Queimação <img=stack_icons:burn,icon_size/> ao atingir.",
		zhCN = "投掷1枚火球， 命中时造成烧伤 <img=stack_icons:burn,icon_size/> 状态。 "
	},
	unit_description_fire_mage2 = {
		de = "Wirft 3 Feuerbälle, die bei einem Treffer Verbrennung <img=stack_icons:burn,icon_size/> verursachen.",
		en = "Бросает 3 огненных шара, каждый из которых при попадании накладывает <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/>.",
		es = "Lanza 3 bolas de fuego que infligen quemadura <img=stack_icons:burn,icon_size/> al golpear.",
		fr = "Lance 3 boules de feu qui infligent Brûlure <img=stack_icons:burn,icon_size/> à l’impact.",
		ja = "火球を3つ投げ、 命中時に火傷<img=stack_icons:burn,icon_size/>を与える。 ",
		ko = "파이어 볼 3개를 던져 적에게 화상 <img=stack_icons:burn,icon_size/> 대미지를 입힙니다.",
		pl = "Rzuca 3 kulami ognia, które zadają oparzenie <img=stack_icons:burn,icon_size/>, gdy trafiają.",
		ptBR = "Lança 3 bolas de fogo que causam a Queimação <img=stack_icons:burn,icon_size/> ao atingir.",
		zhCN = "投掷3枚火球， 命中时造成烧伤 <img=stack_icons:burn,icon_size/> 状态。 "
	},
	unit_description_fire_mage3 = {
		de = "Beschwört 5 verheerende Meteoriten, die bei einem Treffer Verbrennung <img=stack_icons:burn,icon_size/> verursachen.",
		en = "Призывает 5 сокрушительных метеоритов, каждый из которых при попадании накладывает <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/>.",
		es = "Invoca 5 meteoritos devastadores que infligen quemadura <img=stack_icons:burn,icon_size/> al golpear.",
		fr = "Invoque 5 météorites dévastatrices qui infligent Brûlure <img=stack_icons:burn,icon_size/> à l’impact.",
		ja = "破壊的な隕石を5つ召喚し、 命中時に火傷<img=stack_icons:burn,icon_size/>を与える。 ",
		ko = "강력한 운석 5개를 소환해 화상 <img=stack_icons:burn,icon_size/> 대미지를 입힙니다.",
		pl = "Przyzywa 5 niszczycielskich meteorów, które zadają oparzenie <img=stack_icons:burn,icon_size/>, gdy trafiają.",
		ptBR = "Conjura 5 meteoritos devastadores que causam a Queimação <img=stack_icons:burn,icon_size/> ao atingir.",
		zhCN = "召唤5颗高杀伤力的陨石， 命中时造成烧伤 <img=stack_icons:burn,icon_size/> 状态。 "
	},
	unit_name_ice_mage = {
		de = "Eismagier",
		en = "Ледяной маг",
		es = "Mago de hielo",
		fr = "Mage de glace",
		ja = "氷の魔術師",
		ko = "얼음 마법사",
		pl = "Mag lodu",
		ptBR = "Mago de Gelo",
		zhCN = "冰霜法师"
	},
	unit_description_ice_mage = {
		de = "Wirft einen Eissplitter, der bei Treffern <color=cold>Verkühlt</color><img=stack_icons:chilled,icon_size/> zufügt.",
		en = "Бросает ледяной осколок, который при попадании накладывает <color=cold>Озноб</color> <img=stack_icons:chilled,icon_size/>.",
		es = "Lanza 1 fragmento de hielo que inflige <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> al golpear.",
		fr = "Lance un éclat de glace qui applique <color=cold>Engourdissement</color><img=stack_icons:chilled,icon_size/> à l’impact.",
		ja = "氷の欠片を投げ、 命中時に<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を与える。 ",
		ko = "명중 시 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 를 유발하는 얼음 조각을 발사합니다.",
		pl = "Rzuca odłamkiem lodu, który przy trafieniu zadaje efekt <color=cold>wychłodzenie</color><img=stack_icons:chilled,icon_size/>.",
		ptBR = "Arremessa um fragmento de gelo que aplica a condição <color=cold>Refrigerado</color><img=stack_icons:chilled,icon_size/> ao acertar.",
		zhCN = "投掷1片冰晶， 命中时施加<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	unit_description_ice_mage2 = {
		de = "Wirft 3 Eissplitter, die bei Treffern <color=cold>Verkühlt</color><img=stack_icons:chilled,icon_size/> zufügen.",
		en = "Бросает 3 ледяных осколка, каждый из которых при попадании накладывает <color=cold>Озноб</color> <img=stack_icons:chilled,icon_size/>.",
		es = "Lanza 3 fragmentos de hielo que infligen <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> al golpear.",
		fr = "Lance 3 éclats de glace qui appliquent <color=cold>Engourdissement</color><img=stack_icons:chilled,icon_size/> à l’impact.",
		ja = "氷の欠片を3つ投げ、 命中時に<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を与える。 ",
		ko = "명중 시 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 를 유발하는 얼음 조각 3개를 발사합니다.",
		pl = "Rzuca 3 odłamki lodu, które przy trafieniu zadają efekt <color=cold>wychłodzenie</color><img=stack_icons:chilled,icon_size/>.",
		ptBR = "Arremessa 3 fragmentos de gelo que aplicam a condição <color=cold>Refrigerado</color><img=stack_icons:chilled,icon_size/> ao acertarem.",
		zhCN = "投掷3片冰晶， 命中时施加<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	unit_description_ice_mage3 = {
		de = "Erzeugt einen verheerenden <color=cold>Eisstrahl</color>, der bei Treffern <color=cold>Verkühlt</color><img=stack_icons:chilled,icon_size/> zufügt.",
		en = "Вызывает сокрушительный <color=cold>ледяной луч</color>, который при попадании накладывает <color=cold>Озноб</color> <img=stack_icons:chilled,icon_size/>.",
		es = "Invoca un devastador <color=cold>rayo de hielo</color> que inflige <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> al golpear.",
		fr = "Conjure un <color=cold>rayon de glace</color> dévastateur qui applique <color=cold>Engourdissement</color><img=stack_icons:chilled,icon_size/> à l’impact.",
		ja = "破壊的な<color=cold>氷のビーム</color>を放ち、 命中時に<color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を与える。 ",
		ko = "명중 시 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 를 유발하는 파괴적인 <color=cold>얼음 광선</color>을 만들어 냅니다.",
		pl = "Przywołuje niszczycielski <color=cold>strumień lodu</color>, który przy trafieniu zadaje efekt <color=cold>wychłodzenie</color><img=stack_icons:chilled,icon_size/>.",
		ptBR = "Conjura um <color=cold>feixe gélido</color> devastador que aplica a condição <color=cold>Refrigerado</color><img=stack_icons:chilled,icon_size/> ao acertar.",
		zhCN = "召唤1道毁灭性的<color=cold>寒冰射线</color>， 命中时施加<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	unit_name_plague_mage = {
		de = "Pestmagier",
		en = "Чумной маг",
		es = "Mago de plaga",
		fr = "Mage pestiféré",
		ja = "疫病の魔術師",
		ko = "전염병 마법사",
		pl = "Mag zarazy",
		ptBR = "Mago da Pestilência",
		zhCN = "瘟疫法师"
	},
	unit_description_plague_mage = {
		de = "Wirft einen Schleimklumpen, der bei Treffern <color=plague>Seuche</color><img=stack_icons:plague,icon_size/> zufügt.",
		en = "Бросает сгусток слизи, который при попадании накладывает <color=plague>Чуму</color> <img=stack_icons:plague,icon_size/>.",
		es = "Lanza 1 bola de baba que inflige <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> al golpear.",
		fr = "Lance un projectile gluant qui applique <color=plague>Peste</color><img=stack_icons:plague,icon_size/> à l’impact.",
		ja = "スライムの塊を投げ、 命中時に<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を与える。 ",
		ko = "명중 시 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 을 유발하는 슬라임 방울을 발사합니다.",
		pl = "Rzuca kulą śluzu, która przy trafieniu zadaje <color=plague>zarazę</color><img=stack_icons:plague,icon_size/>.",
		ptBR = "Arremessa uma gosma que aplica a condição <color=plague>Peste</color><img=stack_icons:plague,icon_size/> ao acertar.",
		zhCN = "投掷1团黏液， 命中时施加<color=cold>瘟疫</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	unit_description_plague_mage2 = {
		de = "Wirft 3 Schleimklumpen, die bei Treffern <color=plague>Seuche</color><img=stack_icons:plague,icon_size/> zufügen.",
		en = "Бросает 3 сгустка слизи, каждый из которых при попадании накладывает <color=plague>Чуму</color> <img=stack_icons:plague,icon_size/>.",
		es = "Lanza 3 bolas de baba que infligen <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> al golpear.",
		fr = "Lance 3 projectiles gluants qui appliquent <color=plague>Peste</color><img=stack_icons:plague,icon_size/> à l’impact.",
		ja = "スライムの塊を3つ投げ、 命中時に<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を与える。 ",
		ko = "명중 시 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 을 유발하는 슬라임 방울을 3개 발사합니다.",
		pl = "Rzuca 3 kule śluzu, które przy trafieniu zadają <color=plague>zarazę</color><img=stack_icons:plague,icon_size/>.",
		ptBR = "Arremessa 3 gosmas que aplicam a condição <color=plague>Peste</color><img=stack_icons:plague,icon_size/> ao acertarem.",
		zhCN = "投掷3团黏液， 命中时施加<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 状态。 "
	},
	unit_description_plague_mage3 = {
		de = "Beschwört eine giftige Wolke, die Gegnern in der Nähe kontinuierlich <color=plague>Seuche</color><img=stack_icons:plague,icon_size/> zufügt.",
		en = "Призывает ядовитое облако, которое непрерывно накладывает <color=plague>Чуму</color> <img=stack_icons:plague,icon_size/> на ближайших врагов.",
		es = "Invoca una nube tóxica que afecta de forma continuada a los enemigos cercanos, infligiéndoles <color=plague>plaga</color> <img=stack_icons:plague,icon_size/>.",
		fr = "Invoque un nuage toxique qui applique en continu <color=plague>Peste</color><img=stack_icons:plague,icon_size/> aux ennemis proches.",
		ja = "有毒な雲を召喚し、 近くの敵に継続的に<color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を与える。 ",
		ko = "근처의 적에게 지속적으로 <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 효과로 영향을 끼치는 독성 구름을 소환합니다.",
		pl = "Przywołuje toksyczną chmurę, która nieustannie zadaje pobliskim wrogom <color=plague>zarazę</color><img=stack_icons:plague,icon_size/>.",
		ptBR = "Invoca uma nuvem nociva que aflige continuamente os inimigos nas proximidades com a condição <color=plague>Peste</color><img=stack_icons:plague,icon_size/>.",
		zhCN = "召唤一道剧毒云雾， 持续对附近的敌人施加<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 状态。 "
	},
	unit_name_necromancer = {
		de = "Nekromant",
		en = "Некромант",
		es = "Nigromante",
		fr = "Nécromancien",
		ja = "ネクロマンサー",
		ko = "네크로맨서",
		pl = "Nekromanta",
		ptBR = "Necromante",
		zhCN = "亡灵法师"
	},
	unit_description_necromancer = {
		de = "Bei Kill: Erweckt ein mickriges Skelett zum Leben, das auf deiner Seite kämpft.",
		en = "При убийстве поднимает жалкого скелета, чтобы тот сражался на вашей стороне.",
		es = "Al matar, reanima un esqueleto enclenque que lucha en tu bando.",
		fr = "Lorsqu’il tue un ennemi, invoque un squelette chétif qui se bat à vos côtés.",
		ja = "キル時、 弱々しいガイコツを召喚し、 味方として戦わせる。 ",
		ko = "처치한 적을 아군 편에서 싸우는 약한 해골로 부활시킵니다",
		pl = "Po zabiciu wroga przyzywa słaby szkielet, który będzie dla ciebie walczył.",
		ptBR = "Ao abater, levanta um esqueleto fracote para lutar ao seu lado.",
		zhCN = "击杀时， 召唤1只弱小的骷髅为你而战。 "
	},
	unit_description_necromancer3 = {
		de = "Bei Kill: Erweckt ein mickriges Skelett zum Leben, das auf deiner Seite kämpft. Spaltet sich beim Tod in drei Nekromanten der Stufe 1 auf.",
		en = "При убийстве поднимает жалкого скелета, чтобы тот сражался на вашей стороне. При смерти распадается на трёх некромантов 1 ранга.",
		es = "Al matar, reanima un esqueleto enclenque que lucha en tu bando. Cuando muere, se descompone en 3 nigromantes de rango 1.",
		fr = "Lorsqu’il tue un ennemi, invoque un squelette chétif qui se bat à vos côtés. Lorsqu’il meurt, se divise en trois Nécromanciens de niveau 1.",
		ja = "キル時、 弱々しいガイコツを召喚し、 味方として戦わせる。 死亡時、 ティア1のネクロマンサー3体に分裂する。 ",
		ko = "처치한 적을 아군 편에서 싸우는 약한 해골로 부활시킵니다 사망하면, 1티어 네크로맨서 세명으로 나뉘어 집니다.",
		pl = "Po zabiciu wroga przyzywa słaby szkielet, który będzie dla ciebie walczył. Gdy ginie, rozpada się na trzech nekromantów poziomu 1.",
		ptBR = "Ao abater, levanta um esqueleto fracote para lutar ao seu lado. Ao morrer, se desfaz em três Necromantes de nível 1.",
		zhCN = "击杀时， 召唤1只弱小的骷髅为你而战。 死亡时， 分裂成3个1级亡灵法师。 "
	},
	unit_name_chopper = {
		de = "Häcksler",
		en = "Рубака",
		es = "Cortador",
		fr = "Hallebardier",
		ja = "裁断者",
		ko = "초퍼",
		pl = "Rębacz",
		ptBR = "Talhadora",
		zhCN = "砍刀手"
	},
	unit_description_chopper = {
		de = "Starker Angriff, aber schwache Verteidigung. Jagt den Gegner mit dem höchsten Leben.",
		en = "Бьёт сильно, но защищён слабо. Преследует врага с самым высоким здоровьем.",
		es = "Tiene un ataque potente, pero poca defensa. Persigue al enemigo que tenga mayor salud.",
		fr = "Attaque puissante mais défense faible. Pourchasse l’ennemi ayant les PV les plus élevés.",
		ja = "攻撃力が高いが、 防御力は低い。 最もHPが多い敵を狩る。 ",
		ko = "강한 공격력을 가졌지만, 방어력이 약합니다. 높은 체력으로 적들을 사냥합니다.",
		pl = "Ma wysoki poziom ataku, ale niski poziom obrony. Ściga wroga, który ma najwięcej zdrowia.",
		ptBR = "Tem um ataque forte, com defesa fraca. Ela irá em busca do inimigo com maior saúde.",
		zhCN = "攻击力强， 但防御力薄弱。 会追杀生命值最高的敌人。 "
	},
	unit_description_chopper3 = {
		de = "Starker Angriff, aber schwache Verteidigung. Jagt den Gegner mit dem höchsten Leben. Bei einem Kill entfesselt er einen <color=highlight>Spaltangriff</color>, der Gegnern in der Nähe schadet.",
		en = "Бьёт сильно, но защищён слабо. Преследует врага с самым высоким здоровьем. При убийстве обрушивает <color=highlight>широкий удар</color>, ранящий ближайших врагов.",
		es = "Tiene un ataque potente, pero poca defensa. Persigue al enemigo que tenga mayor salud. Al matar, lanza un ataque en <color=highlight>surco</color> que daña a los enemigos cercanos.",
		fr = "Attaque puissante mais défense faible. Pourchasse l’ennemi ayant les PV les plus élevés. Lorsqu’il tue un ennemi, déclenche une attaque de type <color=highlight>coup circulaire</color> qui blesse les ennemis proches.",
		ja = "攻撃力が高いが、 防御力は低い。 最もHPが多い敵を狩る。 キル時、 <color=highlight>薙ぎ払い</color>攻撃で近くの敵にダメージを与える。 ",
		ko = "강한 공격력을 가졌지만, 방어력이 약합니다. 높은 체력으로 적들을 사냥합니다. 적 처치 시, 근처의 적들에게 대미지를 주는 <color=highlight>가르기</color> 공격을 사용합니다.",
		pl = "Ma wysoki poziom ataku, ale niski poziom obrony. Ściga wroga, który ma najwięcej zdrowia. Gdy ginie, wykonuje <color=highlight>sieknięcie</color>, które rani pobliskich wrogów.",
		ptBR = "Tem um ataque forte, com defesa fraca. Ela irá em busca do inimigo com maior saúde. Ao abater o inimigo, libera um ataque de <color=highlight>corte</color> que causa dano aos inimigos nas proximidades.",
		zhCN = "攻击力强， 但防御力薄弱。 会追杀生命值最高的敌人。 击杀时， 进行1次<color=highlight>顺劈</color>攻击， 对附近敌人造成伤害。 "
	},
	unit_name_druid = {
		de = "Druide",
		en = "Друид",
		es = "Druida",
		fr = "Druide",
		ja = "ドルイド",
		ko = "드루이드",
		pl = "Druid",
		ptBR = "Druida",
		zhCN = "德鲁伊"
	},
	unit_description_druid = {
		de = "Beschwört magische <color=BEAST1>Ranken</color>, die dem Ziel <color=highlight>Verwurzelt</color><img=stack_icons:rooted,icon_size/> zufügen.",
		en = "Призывает магические <color=BEAST1>лозы</color>, накладывающие на цель <color=highlight>Обездвиживание</color> <img=stack_icons:rooted,icon_size/>.",
		es = "Invoca <color=BEAST1>enredaderas</color> mágicas que infligen <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/> al objetivo.",
		fr = "Invoque des <color=BEAST1>lianes</color> magiques qui appliquent <color=highlight>Immobilisation</color><img=stack_icons:rooted,icon_size/> à la cible.",
		ja = "魔法の<color=BEAST1>ツル</color>を召喚し、 対象に<color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>を与える。 ",
		ko = "대상을 <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 상태에 빠뜨리는 마법 <color=BEAST1>덩굴</color>을 소환합니다.",
		pl = "Przywołuje magiczne <color=BEAST1>pnącza</color>, które zadają celowi efekt <color=highlight>zakorzenienie</color><img=stack_icons:rooted,icon_size/>.",
		ptBR = "Conjura as <color=BEAST1>vinhas</color> mágicas que aplicam a condição <color=highlight>Enraizado</color><img=stack_icons:rooted,icon_size/> ao alvo.",
		zhCN = "召唤魔法<color=BEAST1>藤蔓</color>， 对目标施加<color=highlight>定身</color> <img=stack_icons:rooted,icon_size/> 状态。 "
	},
	unit_description_druid3 = {
		de = "Beschwört magische <color=BEAST1>Ranken</color>, die dem Ziel <color=highlight>Verwurzelt</color><img=stack_icons:rooted,icon_size/> zufügen. Jeder dritte Kill erschafft eine <color=BEAST1>fleischfressende Pflanze</color>, die Gegner in der Nähe angreift.",
		en = "Призывает магические <color=BEAST1>лозы</color>, накладывающие на цель <color=highlight>Обездвиживание</color> <img=stack_icons:rooted,icon_size/>. Каждое третье убийство порождает <color=BEAST1>плотоядное растение</color>, атакующее ближайших врагов.",
		es = "Invoca <color=BEAST1>enredaderas</color> mágicas que infligen <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/> al objetivo. Con cada tercer asesinato, se genera una <color=BEAST1>planta carnívora</color> que ataca a los enemigos cercanos.",
		fr = "Invoque des <color=BEAST1>lianes</color> magiques qui appliquent <color=highlight>Immobilisation</color><img=stack_icons:rooted,icon_size/> à la cible. Tous les trois ennemis tués, une <color=BEAST1>plante carnivore</color> apparaît et attaque les ennemis proches.",
		ja = "魔法の<color=BEAST1>ツル</color>を召喚し、 対象に<color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>を与える。 3回目のキルごとに、 近くの敵を攻撃する<color=BEAST1>肉食植物</color>を召喚する。 ",
		ko = "대상을 <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 상태에 빠뜨리는 마법 <color=BEAST1>덩굴</color>을 소환합니다. 적을 세 마리 처치할 때마다, 주변의 적을 공격하는 <color=BEAST1>육식 식물</color>을 소환합니다.",
		pl = "Przywołuje magiczne <color=BEAST1>pnącza</color>, które zadają efekt <color=highlight>zakorzenienie</color><img=stack_icons:rooted,icon_size/>. Co trzy zabicia tworzy <color=BEAST1>mięsożerną roślinę</color> atakującą pobliskich wrogów.",
		ptBR = "Conjura as <color=BEAST1>vinhas</color> mágicas que aplicam a condição <color=highlight>Enraizado</color><img=stack_icons:rooted,icon_size/> ao alvo. A cada terceira abate, uma <color=BEAST1>planta carnívora</color> aparece, atacando os inimigos nas proximidades.",
		zhCN = "召唤魔法<color=BEAST1>藤蔓</color>， 对目标施加<color=highlight>定身</color> <img=stack_icons:rooted,icon_size/> 状态。 每击杀3个敌人， 种下1株<color=BEAST1>食肉植物</color>攻击附近的敌人。 "
	},
	unit_name_quill_hog = {
		de = "Stachelschwein",
		en = "Иглоспин",
		es = "Puercoespín",
		fr = "Porc-épines",
		ja = "トゲ豚",
		ko = "퀼 호그",
		pl = "Poduszka na igły",
		ptBR = "Porco-Espinho Ardiloso",
		zhCN = "箭猪"
	},
	unit_description_quill_hog = {
		de = "Feuert drei Stachelgeschosse auf Gegner in der Nähe.",
		en = "Выпускает в ближайших врагов три игольчатых шипа.",
		es = "Lanza 3 proyectiles espinosos a los enemigos cercanos.",
		fr = "Tire trois projectiles d’épines sur les ennemis proches.",
		ja = "近くの敵に向かって、 3本のトゲを放つ。 ",
		ko = "주변의 적들에게 3개의 가시를 발사합니다.",
		pl = "Strzela trzema kręgosłupowymi pociskami w pobliskich wrogów.",
		ptBR = "Dispara três projéteis de espinhos contra inimigos nas proximidades.",
		zhCN = "向附近敌人发射3枚脊刺。 "
	},
	unit_description_quill_hog3 = {
		de = "Feuert fünf Stachelgeschosse auf Gegner in der Nähe.",
		en = "Выпускает в ближайших врагов пять игольчатых шипов.",
		es = "Lanza 5 proyectiles espinosos a los enemigos cercanos.",
		fr = "Tire cinq projectiles d’épines sur les ennemis proches.",
		ja = "近くの敵に向かって、 5本のトゲを放つ。 ",
		ko = "주변의 적들에게 5개의 가시를 발사합니다.",
		pl = "Strzela pięcioma kręgosłupowymi pociskami w pobliskich wrogów.",
		ptBR = "Dispara cinco projéteis de espinhos contra inimigos nas proximidades.",
		zhCN = "向附近敌人发射5枚脊刺。 "
	},
	unit_name_fire_elemental = {
		de = "Feuer-Elementar",
		en = "Огненный элементаль",
		es = "Elemental de fuego",
		fr = "Élémentaire de feu",
		ja = "炎の精霊",
		ko = "불의 정령",
		pl = "Żywiołak ognia",
		ptBR = "Elemental do Fogo",
		zhCN = "火元素"
	},
	unit_description_fire_elemental = {
		de = "Leibhaftiges Höllenfeuer. Fügt bei einem Treffer einen Stapel <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> zu.",
		en = "Воплощение адского пламени. При попадании накладывает 1 эффект <color=highlight>Горения</color> <img=stack_icons:burn,icon_size/>.",
		es = "La encarnación del fuego del infierno. Inflige una acumulación de <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/> al golpear.",
		fr = "Incarnation des flammes infernales. Applique un cumul de <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/> à l’impact.",
		ja = "業火の化身。 命中時、 <color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を1スタック与える。 ",
		ko = "지옥불의 화신입니다. 적을 공격해 <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 스택을 누적시킵니다.",
		pl = "Uosobienie piekła. Zadaje punkt efektu <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/> przy trafieniu.",
		ptBR = "É a encarnação do fogo infernal. Causa um acúmulo de <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/> ao atingir.",
		zhCN = "地狱火的化身， 命中时叠加一层<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 "
	},
	unit_name_healer_plant = {
		de = "Bepaloevera",
		en = "Доловера",
		es = "Dolovera",
		fr = "Dolovera",
		ja = "ドロヴェラ",
		ko = "돌로베라",
		pl = "Dolowera",
		ptBR = "Dolovera",
		zhCN = "朵洛薇拉"
	},
	unit_description_healer_plant = {
		de = "Heilt Verbündete in der Nähe.",
		en = "Исцеляет ближайших союзников.",
		es = "Cura a las unidades aliadas cercanas.",
		fr = "Soigne les unités alliées proches.",
		ja = "近くの味方を回復する。 ",
		ko = "주변 아군 유닛을 회복시킵니다",
		pl = "Leczy pobliskich sojuszników.",
		ptBR = "Cura os aliados nas proximidades.",
		zhCN = "治疗附近的友方单位。 "
	},
	unit_name_ice_elemental = {
		de = "Eis-Elementar",
		en = "Ледяной элементаль",
		es = "Elemental de hielo",
		fr = "Élémentaire de glace",
		ja = "氷の精霊",
		ko = "얼음의 정령",
		pl = "Żywiołak lodu",
		ptBR = "Elemental do Gelo",
		zhCN = "冰元素"
	},
	unit_description_ice_elemental = {
		de = "Aus den heulenden Winden der astralen Tundra herbeigerufen. Fügt bei einem Treffer einen Stapel <color=cold>Verkühlt</color> <img=stack_icons:chilled,icon_size/> zu.",
		en = "Призван из воющих ветров астральной тундры. При попадании накладывает 1 эффект <color=cold>Озноба</color> <img=stack_icons:chilled,icon_size/>.",
		es = "Invocado de los vientos aullantes de la tundra astral. Inflige una acumulación de <color=cold>enfriamiento</color> <img=stack_icons:chilled,icon_size/> al golpear.",
		fr = "Invoqué par les vents hurlants de la toundra astrale. Applique un cumul d’<color=cold>Engourdissement</color> <img=stack_icons:chilled,icon_size/> à l’impact.",
		ja = "風が吹きすさぶ星界のツンドラから召喚された。 命中時、 <color=cold>冷気</color> <img=stack_icons:chilled,icon_size/>を1スタック与える。 ",
		ko = "영계의 툰드라에서 울부짖는 바람으로부터 소환된 정령입니다. 적을 공격해 <color=cold>냉기</color> <img=stack_icons:chilled,icon_size/> 스택을 누적시킵니다.",
		pl = "Przywoływany spośród wyjącego wiatru astralnej tundry. Przy trafieniu zadaje punkt efektu <color=cold>wychłodzenie</color> <img=stack_icons:chilled,icon_size/>.",
		ptBR = "É conjurado dos ventos uivantes da tundra astral. Causa um acúmulo de <color=cold>Refrigerado</color> <img=stack_icons:chilled,icon_size/> ao atingir.",
		zhCN = "从星界苔原的狂风中召唤而来， 命中时叠加一层<color=cold>寒气</color> <img=stack_icons:chilled,icon_size/> 状态。 "
	},
	unit_name_piranha_plant = {
		de = "Carcipula",
		en = "Карципула",
		es = "Carcipula",
		fr = "Carcipula",
		ja = "カーシプーラ",
		ko = "카치풀라",
		pl = "Karcypuła",
		ptBR = "Carcípula",
		zhCN = "食人花"
	},
	unit_description_piranha_plant = {
		de = "Fleischfressende Pflanze.",
		en = "Хищное растение.",
		es = "Una planta carnívora.",
		fr = "Plante carnivore.",
		ja = "肉食植物。 ",
		ko = "육식성 식물입니다.",
		pl = "Mięsożerna roślina.",
		ptBR = "Uma planta carnívora.",
		zhCN = "肉食性植物。 "
	},
	unit_name_plague_elemental = {
		de = "Seuchen-Elementar",
		en = "Чумной элементаль",
		es = "Elemental de plaga",
		fr = "Élémentaire de peste",
		ja = "疫病の精霊",
		ko = "전염병의 정령",
		pl = "Żywiołak zarazy",
		ptBR = "Elemental da Peste",
		zhCN = "瘟疫元素"
	},
	unit_description_plague_elemental = {
		de = "Auferstanden aus den brodelnden Sümpfen der endlosen Pestmoore. Fügt bei einem Treffer einen Stapel <color=plague>Seuche</color> <img=stack_icons:plague,icon_size/> zu.",
		en = "Порождён кипящими трясинами бескрайних моровых болот. При попадании накладывает 1 эффект <color=plague>Чумы</color> <img=stack_icons:plague,icon_size/>.",
		es = "Generado de las pústulas hirvientes de las ciénagas de calamidades infinitas. Inflige una acumulación de <color=plague>plaga</color> <img=stack_icons:plague,icon_size/> al golpear.",
		fr = "Issu des marécages bouillonnants des landes infécondées. Applique un cumul de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> à l’impact.",
		ja = "完全に汚染された煮えたぎる沼から現れた。 命中時、 <color=plague>疫病</color> <img=stack_icons:plague,icon_size/>を1スタック与える。 ",
		ko = "끝이 보이지 않는, 끓어오르는 늪지로부터 소환된 정령입니다. <color=plague>전염병</color> <img=stack_icons:plague,icon_size/> 스택을 누적시킵니다.",
		pl = "Przyzywany z kipiących bagien pełnych zabójczej zarazy. Przy trafieniu zadaje punkt efektu <color=plague>zaraza</color> <img=stack_icons:plague,icon_size/>.",
		ptBR = "É gerado dos pântanos efervescentes dos pântanos de varíolas infinitos. Causa um acúmulo de <color=plague>Peste</color> <img=stack_icons:plague,icon_size/> ao atingir.",
		zhCN = "从无边无际的瘟疫沼泽中诞生。 命中时叠加一层<color=plague>瘟疫</color> <img=stack_icons:plague,icon_size/> 状态。 "
	},
	unit_name_thorns_plant = {
		de = "Kratzbeere",
		en = "Терновник",
		es = "Zarza",
		fr = "Ronce",
		ja = "イバラ",
		ko = "가시덤불",
		pl = "Ciernisty krzak",
		ptBR = "Espinheiro",
		zhCN = "荆棘丛"
	},
	unit_description_thorns_plant = {
		de = "Verschießt Stacheln auf zufällige Gegner.",
		en = "Выстреливает колючками в случайных врагов.",
		es = "Lanza espinas a enemigos al azar.",
		fr = "Lance des épines sur les ennemis de façon aléatoire.",
		ja = "ランダムな敵にトゲを飛ばす。 ",
		ko = "무작위 적에게 가시를 발사합니다.",
		pl = "Strzela kolcami w losowych wrogów.",
		ptBR = "Dispara farpas em inimigos aleatórios.",
		zhCN = "向随机敌人发射倒刺。 "
	},
	unit_name_unarmed = {
		de = "Peon",
		en = "Холоп",
		es = "Peón",
		fr = "Sous-fifre",
		ja = "召使い",
		ko = "일꾼",
		pl = "Prostak",
		ptBR = "Peão",
		zhCN = "苦力"
	},
	unit_description_unarmed = {
		de = "Fast nutzlos.",
		en = "Почти бесполезен.",
		es = "Es prácticamente inútil.",
		fr = "Pratiquement inoffensif.",
		ja = "ほぼ役に立たない。 ",
		ko = "별 쓸모가 없습니다.",
		pl = "Niemal bezużyteczny.",
		ptBR = "É quase que um inútil.",
		zhCN = "没什么用。 "
	},
	tome_heading_enemies = {
		de = "Gegner",
		en = "Враги",
		es = "Enemigos",
		fr = "Ennemis",
		ja = "敵",
		ko = "적",
		pl = "Wrogowie",
		ptBR = "Inimigos",
		zhCN = "敌方单位"
	},
	tome_heading_friendlies = {
		de = "Verbündete",
		en = "Союзники",
		es = "Aliados",
		fr = "Alliés",
		ja = "味方",
		ko = "아군",
		pl = "Sojusznicy",
		ptBR = "Aliados",
		zhCN = "友方单位"
	},
	tome_heading_items = {
		de = "Gegenstände",
		en = "Предметы",
		es = "Objetos",
		fr = "Objets",
		ja = "アイテム",
		ko = "아이템",
		pl = "Przedmioty",
		ptBR = "Itens",
		zhCN = "物品"
	},
	tome_heading_oaths = {
		de = "Eide",
		en = "Клятвы",
		es = "Juramentos",
		fr = "Serments",
		ja = "誓い",
		ko = "맹세",
		pl = "Przysięgi",
		ptBR = "Juramentos",
		zhCN = "誓言"
	},
	tome_heading_stacks = {
		de = "Stapel",
		en = "Стаки",
		es = "Acumulaciones",
		fr = "Cumuls",
		ja = "スタック",
		ko = "스택",
		pl = "Pkt efektu",
		ptBR = "Acúmulos",
		zhCN = "叠加状态"
	},
	tome_kills = {
		de = "Kills:",
		en = "Убийства:",
		es = "Asesinatos:",
		fr = "Victimes :",
		ja = "キル数： ",
		ko = "처치:",
		pl = "Zabójstwa:",
		ptBR = "Abates:",
		zhCN = "击杀数： "
	},
	max_items = {
		de = "Max.:",
		en = "Макс:",
		es = "Máx.:",
		fr = "Max :",
		ja = "最大： ",
		ko = "최대:",
		pl = "Maks.:",
		ptBR = "Máx.:",
		zhCN = "最大： "
	},
	max_stacks = {
		de = "Max. Stapel:",
		en = "Макс. стаки:",
		es = "Acumulaciones máximas:",
		fr = "Maximum de cumuls :",
		ja = "最大スタック数： ",
		ko = "최대 스택:",
		pl = "Maks. punkty efektu:",
		ptBR = "Acúmulos máximos:",
		zhCN = "最大叠加层数： "
	},
	stack_decay_duration = {
		de = "Stapel Schwind-Dauer:",
		en = "Время спада стаков:",
		es = "Tiempo de deterioro de acumulación:",
		fr = "Délai de disparition du cumul :",
		ja = "スタックの消失時間： ",
		ko = "스택 감쇠 시간:",
		pl = "Czas znikania efektu:",
		ptBR = "Tempo de deterioração do acúmulo:",
		zhCN = "叠加状态消失时间： "
	},
	enemy_name_beating_heart = {
		de = "Klopfendes Herz",
		en = "Бьющееся сердце",
		es = "Corazón latiente",
		fr = "Cœur battant",
		ja = "鼓動する心臓",
		ko = "두근대는 심장",
		pl = "Bijące serce",
		ptBR = "Coração Batendo",
		zhCN = "搏动之心"
	},
	enemy_description_beating_heart = {
		de = "Erweckt regelmäßig die Leichen der Gegner wieder zum Leben.",
		en = "Периодически возвращает к жизни трупы врагов.",
		es = "Devuelve la vida de forma periódica a cadáveres enemigos.",
		fr = "Ressuscite périodiquement les cadavres ennemis.",
		ja = "定期的に敵の死体を蘇らせる。 ",
		ko = "주기적으로 적의 시체를 부활시킵니다.",
		pl = "Co jakiś czas wskrzesza zmarłych wrogów.",
		ptBR = "Levanta e traz os corpos dos inimigos de volta à vida periodicamente.",
		zhCN = "定期将敌人的尸体复活。 "
	},
	enemy_name_blood_weeper = {
		de = "Blutheuler",
		en = "Кровоплакальщик",
		es = "Llorón sangriento",
		fr = "Pleure-sang",
		ja = "血涙を流す者",
		ko = "피눈물을 흘리는 자",
		pl = "Krwawa płaczka",
		ptBR = "Chorona Sangrenta",
		zhCN = "泣血者"
	},
	enemy_description_blood_weeper = {
		de = "Von einem Leben des Trübsals gezeichnet, verbringt er die Ewigkeit mit dem Weinen von Tränen aus Blut. Verleiht Verbündeten Stapel von <color=highlight>Macht</color> <img=stack_icons:power,icon_size/> und <color=highlight>Getarnt</color> <img=stack_icons:cloaked,icon_size/>.",
		en = "Проведя жизнь в скорби, теперь он вечность проливает кровавые слёзы. Наделяет ближайших союзников эффектами <color=highlight>Мощи</color> <img=stack_icons:power,icon_size/> и <color=highlight>Маскировки</color> <img=stack_icons:cloaked,icon_size/>",
		es = "Tras una vida de penurias, pasa la eternidad llorando lágrimas de sangre. Otorga a los aliados cercanos acumulaciones de <color=highlight>poder</color> <img=stack_icons:power,icon_size/> y de <color=highlight>velo</color> <img=stack_icons:cloaked,icon_size/>.",
		fr = "Après une vie de souffrances, il passe l’éternité à verser des larmes de sang. Applique des cumuls de <color=highlight>Puissance</color> <img=stack_icons:power,icon_size/> et <color=highlight>Camouflage</color> <img=stack_icons:cloaked,icon_size/> aux alliés proches.",
		ja = "悲しみに満ちた人生を送り、 永遠に血の涙を流している。 近くの味方に<color=highlight>力</color> <img=stack_icons:power,icon_size/>と<color=highlight>隠密</color> <img=stack_icons:cloaked,icon_size/>のスタックを与える。 ",
		ko = "슬픔이 가득한 삶을 보낸 뒤, 피눈물을 흘리며 영생을 삽니다. 근처의 아군 유닛에게 <color=highlight>힘</color> <img=stack_icons:power,icon_size/> 과 <color=highlight>은신</color> <img=stack_icons:cloaked,icon_size/> 스택을 부여합니다.",
		pl = "Po pełnym trudów życiu spędza teraz wieczność, płacząc krwawymi łzami. Wzmacnia pobliskich sojuszników punktami efektów <color=highlight>potęga</color> <img=stack_icons:power,icon_size/> i <color=highlight>osłona</color> <img=stack_icons:cloaked,icon_size/>",
		ptBR = "Após uma vida de sofrimento, passa a eternidade chorando lágrimas de sangue. Imbui os aliados nas proximidades com acúmulos de <color=highlight>Força</color> <img=stack_icons:power,icon_size/> e <color=highlight>Encoberto</color> <img=stack_icons:cloaked,icon_size/>.",
		zhCN = "在悲哀的人生终结之后， 无休无止地流淌着血泪。 向附近的友方单位施加<color=highlight>力量</color> <img=stack_icons:power,icon_size/> 和<color=highlight>隐蔽</color> <img=stack_icons:cloaked,icon_size/>状态。 "
	},
	enemy_name_corpses = {
		de = "Leichenhaufen",
		en = "Груда трупов",
		es = "Montón de cadáveres",
		fr = "Tas de cadavres",
		ja = "死体の山",
		ko = "시체 더미",
		pl = "Sterta zwłok",
		ptBR = "Pilha de Corpos",
		zhCN = "尸堆"
	},
	enemy_description_corpses = {
		de = "Erzeugt regelmäßig Kriecher",
		en = "Периодически порождает Ползунов.",
		es = "Genera arrastradores de forma periódica.",
		fr = "Génère des Rampants de façon périodique.",
		ja = "定期的にクローラーを召喚する。 ",
		ko = "주기적으로 크롤러를 만들어냅니다.",
		pl = "Co jakiś czas przyzywa pełzacze.",
		ptBR = "Gera os Rastejadores periodicamente.",
		zhCN = "定期出现蠕行者。 "
	},
	enemy_name_crawling_flesh = {
		de = "Kriecher",
		en = "Ползун",
		es = "Arrastrador",
		fr = "Rampant",
		ja = "クローラー",
		ko = "크롤러",
		pl = "Pełzacz",
		ptBR = "Rastejador",
		zhCN = "蠕行者"
	},
	enemy_description_crawling_flesh = {
		de = "Ein verstümmelter Strauchler, gefährlich in großen Gruppen.",
		en = "Изувеченный Шамблер, который всё же опасен, когда их приходит слишком много.",
		es = "Un cojeador mutilado que sigue siendo peligroso en grupos grandes.",
		fr = "Un Boîteux mutilé, mais qui reste dangereux lorsqu’il est accompagné d’un grand nombre de ses semblables.",
		ja = "脚をなくしたシャンブラーだが、 集団となれば危険。 ",
		ko = "신체가 크게 훼손된 샴블러입니다. 다수를 상대하게 되면 위험합니다.",
		pl = "Okaleczony człapacz, w dużych stadach wciąż może stanowić zagrożenie.",
		ptBR = "Um Arrastado mutilado, no entanto, é perigoso em grandes números.",
		zhCN = "失去双足的行尸， 一旦成批出现， 依然不容小觑。 "
	},
	enemy_name_doll = {
		de = "Agone",
		en = "Агонес",
		es = "Agonía",
		fr = "Agonie",
		ja = "アゴネス",
		ko = "아고네스",
		pl = "Agonia",
		ptBR = "Agonia",
		zhCN = "苦痛娃娃"
	},
	enemy_description_doll = {
		de = "Zum Leben erwecktes, mechanisches Spielzeug. Durchlebt furchtbare Alpträume, von denen sich die Erscheinungen des Friedhofs nähren. Seine Schreie fügen <color=highlight>Furcht</color> <img=stack_icons:fear,icon_size/> zu und es kann Ausgehöhlte Gefangene herbeirufen.",
		en = "Ожившая механическая игрушка. Её терзают кошмары, питающие призраков Кладбища. Её крики внушают <color=highlight>Страх</color> <img=stack_icons:fear,icon_size/>, и она способна призывать Выпотрошенных узников.",
		es = "Una muñeca mecánica que ha cobrado vida. Sueña terribles pesadillas que alimentan a las apariciones del cementerio. Sus gritos provocan <color=highlight>miedo</color> <img=stack_icons:fear,icon_size/> y es capaz de invocar prisioneros encerrados.",
		fr = "Ce jouet mécanique ayant pris vie fait d’horribles cauchemars qui nourrissent les apparitions du Cimetière. Ses cris appliquent <color=highlight>Frayeur</color> <img=stack_icons:fear,icon_size/> et elle peut invoquer des Prisonniers décérébrés.",
		ja = "命を吹き込まれた、 機械仕掛けのおもちゃ。 墓地の亡霊たちの栄養となる、 恐ろしい悪夢を見る。 悲鳴で<color=highlight>恐怖</color> <img=stack_icons:fear,icon_size/>を引き起こし、 捕らわれの囚人を召喚することができる。 ",
		ko = "살아 움직이는 기계식 장난감입니다. 묘지의 유령들에게 먹이가 되는 끔찍한 꿈을 꿉니다. 아고네스의 비명은 <color=highlight>공포</color> <img=stack_icons:fear,icon_size/>를 유발하고 잡아먹힌 자를 소환합니다.",
		pl = "Mechaniczna zabawka, która ożyła. Tworzy straszliwe senne koszmary, które karmią zjawy na cmentarzu. Jej krzyki wywołują <color=highlight>strach</color> <img=stack_icons:fear,icon_size/> i mogą przywoływać opętanych więźniów.",
		ptBR = "Um brinquedo mecânico trazido à vida. Gera terríveis pesadelos que alimentam as aparições do Cemitério. O seu grito causa <color=highlight>Medo</color> <img=stack_icons:fear,icon_size/>, e é capaz de conjurar Prisioneiros Ocos.",
		zhCN = "获得生命的机械玩具， 做着可怖的噩梦， 为墓地的幽灵提供精神食粮。 其尖叫声会引起<color=highlight>恐惧</color> <img=stack_icons:fear,icon_size/> 状态。 它还能召唤出被寄生的囚犯。 "
	},
	enemy_name_eyeball = {
		de = "Hex-Seher",
		en = "Прозорец порчи",
		es = "Vidente de maleficios",
		fr = "Voyant maudit",
		ja = "呪いの千里眼",
		ko = "저주받은 예언자",
		pl = "Odczarownik",
		ptBR = "Vidente Feiticeiro",
		zhCN = "邪法之瞳"
	},
	enemy_description_eyeball = {
		de = "Entfernt negative Stapel von Verbündeten in der Nähe.",
		en = "Снимает отрицательные эффекты с ближайших союзников.",
		es = "Elimina las acumulaciones negativas de los aliados cercanos.",
		fr = "Retire les cumuls de malus des alliés proches.",
		ja = "近くの味方からネガティブなスタックを解除する。 ",
		ko = "주변 아군의 디버프 스택을 제거합니다.",
		pl = "Usuwa złe efekty z pobliskich sojuszników.",
		ptBR = "Limpa os acúmulos negativos dos aliados nas proximidades.",
		zhCN = "清除附近盟友的负面状态。 "
	},
	enemy_name_flesh_behemoth = {
		de = "Fleischkoloss",
		en = "Плотяной бегемот",
		es = "Mastodonte de carne",
		fr = "Mastodonte de chair",
		ja = "肉の巨人",
		ko = "베히모스의 육신",
		pl = "Behemot ciała",
		ptBR = "Beemote de Carne",
		zhCN = "血肉巨人"
	},
	enemy_description_flesh_behemoth = {
		de = "Führt Klauenhiebe mit Flächenwirkung aus. Bei Kill: Erhält einen Stapel <color=highlight>Raserei</color> <img=stack_icons:frenzy,icon_size/>.",
		en = "Размашисто полосует когтями, нанося урон по площади. При убийстве получает 1 эффект <color=highlight>Ярости</color> <img=stack_icons:frenzy,icon_size/>.",
		es = "Realiza golpes de garras con área de efecto. Al matar, obtiene una acumulación de <color=highlight>frenesí</color> <img=stack_icons:frenzy,icon_size/>.",
		fr = "Réalise des frappes à effet de zone. Obtient un cumul de <color=highlight>Frénésie</color> <img=stack_icons:frenzy,icon_size/> lorsqu’il tue un ennemi.",
		ja = "爪を振り回し、 範囲攻撃する。 キル時、 <color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/>を1スタック獲得する。 ",
		ko = "발톱을 휘둘러 범위 공격을 가합니다. 해치우면 <color=highlight>광란</color> <img=stack_icons:frenzy,icon_size/> 스택이 누적됩니다.",
		pl = "Wykonuje zamaszyste sieknięcia będące atakami obszarowymi. Otrzymuje punkt efektu <color=highlight>szał</color> <img=stack_icons:frenzy,icon_size/> po zabiciu wroga.",
		ptBR = "Realiza pancadas com a garra na área de efeito. Ganha um acúmulo de <color=highlight>Frenesi</color> <img=stack_icons:frenzy,icon_size/> ao abater.",
		zhCN = "挥动利爪， 造成范围攻击。 击杀时， 获得一层<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/> 状态。 "
	},
	enemy_name_flesh_bulwark = {
		de = "Fleisch-Bastion",
		en = "Плотяной оплот",
		es = "Bastión de carne",
		fr = "Rempart de chair",
		ja = "肉の防護兵",
		ko = "중갑병의 육신",
		pl = "Bastion ciała",
		ptBR = "Baluarte de Carne",
		zhCN = "血肉盾兵"
	},
	enemy_description_flesh_bulwark = {
		de = "Verräter.",
		en = "Предатель.",
		es = "Es un traidor.",
		fr = "Traître.",
		ja = "裏切り者。 ",
		ko = "배신자입니다.",
		pl = "Zdrajca.",
		ptBR = "Traidor.",
		zhCN = "叛徒。 "
	},
	enemy_name_flesh_churl = {
		de = "Fleisch-Grobian",
		en = "Плотяной мужлан",
		es = "Patán de carne",
		fr = "Sabreur de chair",
		ja = "肉の暴漢",
		ko = "졸병의 육신",
		pl = "Kmiotek ciała",
		ptBR = "Vilão de Carne",
		zhCN = "血肉暴民"
	},
	enemy_description_flesh_churl = {
		de = "Verräter.",
		en = "Предатель.",
		es = "Es un traidor.",
		fr = "Traître.",
		ja = "裏切り者。 ",
		ko = "배신자입니다.",
		pl = "Zdrajca.",
		ptBR = "Traidor.",
		zhCN = "叛徒。 "
	},
	enemy_name_flesh_head = {
		de = "Der Hohle",
		en = "Пустой",
		es = "El macilento",
		fr = "Le Vide",
		ja = "ザ・ホロウ",
		ko = "허상",
		pl = "Skorupa",
		ptBR = "O Vazio",
		zhCN = "空壳"
	},
	enemy_description_flesh_head = {
		de = "Ein grässliches Monstrum. Schlaffes Fleisch hat den mächtigen Schädel ersetzt. Es beißt, es schreit (fügt <color=highlight>Furcht</color> <img=stack_icons:fear,icon_size/> zu) und es speit eine Vielzahl fleischiger Abscheulichkeiten aus.",
		en = "Гнусная мерзость: на месте могучего черепа разрослась обвислая плоть. Она кусает, вопит, внушая <color=highlight>Страх</color> <img=stack_icons:fear,icon_size/>, и изрыгает всевозможные порождения плоти.",
		es = "Una abominación horrible de carne crecida para remplazar la poderosa calavera. Muerde, grita (lo que inflige <color=highlight>miedo</color> <img=stack_icons:fear,icon_size/>) y genera varias monstruosidades carnosas.",
		fr = "De la chair flasque a poussé pour remplacer le crâne de cette abomination répugnante. Il mord, hurle (ce qui applique <color=highlight>Frayeur</color> <img=stack_icons:fear,icon_size/>) et invoque une multitude de monstruosités de chair.",
		ja = "強大な頭蓋骨に代わる垂れ下がった肉を持つ、 忌まわしい化け物。 噛みつき、 悲鳴で<color=highlight>恐怖</color> <img=stack_icons:fear,icon_size/>を引き起こし、 さまざまな肉の化け物を吐き出す。 ",
		ko = "더럽고 혐오스러운 존재입니다. 거대한 해골을 대체하기 위해 축 늘어진 살덩어리가 자라났습니다. 허상은 물어뜯고 비명을 지르며 (<color=highlight>공포</color> <img=stack_icons:fear,icon_size/> 유발) 다양한 종류의 끔찍한 살덩어리들을 토해냅니다.",
		pl = "Parszywa abominacja, porośnięta obwisłą skórą, która ma zastąpić potężną czaszkę. Gryzie i krzyczy (zadając <color=highlight>strach</color> <img=stack_icons:fear,icon_size/>), a ponadto przywołuje rozmaite cielesne monstra. ",
		ptBR = "Abominação desagradável, com uma carne flácida exposta para substituir o crânio poderoso. Ele morde, grita (causando <color=highlight>Medo</color> <img=stack_icons:fear,icon_size/>) e vomita uma variedade de monstruosidades carnudas.",
		zhCN = "令人作呕的畸形生物。 本属于强大颅骨的位置， 如今被下垂的肉块取代。 空壳会啃咬、 尖叫（引发<color=highlight>恐惧</color> <img=stack_icons:fear,icon_size/>）并吐出各种肉体的怪物。 "
	},
	enemy_name_flesh_mage = {
		de = "Heimtückischer Kadaver",
		en = "Вероломная туша",
		es = "Cadáver traicionero",
		fr = "Carcasse perfide",
		ja = "裏切り者の死体",
		ko = "배신자의 육신",
		pl = "Zdradzieckie truchło",
		ptBR = "Carcaça Traiçoeira",
		zhCN = "叛变的尸体"
	},
	enemy_description_flesh_mage = {
		de = "Der ultimative Verräter. Mischt magische Angriffe mit üblen Beschwörungen.",
		en = "Воплощённое предательство. Сплетает магические атаки с гнусным колдовством.",
		es = "El peor traidor de todos. Mezcla ataques mágicos con maldiciones.",
		fr = "La traîtrise incarnée ! Il allie attaques magiques et sortilèges maléfiques.",
		ja = "究極の裏切り者。 魔法攻撃と卑劣な召喚技を組み合わせて戦う。 ",
		ko = "최고위 배신자입니다. 마법 공격과 더러운 마술을 섞어가며 공격합니다.",
		pl = "Najgorszy zdrajca. Używa magicznych ataków i sztuki przyzywania.",
		ptBR = "O traidor supremo. Ele mistura os seus ataques com uma conjuração maligna.",
		zhCN = "大逆不道的大叛徒， 将魔法攻击与召唤技能融合在一起。 "
	},
	enemy_name_flesh_pikeman = {
		de = "Fleisch-Pikenier",
		en = "Плотяной пикинер",
		es = "Piquero de carne",
		fr = "Lancier de chair",
		ja = "肉の槍兵",
		ko = "창병의 육신",
		pl = "Włócznik ciała",
		ptBR = "Piqueiro de Carne",
		zhCN = "血肉枪兵"
	},
	enemy_description_flesh_pikeman = {
		de = "Verräter.",
		en = "Предатель.",
		es = "Es un traidor.",
		fr = "Traître.",
		ja = "裏切り者。 ",
		ko = "배신자입니다.",
		pl = "Zdrajca.",
		ptBR = "Traidor.",
		zhCN = "叛徒。 "
	},
	enemy_name_flesh_spitter = {
		de = "Spornspucker",
		en = "Шипоплюй",
		es = "Escupidor afilado",
		fr = "Crache-piquants",
		ja = "スパイクスピッター",
		ko = "스파이크 스피터",
		pl = "Plujący kolcami",
		ptBR = "Cuspidor de Espinhos",
		zhCN = "刺肉球"
	},
	enemy_description_flesh_spitter = {
		de = "Schleudert mehrere, missgebildete Zähne.",
		en = "Швыряет россыпи уродливых зубов.",
		es = "Lanza varios dientes malformados.",
		fr = "Projette une multitude de dents difformes.",
		ja = "変形した歯をいくつも飛ばす。 ",
		ko = "다수의 변형된 치아를 토해냅니다.",
		pl = "Miota licznymi zniekształconymi zębami.",
		ptBR = "Lança diversos dentes deformados.",
		zhCN = "喷吐畸形的牙齿攻击。 "
	},
	enemy_name_flesh_war_drummer = {
		de = "Fleisch-Kriegstrommler",
		en = "Плотяной барабанщик",
		es = "Tambor de guerra de carne",
		fr = "Tambour de guerre de chair",
		ja = "肉の戦の鼓手",
		ko = "고수의 육신",
		pl = "Dobosz ciała",
		ptBR = "Tambor de Guerra de Carne",
		zhCN = "血肉战鼓手"
	},
	enemy_description_flesh_war_drummer = {
		de = "Verräter.",
		en = "Предатель.",
		es = "Es un traidor.",
		fr = "Traître.",
		ja = "裏切り者。 ",
		ko = "배신자입니다.",
		pl = "Zdrajca.",
		ptBR = "Traidor.",
		zhCN = "叛徒。 "
	},
	enemy_name_flesh_wisp = {
		de = "Fleisch-Irrlicht",
		en = "Плотяной огонёк",
		es = "Quimera de carne",
		fr = "Chair follet",
		ja = "肉の亡霊",
		ko = "위스프의 육신",
		pl = "Duch ciała",
		ptBR = "Fogo-Fátuo de Carne",
		zhCN = "血肉精灵"
	},
	enemy_description_flesh_wisp = {
		de = "Halbkörperlicher Fleischgeist.",
		en = "Полубесплотный призрак из плоти.",
		es = "Un fantasma carnoso semisólido.",
		fr = "Fantôme de chair à corps semi-matériel.",
		ja = "半物質的な肉の亡霊。 ",
		ko = "반인반귀의 존재입니다.",
		pl = "Częściowo materialny duch ciała.",
		ptBR = "Um fantasma de carne semi corpóreo.",
		zhCN = "半肉身、 半灵体的鬼魂。 "
	},
	enemy_name_gladiator_boulder = {
		de = "Saxor",
		en = "Саксор",
		es = "Saxor",
		fr = "Saxor",
		ja = "サクソール",
		ko = "색소르",
		pl = "Saksor",
		ptBR = "Saxão",
		zhCN = "投石战士"
	},
	enemy_description_gladiator_boulder = {
		de = "Wirft riesige Felsen.",
		en = "Швыряет исполинские валуны.",
		es = "Lanza rocas enormes.",
		fr = "Lance d’énormes rochers.",
		ja = "巨大な岩を投げる。 ",
		ko = "거대한 돌을 던집니다.",
		pl = "Rzuca potężnymi głazami.",
		ptBR = "Arremessa pedregulhos gigantes.",
		zhCN = "投掷巨石攻击。 "
	},
	enemy_name_gladiator_commander = {
		de = "Imperator",
		en = "Император",
		es = "Imperator",
		fr = "Imperator",
		ja = "インペラトル",
		ko = "임페라토르",
		pl = "Imperator",
		ptBR = "Imperador",
		zhCN = "将军"
	},
	enemy_description_gladiator_commander = {
		de = "Kommandant. Mobilisiert Verbündete mit <color=highlight>Macht</color> <img=stack_icons:power,icon_size/> und <color=highlight>Gepanzert</color> <img=stack_icons:shielded,icon_size/>, verbreitet <color=highlight>Furcht</color> <img=stack_icons:fear,icon_size/> unter seinen Feinden und greift mit seinem Speer an.",
		en = "Полководец. Сплачивает союзников эффектами <color=highlight>Мощи</color> <img=stack_icons:power,icon_size/> и <color=highlight>Защиты</color> <img=stack_icons:shielded,icon_size/>, внушает врагам <color=highlight>Страх</color> <img=stack_icons:fear,icon_size/> и разит копьём.",
		es = "Es un comandante. Reúne a los enemigos con <color=highlight>poder</color> <img=stack_icons:power,icon_size/> y <color=highlight>escudo</color> <img=stack_icons:shielded,icon_size/>, inflige <color=highlight>miedo</color> <img=stack_icons:fear,icon_size/> a los enemigos y ataca con una lanza.",
		fr = "Cette unité de type Commandant rallie les unités alliées avec <color=highlight>Puissance</color> <img=stack_icons:power,icon_size/> et <color=highlight>Protection</color> <img=stack_icons:shielded,icon_size/>, inspire la <color=highlight>Frayeur</color> <img=stack_icons:fear,icon_size/> chez ses ennemis et attaque avec sa lance.",
		ja = "司令官。 <color=highlight>力</color> <img=stack_icons:power,icon_size/>と<color=highlight>防護</color> <img=stack_icons:shielded,icon_size/>で味方を鼓舞し、 敵に<color=highlight>恐怖</color> <img=stack_icons:fear,icon_size/>を与え、 槍で攻撃する。 ",
		ko = "지휘관입니다. <color=highlight>힘</color> <img=stack_icons:power,icon_size/> , <color=highlight>보호막</color> <img=stack_icons:shielded,icon_size/>으로 아군을 모으고, 적에게 <color=highlight>공포</color> <img=stack_icons:fear,icon_size/> 를 유발한 후 창을 사용해 공격합니다.",
		pl = "Przywódca. Motywuje sojuszników, zapewniając im <color=highlight>potęgę</color> <img=stack_icons:power,icon_size/> i <color=highlight>tarczę</color> <img=stack_icons:shielded,icon_size/>, a atakami włócznią wywołuje we wrogach <img=stack_icons:shielded,icon_size/>, inspires <color=highlight>strach</color> <img=stack_icons:fear,icon_size/>.",
		ptBR = "Comandante. Agrupa os inimigos com <color=highlight>Força</color> <img=stack_icons:power,icon_size/> e <color=highlight>Blindado</color> <img=stack_icons:shielded,icon_size/>, inspira <color=highlight>Medo</color> <img=stack_icons:fear,icon_size/> em seus inimigos e ataca usando a sua lança.",
		zhCN = "司令官， 用<color=highlight>力量</color> <img=stack_icons:power,icon_size/> 和<color=highlight>防护</color> <img=stack_icons:shielded,icon_size/> 状态激励盟友， 激发敌人的<color=highlight>恐惧</color> <img=stack_icons:fear,icon_size/>， 并用长矛发动攻击。 "
	},
	enemy_name_gladiator_shield = {
		de = "Scutor",
		en = "Скутор",
		es = "Scutor",
		fr = "Scutor",
		ja = "スキューター",
		ko = "스쿠터",
		pl = "Secutor",
		ptBR = "Scutor",
		zhCN = "盾卫"
	},
	enemy_description_gladiator_shield = {
		de = "Schwere Rüstung. Bei Kill: Erhält <color=highlight>Gepanzert</color> <img=stack_icons:shielded,icon_size/>.",
		en = "Тяжело бронирован. При убийстве получает 1 эффект <color=highlight>Защиты</color> <img=stack_icons:shielded,icon_size/>.",
		es = "Lleva mucha protección. Al matar, obtiene <color=highlight>escudo</color> <img=stack_icons:shielded,icon_size/>.",
		fr = "Unité lourdement blindée. Obtient <color=highlight>Protection</color> <img=stack_icons:shielded,icon_size/> lorsqu’il tue un ennemi.",
		ja = "重武装。 キル時、 <color=highlight>防護</color> <img=stack_icons:shielded,icon_size/>を獲得する。 ",
		ko = "중무장한 유닛입니다. 처치 시 <color=highlight>보호막</color> <img=stack_icons:shielded,icon_size/>을 획득합니다.",
		pl = "Mocno opancerzony. Po zabiciu wroga otrzymuje punkt efektu <color=highlight>tarcza</color> <img=stack_icons:shielded,icon_size/> ",
		ptBR = "Altamente blindado. Ganha <color=highlight>Blindado</color> <img=stack_icons:shielded,icon_size/> ao abater.",
		zhCN = "重甲兵， 击杀时获得一层<color=highlight>防护</color> <img=stack_icons:shielded,icon_size/> 状态。 "
	},
	enemy_name_gladiator_spear = {
		de = "Hastor",
		en = "Гастор",
		es = "Hastor",
		fr = "Hastor",
		ja = "ハスター",
		ko = "하스터",
		pl = "Hastor",
		ptBR = "Hastor",
		zhCN = "利矛兵"
	},
	enemy_description_gladiator_spear = {
		de = "Speerwerfer. Fügt bei einem Treffer <color=highlight>Brüchig</color> <img=stack_icons:brittle,icon_size/> zu.",
		en = "Метатель копий. При попадании накладывает <color=highlight>Хрупкость</color> <img=stack_icons:brittle,icon_size/>.",
		es = "Arroja lanzas. Al golpear, inflige <color=highlight>fragilidad</color> <img=stack_icons:brittle,icon_size/>.",
		fr = "Lanceur de lances. Applique <color=highlight>Fragilité</color> <img=stack_icons:brittle,icon_size/> à l’impact.",
		ja = "槍投げ兵。 命中時、 <color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/>を与える。 ",
		ko = "창을 던지는 유닛입니다. 적을 공격 시 <color=highlight>불안정</color> <img=stack_icons:brittle,icon_size/>을 유발합니다.",
		pl = "Rzuca włócznią. Przy trafieniu zadaje efekt <color=highlight>osłabienie</color> <img=stack_icons:brittle,icon_size/>",
		ptBR = "Lançador de lanças. Causa <color=highlight>Frágil</color> <img=stack_icons:brittle,icon_size/> ao atingir.",
		zhCN = "投掷长矛， 命中时造成<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/> 状态。 "
	},
	enemy_name_gladiator_sword = {
		de = "Gladior",
		en = "Гладиор",
		es = "Gladior",
		fr = "Gladior",
		ja = "グラディオール",
		ko = "글라디오르",
		pl = "Gladior",
		ptBR = "Gladior",
		zhCN = "角斗士"
	},
	enemy_description_gladiator_sword = {
		de = "Gewöhnlicher Fleisch-Gladiator. Bei Kill: Führt einen Spalt-Angriff aus.",
		en = "Обычный плотяной гладиатор. При убийстве проводит размашистый удар.",
		es = "Un gladiador de carne básico. Al matar, realiza un ataque en surco.",
		fr = "Gladiateur de chair de base. Effectue une attaque de type coup circulaire lorsqu’il tue un ennemi.",
		ja = "基本的な肉の剣闘士。 キル時、 薙ぎ払い攻撃をする。 ",
		ko = "기본적인 육신 검투사 유닛입니다. 처치 시 가르기 공격을 사용합니다.",
		pl = "Podstawowy gladiator. Po zabiciu wykonuje sieknięcie.",
		ptBR = "Gladiador de carne básico. Faz um ataque de corte ao abater.",
		zhCN = "初级的血肉角斗士， 击杀时造成顺劈攻击。 "
	},
	enemy_name_gladiator_warhammer = {
		de = "Mallor",
		en = "Маллор",
		es = "Mallor",
		fr = "Mallor",
		ja = "マロール",
		ko = "멜러",
		pl = "Mallor",
		ptBR = "Mallor",
		zhCN = "战锤兵"
	},
	enemy_description_gladiator_warhammer = {
		de = "Verursacht großen Flächenschaden mit seinem Kriegshammer.",
		en = "Своим боевым молотом наносит огромный урон по площади.",
		es = "Inflige mucho daño de área con su martillo de guerra.",
		fr = "Inflige d’importants dégâts de zone avec son marteau de guerre.",
		ja = "戦槌で範囲大ダメージを与える。 ",
		ko = "워해머를 사용해 강력한 범위 대미지를 줍니다.",
		pl = "Zadaje duże obrażenia obszarowe swoim młotem bojowym.",
		ptBR = "Causa grandes quantidades de dano na área de efeito com o seu martelo de guerra.",
		zhCN = "挥动战锤， 造成大量范围伤害。 "
	},
	enemy_name_goatman = {
		de = "Gehäuteter Ziegenmensch",
		en = "Освежёванный козлорыл",
		es = "Hombre cabra desollado",
		fr = "Homme-chèvre écorché",
		ja = "皮を剥がれたゴートマン",
		ko = "가죽이 벗겨진 고트맨",
		pl = "Oskórowany kozoczłek",
		ptBR = "Homem-Cabra Esfolado",
		zhCN = "剥皮山羊人"
	},
	enemy_description_goatman = {
		de = "Ziegenmensch-Krieger",
		en = "Воин-козлорыл.",
		es = "Un guerrero mitad hombre y mitad cabra.",
		fr = "Guerrier homme-chèvre.",
		ja = "ゴートマンの戦士。 ",
		ko = "고트맨 전사입니다.",
		pl = "Kozoczłek-wojownik.",
		ptBR = "Guerreiro homem-cabra.",
		zhCN = "山羊人战士。 "
	},
	enemy_name_goatman_shaman = {
		de = "Gehäuteter Schamane",
		en = "Освежёванный шаман",
		es = "Chamán desollado",
		fr = "Chaman écorché",
		ja = "皮を剥がれたシャーマン",
		ko = "가죽이 벗겨진 네크로맨서",
		pl = "Oskórowany szaman",
		ptBR = "Xamã Esfolado",
		zhCN = "剥皮萨满"
	},
	enemy_description_goatman_shaman = {
		de = "Bringt Verbündete in der Nähe zur <color=highlight>Raserei</color> <img=stack_icons:frenzy,icon_size/>.",
		en = "Повергает ближайших союзников в <color=highlight>Ярость</color> <img=stack_icons:frenzy,icon_size/>",
		es = "Inflige <color=highlight>frenesí</color> <img=stack_icons:frenzy,icon_size/> a los aliados cercanos.",
		fr = "Plonge les alliés proches dans un état de <color=highlight>Frénésie</color> <img=stack_icons:frenzy,icon_size/>.",
		ja = "近くの味方を<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/>状態にする。 ",
		ko = "주변의 아군 유닛을 <color=highlight>광란</color> <img=stack_icons:frenzy,icon_size/> 상태에 빠뜨립니다.",
		pl = "Daje pobliskim sojusznikom efekt <color=highlight>szał</color> <img=stack_icons:frenzy,icon_size/>",
		ptBR = "Leva os aliados nas proximidades ao <color=highlight>Frenesi</color> <img=stack_icons:frenzy,icon_size/>.",
		zhCN = "驱使附近的盟友进入<color=highlight>狂乱</color> <img=stack_icons:frenzy,icon_size/>状态。 "
	},
	enemy_name_gold_mimic = {
		de = "Erz-Mimic",
		en = "Архимимик",
		es = "Archimimo",
		fr = "Coffre archi-maudit",
		ja = "メガミミック",
		ko = "아크 미믹",
		pl = "Arcymimik",
		ptBR = "Mímico Supremo",
		zhCN = "大宝箱怪"
	},
	enemy_description_gold_mimic = {
		de = "Selten zu entdecken und Begegnungen werden noch seltener überlebt. Beißt und verursacht massiven Flächenschaden.",
		en = "Редко кому удаётся его заметить, и ещё реже - выжить, чтобы поведать об этом. Его укус обрушивает чудовищный урон по площади.",
		es = "Es difícil verlo y mucho más difícil sobrevivir para contarlo. Muerde e inflige muchísimo daño de área.",
		fr = "Il est rare de l’apercevoir et encore plus rare d’en réchapper pour le raconter. Ses morsures infligent des dégâts de zone considérables.",
		ja = "目撃されること自体珍しいが、 生き延びてその話を語る者はほとんどいない。 噛みついて範囲大ダメージを与える。 ",
		ko = "발견하기도 어렵지만, 살아남아서 이야기를 전하는 경우는 더욱 드뭅니다 물어뜯기로 커다란 범위 대미지를 줍니다.",
		pl = "Trudno go znaleźć, a jeszcze trudniej przeżyć starcie z nim. Jego ugryzienia to ataki obszarowe o olbrzymim zasięgu.",
		ptBR = "Raro de ser avistado e ainda mais raro ficar vivo para contar a história. Morde, causando um grande dano na área de efeito.",
		zhCN = "大宝箱怪本身就难得一见， 遇到它还能活下来的目击者更少见。 啃咬造成大范围的范围伤害。 "
	},
	enemy_name_grafter = {
		de = "Klotzer",
		en = "Сшиватель",
		es = "Carnicero",
		fr = "Greffeur",
		ja = "グラフター",
		ko = "그래프터",
		pl = "Szwacz skór",
		ptBR = "Escravo",
		zhCN = "缝合师"
	},
	enemy_description_grafter = {
		de = "Genießt das Erschaffen fleischiger Scheußlichkeiten. Verursacht Flächenschaden mit Sichel und Hackbeil. Speit Strauchler und Kriecher aus.",
		en = "С наслаждением творит плотяные мерзости. Наносит урон по площади серпом и тесаком. Изрыгает Шамблеров и Ползунов.",
		es = "Disfruta creando abominaciones carnosas. Inflige daño de área con la hoz y el cuchillo de carnicero. Genera cojeadores y arrastradores.",
		fr = "Prend plaisir à créer des monstres de chair. Inflige des dégâts de zone avec son hachoir et sa faucille. Invoque des Boîteux et des Rampants.",
		ja = "肉の化け物を楽しそうに作る。 鎌と大包丁で範囲ダメージを与える。 シャンブラーとクローラーを吐き出す。 ",
		ko = "살덩어리 흉물을 만들기를 즐기는 자입니다. 낫과 커다란 식칼을 사용해 범위 대미지를 줍니다. 샴블러와 크롤러를 뱉어냅니다.",
		pl = "Lubi tworzyć z ciała koszmarne potworności. Zadaje obrażenia obszarowe, używając sierpu i tasaka. Przywołuje człapaczy i pełzacze.",
		ptBR = "Gosta de criar abominações carnudas. Causa dano na área de efeito usando tanto a foice quanto o cutelo. Vomita Arrastados e Rastejadores.",
		zhCN = "热衷于缝制扭曲的肉体怪物。 使用镰刀和砍刀， 造成范围伤害。 吐出行尸和蠕行者。 "
	},
	enemy_name_large_biter = {
		de = "Verschlinger",
		en = "Пожиратель",
		es = "Devorador",
		fr = "Dévoreur",
		ja = "デヴォーラー",
		ko = "디바워러",
		pl = "Pożeracz",
		ptBR = "Devorador",
		zhCN = "吞噬者"
	},
	enemy_description_large_biter = {
		de = "Brutaler Flächen-Biss",
		en = "Свирепый укус, поражающий по площади.",
		es = "Tiene un mordisco terrible con área de efecto.",
		fr = "Effectue une morsure qui inflige des dégâts de zone dévastateurs.",
		ja = "激しく噛みつき、 範囲ダメージを与える。 ",
		ko = "매우 넓은 범위에 물어뜯기 공격을 합니다.",
		pl = "Jego ugryzienia to groźne ataki obszarowe.",
		ptBR = "Mordida perversa na área de efeito.",
		zhCN = "狠狠咬下， 造成范围伤害。 "
	},
	enemy_name_large_spider = {
		de = "Arachnoid",
		en = "Арахноид",
		es = "Aracnoide",
		fr = "Arachnoïde",
		ja = "アラクノイド",
		ko = "아라크노이드",
		pl = "Arachnoid",
		ptBR = "Aracnoide",
		zhCN = "巨蛛"
	},
	enemy_description_large_spider = {
		de = "Spinnenkönigin. Feuert Netze, die <color=highlight>Verwurzelt</color> <img=stack_icons:rooted,icon_size/> zufügen.",
		en = "Королева пауков. Выплёвывает сети, накладывающие <color=highlight>Обездвиживание</color> <img=stack_icons:rooted,icon_size/>",
		es = "La reina araña. Dispara telarañas que infligen <color=highlight>arraigo</color> <img=stack_icons:rooted,icon_size/>.",
		fr = "Reine araignée. Lance des toiles qui appliquent <color=highlight>Immobilisation</color> <img=stack_icons:rooted,icon_size/>.",
		ja = "クモの女王。 <color=highlight>拘束</color> <img=stack_icons:rooted,icon_size/>を与えるクモの巣を発射する。 ",
		ko = "여왕 거미입니다. <color=highlight>속박</color> <img=stack_icons:rooted,icon_size/> 대미지를 주는 거미줄을 발사합니다.",
		pl = "Królowa pająków. Strzela sieciami, które zadają efekt <color=highlight>zakorzenienie</color> <img=stack_icons:rooted,icon_size/>",
		ptBR = "Aranha-rainha. Dispara teias que causam <color=highlight>Enraizado</color> <img=stack_icons:rooted,icon_size/>.",
		zhCN = "蜘蛛女王， 喷吐蜘蛛网， 造成<color=highlight>定身</color> <img=stack_icons:rooted,icon_size/> 状态"
	},
	enemy_name_leggy_mounted = {
		de = "Berittener Strauchler",
		en = "Верховой Шамблер",
		es = "Cojeador montado",
		fr = "Boîteux monté",
		ja = "騎乗型シャンブラー",
		ko = "샴블러 기수",
		pl = "Człapacz-jeździec",
		ptBR = "Arrastado Guarnecido",
		zhCN = "行尸骑兵"
	},
	enemy_description_leggy_mounted = {
		de = "Strauchler, der auf einem Streitross reitet.",
		en = "Шамблер, восседающий на Скакуне.",
		es = "Un cojeador que cabalga sobre un cargador.",
		fr = "Un Boîteux monté à dos de Chargeur.",
		ja = "チャージャーの上に乗ったシャンブラー。 ",
		ko = "차져에 올라탄 샴블러입니다.",
		pl = "Człapacz dosiadający prędkiego rumaka.",
		ptBR = "É o Arrastado montado em um Corredor.",
		zhCN = "骑着血肉马的行尸。 "
	},
	enemy_name_leggy_only = {
		de = "Streitross",
		en = "Скакун",
		es = "Cargador",
		fr = "Chargeur",
		ja = "チャージャー",
		ko = "차져",
		pl = "Prędki rumak",
		ptBR = "Corredor",
		zhCN = "血肉马"
	},
	enemy_description_leggy_only = {
		de = "Grauenhaft schnell.",
		en = "Нечестиво быстр.",
		es = "Es rápido como un demonio.",
		fr = "Abominablement rapide.",
		ja = "恐ろしいほど速い。 ",
		ko = "지독할 정도로 빠르게 움직입니다.",
		pl = "Nienaturalnie szybki.",
		ptBR = "Absurdamente veloz.",
		zhCN = "快得可怕。 "
	},
	enemy_name_mimic = {
		de = "Mimic",
		en = "Мимик",
		es = "Mimo",
		fr = "Coffre maudit",
		ja = "ミミック",
		ko = "미믹",
		pl = "Mimik",
		ptBR = "Mímico",
		zhCN = "宝箱怪"
	},
	enemy_description_mimic = {
		de = "Schatztruhe, die zum Leben erwacht ist.",
		en = "Оживший сундук с сокровищами.",
		es = "Un cofre del tesoro con vida.",
		fr = "Quand un coffre au trésor prend vie.",
		ja = "命を吹き込まれた宝箱。 ",
		ko = "살아 움직이는 보물상자입니다.",
		pl = "Żywa skrzynia ze skarbem.",
		ptBR = "O baú do tesouro vem à vida.",
		zhCN = "获得生命的宝箱。 "
	},
	enemy_name_mortar_slime = {
		de = "Schleimstock",
		en = "Слизневый улей",
		es = "Colmena de baba",
		fr = "Ruche gluante",
		ja = "スライム・ハイヴ",
		ko = "슬라임 둥지",
		pl = "Śluzowy rój",
		ptBR = "Ninho de Slime",
		zhCN = "史莱姆巢"
	},
	enemy_description_mortar_slime = {
		de = "Schleimnest. Feuert Projektile wie ein Mörser und erzeugt kleinere Schleime.",
		en = "Гнездо слизи. Обстреливает врагов навесом, словно мортира, и порождает мелких слизней.",
		es = "Un nido de babas que dispara proyectiles y genera babas más pequeñas.",
		fr = "Un nid de mucus qui tire des projectiles de type mortier et invoque des mucus de petite taille.",
		ja = "スライムの巣。 迫撃砲のように弾を発射し、 小型のスライムを出現させる。 ",
		ko = "슬라임이 머무는 둥지입니다. 곡사포처럼 발사체를 발사하며, 작은 슬라임들을 만들어냅니다.",
		pl = "Gniazdo śluzu. Strzela pociskami niczym moździerz i przywołuje mniejsze kawałki śluzu.",
		ptBR = "Ninho das slimes. Dispara projéteis como se fossem morteiros e geram slimes menores.",
		zhCN = "史莱姆的巢穴， 会发射迫击炮一般的炮弹， 并产生较小的史莱姆。 "
	},
	enemy_name_nemesis = {
		de = "Nemesis",
		en = "Немезида",
		es = "Némesis",
		fr = "Némésis",
		ja = "ネメシス",
		ko = "네메시스",
		pl = "Nemezis",
		ptBR = "Nêmesis",
		zhCN = "附骨之疽"
	},
	enemy_description_nemesis = {
		de = "Schädelloser Kopf, der den Spieler unerbittlich verfolgt.",
		en = "Голова без черепа, неотступно преследующая игрока.",
		es = "Una cabeza sin calavera que sigue al jugador sin descanso.",
		fr = "Une tête dénuée de crâne qui suit inexorablement le joueur.",
		ja = "頭蓋骨のない頭。 執拗にプレイヤーを追う。 ",
		ko = "해골이 없는 머리입니다. 집요하게 플레이어를 추격합니다.",
		pl = "Pozbawiona czaszki głowa, która bezwzględnie ściga gracza.",
		ptBR = "Uma cabeça sem crânio que persegue o jogador de forma implacável.",
		zhCN = "没有头盖骨的头， 阴魂不散地跟随着玩家。 "
	},
	enemy_name_poison_flower = {
		de = "Pockenspore",
		en = "Моровая спора",
		es = "Poxespora",
		fr = "Sporepeste",
		ja = "ポックススポア",
		ko = "폭스포어",
		pl = "Kwiat morowy",
		ptBR = "Esporo da Varíola",
		zhCN = "毒雾花"
	},
	enemy_description_poison_flower = {
		de = "Giftpflanze die schädliches Gas freisetzt, das <color=highlight>Brüchig</color> <img=stack_icons:brittle,icon_size/> und <color=highlight>Schwäche</color> <img=stack_icons:feeble,icon_size/> zufügt.",
		en = "Ядовитый цветок, источающий зловонный газ, который накладывает <color=highlight>Хрупкость</color> <img=stack_icons:brittle,icon_size/> и <color=highlight>Слабость</color> <img=stack_icons:feeble,icon_size/>",
		es = "Una flor venenosa que genera gas nocivo que inflige <color=highlight>fragilidad</color> <img=stack_icons:brittle,icon_size/> y <color=highlight>debilidad</color> <img=stack_icons:feeble,icon_size/>.",
		fr = "Fleur empoisonnée produisant un gaz toxique qui applique <color=highlight>Fragilité</color> <img=stack_icons:brittle,icon_size/> et <color=highlight>Faiblesse</color> <img=stack_icons:feeble,icon_size/>.",
		ja = "毒ガスを放出する、 有毒な花。 ガスは<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/>と<color=highlight>非力</color> <img=stack_icons:feeble,icon_size/>を与える。 ",
		ko = "유독 가스를 내뿜는 독초입니다. <color=highlight>불안정</color> <img=stack_icons:brittle,icon_size/> , <color=highlight>약화</color> <img=stack_icons:feeble,icon_size/> 대미지를 줍니다.",
		pl = "Toksyczny kwiat, który emituje trujący gaz zadający efekty <color=highlight>osłabienie</color> <img=stack_icons:brittle,icon_size/> i <color=highlight>bezsilność</color> <img=stack_icons:feeble,icon_size/>",
		ptBR = "Uma flor venenosa que emite gás nocivo, que causa <color=highlight>Frágil</color> <img=stack_icons:brittle,icon_size/> e <color=highlight>Fracote</color> <img=stack_icons:feeble,icon_size/>.",
		zhCN = "散发毒雾的有毒植物， 其毒雾会施加 <color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/> 和 <color=highlight>虚弱</color> <img=stack_icons:feeble,icon_size/> 状态。 "
	},
	enemy_name_possessed = {
		de = "Ausgehöhlter Gefangener",
		en = "Выпотрошенный узник",
		es = "Prisionero encerrado",
		fr = "Prisonnier décérébré",
		ja = "捕らわれの囚人",
		ko = "피부가 벗겨진 죄수",
		pl = "Opętany więzień",
		ptBR = "Prisioneiro Oco",
		zhCN = "被寄生的囚犯"
	},
	enemy_description_possessed = {
		de = "Leiche, die von einem parasitären Fleisch-Irrlicht reanimiert wurde.",
		en = "Труп, оживлённый паразитом Плотяного огонька.",
		es = "Un cadáver reanimado por un parásito de quimera de carne.",
		fr = "Cadavre ranimé par un Chair follet parasite.",
		ja = "肉の亡霊に寄生されて蘇生した死体。 ",
		ko = "위스프의 육신이 기생하여 부활한 시체입니다.",
		pl = "Zwłoki opętane przez pasożyta: ducha ciała.",
		ptBR = "O corpo reanimado por um parasita do Fogo-Fátuo de Carne.",
		zhCN = "受到血肉精灵寄生， 因此复活的尸体。 "
	},
	enemy_name_regular_slime = {
		de = "Schleim-Hyperplasoid",
		en = "Слизневый гиперплазмид",
		es = "Hiperplasoide de baba",
		fr = "Hyperplasmide muqueux",
		ja = "スライム・ハイパープラソイド",
		ko = "초대형 슬라임",
		pl = "Śluzowy hiperplazm",
		ptBR = "Slime em Hiperplasia",
		zhCN = "史莱姆融合体"
	},
	enemy_description_regular_slime = {
		de = "Mehrere kleine, miteinander verschmolzene Schleime.",
		en = "Несколько мелких слизней, сросшихся в одно целое.",
		es = "Varias babas pequeñas que se han unido.",
		fr = "Agglomérat de mini-mucus.",
		ja = "複数の小型スライムが合わさったスライム。 ",
		ko = "여러 개의 작은 슬라임들이 서로 융합하였습니다.",
		pl = "Małe śluzy połączone ze sobą.",
		ptBR = "Diversas slimes pequenas fundidas.",
		zhCN = "多个小史莱姆融合形成的巨型史莱姆。 "
	},
	enemy_name_slime_boss = {
		de = "Schleimschlund",
		en = "Слизеутроба",
		es = "Fauces de baba",
		fr = "Gueule de mucus",
		ja = "スライム・マウ",
		ko = "슬라임 모",
		pl = "Śluzowa paszcza",
		ptBR = "Bucho de Slime",
		zhCN = "史莱姆巨喉"
	},
	enemy_description_slime_boss = {
		de = "Fauliger Abgrund und Quelle allen Schleims. Feuert Schmutz wie ein Mörser und beschwört endlose Wellen an Schleimen.",
		en = "Гнилая утроба, из которой берёт начало вся слизь. Извергает нечистоты навесом и призывает бесконечные волны слизней.",
		es = "Un hoyo putrefacto del que salen todas las babas. Lanza basura en forma de proyectil e invoca oleadas infinitas de baba.",
		fr = "Ce gouffre putride est l’origine de tous les mucus. Il projette des immondices à la manière d’un mortier et invoque des vagues incessantes de mucus.",
		ja = "あらゆるスライムを生み出す、 腐敗の塊。 迫撃砲のように汚物を発射し、 絶え間なくスライムを召喚する。 ",
		ko = "부패한 구멍으로 모든 슬라임들이 태어나는 곳입니다. 곡사포처럼 오물을 발사하고 끝없이 슬라임을 소환합니다.",
		pl = "Parszywe źródło całego śluzu. Strzela obślizgłą masą niczym moździerz i przywołuje jej niekończące się fale.",
		ptBR = "Uma pia pútrida e fonte de todas as slimes. Dispara a imundície como se fosse um morteiro e conjura ondas infinitas de slimes.",
		zhCN = "腐烂的坑洞， 一切史莱姆的源头。 投射污秽， 并召唤无穷无尽的史莱姆。 "
	},
	enemy_name_slug = {
		de = "Schneckling",
		en = "Слизнеголов",
		es = "Baboso",
		fr = "Mini-limace",
		ja = "スラグリング",
		ko = "슬러글링",
		pl = "Śluzowiec",
		ptBR = "Mordedora",
		zhCN = "泥脑袋"
	},
	enemy_description_slug = {
		de = "Widerlicher schneckenähnlicher Kopf.",
		en = "Омерзительная голова, похожая на слизня.",
		es = "Una cabeza con forma de babosa.",
		fr = "Tête en forme de limace répugnante.",
		ja = "吐き気を催す、 ナメクジのような頭。 ",
		ko = "역겨움을 자아내는 민달팽이처럼 생긴 머리입니다.",
		pl = "Ma paskudną, przypominającą ślimaczą głowę.",
		ptBR = "Uma lesma repugnante que se parece uma cabeça.",
		zhCN = "鼻涕虫似的脑袋， 令人作呕。 "
	},
	enemy_name_small_slime = {
		de = "Schleimling",
		en = "Слизёныш",
		es = "Limoso",
		fr = "Mini-mucus",
		ja = "スライムリング",
		ko = "슬라임링",
		pl = "Śluzak",
		ptBR = "Slimezinha",
		zhCN = "小史莱姆"
	},
	enemy_description_small_slime = {
		de = "Schwacher Biss. Bedrohlich in hoher Anzahl.",
		en = "Слабый укус. Опасен в больших количествах.",
		es = "Su ataque es débil, pero cuando se junta en hordas es muy peligroso.",
		fr = "Sa morsure inflige de faibles dégâts. Dangereux lorsqu’ils sont en grand nombre.",
		ja = "噛みつく力は弱いが、 集団となれば危険。 ",
		ko = "위력이 낮은 물어뜯기 공격을 합니다. 그렇지만 머릿수가 많아지면 위험합니다.",
		pl = "Ich ugryzienia nie są dokuczliwe, ale gdy jest ich dużo, stanowią zagrożenie.",
		ptBR = "Mordida fraca. É perigosa em grandes números.",
		zhCN = "咬合能力弱， 可一旦大规模聚集起来， 杀伤力不容小觑。 "
	},
	enemy_name_small_spider = {
		de = "Arachling",
		en = "Арахлинг",
		es = "Arañita",
		fr = "Mini-araignée",
		ja = "アラクリング",
		ko = "아라클링",
		pl = "Pajęczak",
		ptBR = "Pequeno Aracnídeo",
		zhCN = "小蜘蛛"
	},
	enemy_description_small_spider = {
		de = "Alleine keine Bedrohung ...",
		en = "В одиночку почти не опасен...",
		es = "No es ninguna amenaza por sí sola...",
		fr = "Seul, ne représente pas de menace.",
		ja = "単独では脅威にならない……",
		ko = "아라클링 그 자체로는 아무런 위협도 되지 않습니다...",
		pl = "Sam nie stanowi zagrożenia...",
		ptBR = "Sozinho, não apresenta ameaça alguma...",
		zhCN = "它本身并没有威胁……"
	},
	enemy_name_spitter_slime = {
		de = "Schlammspucker",
		en = "Грязеплюй",
		es = "Escupidor de lodo",
		fr = "Crache-limon",
		ja = "スラッジスピッター",
		ko = "슬러지 스피터",
		pl = "Brejowy pluj",
		ptBR = "Cuspidora de Lodo",
		zhCN = "污泥喷射者"
	},
	enemy_description_spitter_slime = {
		de = "Schleim mit rudimentärer Intelligenz. Bleibt auf Distanz und schleudert Brocken aus der Ferne.",
		en = "Слизень с зачатками разума. Держится поодаль и швыряет комья с расстояния.",
		es = "Baba con inteligencia rudimentaria. Mantiene la distancia y dispara desde lejos.",
		fr = "Mucus doté d’une intelligence rudimentaire. Il garde ses distances et lance des projectiles de loin.",
		ja = "初歩的な知能を持ったスライム。 距離を保ち、 遠くから粘液の塊を飛ばす。 ",
		ko = "기본적인 지능을 가진 슬라임입니다. 목표물과 거리를 유지하며, 멀리서 방울을 발사합니다.",
		pl = "Śluz obdarzony odrobiną inteligencji. Trzyma się z daleka i pluje we wrogów glutami.",
		ptBR = "Uma slime com inteligência rudimentar. Ela fica à distância e lança glóbulos de longe.",
		zhCN = "具备基础智力的史莱姆。 远离敌人， 从远处投掷块状粘液。 "
	},
	enemy_name_symbiote = {
		de = "Cacosidämon",
		en = "Какосидемон",
		es = "Arañeca",
		fr = "Cacosidémon",
		ja = "カコシデーモン",
		ko = "카코시데몬",
		pl = "Lalarachron",
		ptBR = "Demônia-do-Casulo",
		zhCN = "共生恶魔"
	},
	enemy_description_symbiote = {
		de = "Unheilige Allianz mit dem, was in der Unterwelt verbleiben sollte. Klauen verursachen Flächenschaden und flammende Projektile fügen <color=highlight>Verbrennung</color> <img=stack_icons:burn,icon_size/> zu.",
		en = "Нечестивый союз с тем, чему следовало бы навеки остаться внизу. Когти разят по площади, а пылающие снаряды накладывают <color=highlight>Горение</color> <img=stack_icons:burn,icon_size/>",
		es = "Una combinación impía con lo que debería permanecer bajo tierra. Las garras lanzan ataques con área de efecto y los proyectiles de fuego infligen <color=highlight>quemadura</color> <img=stack_icons:burn,icon_size/>.",
		fr = "Association contre nature de ce qui devrait rester à jamais enfoui dans les profondeurs. Ses coups de griffes infligent des dégâts de zone et ses projectiles enflammés appliquent <color=highlight>Brûlure</color> <img=stack_icons:burn,icon_size/>.",
		ja = "地獄に留まるべき存在と結びついている。 爪で範囲攻撃を与え、 炎の投射物で<color=highlight>火傷</color> <img=stack_icons:burn,icon_size/>を与える。 ",
		ko = "결코 지상에 나타나서는 안될 존재들과 부정한 동맹을 맺은 존재입니다. 발톱으로 범위 공격을 가하며, <color=highlight>화상</color> <img=stack_icons:burn,icon_size/> 대미지를 주는 화염 발사체를 쏘아댑니다.",
		pl = "Przeklęte połączenie istot, które nie powinny pojawiać się na powierzchni. Jego szpony zadają obrażenia obszarowe, a ogniste pociski - <color=highlight>oparzenie</color> <img=stack_icons:burn,icon_size/>",
		ptBR = "Uma parceria profana que deveria permanecer habitando as profundezas. As garras atacam causando dano na área de efeito e os projéteis flamejantes causam <color=highlight>Queimação</color> <img=stack_icons:burn,icon_size/>.",
		zhCN = "与本该留在地狱的怪物建立了不洁的合作关系。 利爪产生范围攻击， 投射物造成<color=highlight>烧伤</color> <img=stack_icons:burn,icon_size/> 状态。 "
	},
	enemy_name_treasure_amalgamation = {
		de = "Schatz-Amalgamation",
		en = "Амальгама сокровищ",
		es = "Amalgama de tesoros",
		fr = "Amalgame de trésors",
		ja = "宝の融合体",
		ko = "보물 융합체",
		pl = "Bryła skarbów",
		ptBR = "Amalgamação de Tesouro",
		zhCN = "宝藏融合体"
	},
	enemy_description_treasure_amalgamation = {
		de = "Zum Leben erwachte, vergessene Schätze.",
		en = "Забытое сокровище, обретшее жизнь.",
		es = "Tesoros olvidados que han cobrado vida.",
		fr = "Un trésor oublié qui reprend vie.",
		ja = "忘れられてから、 命を吹き込まれたお宝。 ",
		ko = "잊혀져 있던 보물이 살아 움직입니다.",
		pl = "Zapomniany skarb, który ożył.",
		ptBR = "Um tesouro esquecido que veio à vida.",
		zhCN = "被遗忘的宝藏获得了生命。 "
	},
	enemy_name_wailing_banshee = {
		de = "Klagende Banshee",
		en = "Стенающая банши",
		es = "Banshee gritona",
		fr = "Banshee hurlante",
		ja = "嘆き悲しむバンシー",
		ko = "통곡의 밴시",
		pl = "Zawodząca zjawa",
		ptBR = "Fantasma dos Lamentos",
		zhCN = "报丧女妖"
	},
	enemy_description_wailing_banshee = {
		de = "Geplagte Seele. Verursacht Flächenschaden mit Krallenhieben und verbreitet <color=highlight>Furcht</color> <img=stack_icons:fear,icon_size/> mit einem unmenschlichen Schrei.",
		en = "Истязаемая душа. Разит когтями по площади и внушает <color=highlight>Страх</color> <img=stack_icons:fear,icon_size/> своим нечеловеческим воплем.",
		es = "Un alma torturada. Los ataques con las garras infligen daño de área y los gritos inhumanos infligen <color=highlight>miedo</color> <img=stack_icons:fear,icon_size/>.",
		fr = "Âme torturée. Inflige des dégâts de zone avec ses coups de griffes et applique <color=highlight>Frayeur</color> <img=stack_icons:fear,icon_size/> avec ses hurlements inhumains.",
		ja = "苦悩する魂。 爪で範囲ダメージを与え、 人間とは思えない悲鳴を上げて<color=highlight>恐怖</color> <img=stack_icons:fear,icon_size/>を与える。 ",
		ko = "고문을 받다 사망한 영혼입니다. 발톱을 휘둘러 범위 공격을 하며, 잔혹한 비명으로 <color=highlight>공포</color> <img=stack_icons:fear,icon_size/>를 유발합니다.",
		pl = "Udręczona dusza. Zadaje obrażenia obszarowe zamaszystymi ciosami pazurami, a swoim nieludzkim krzykiem zadaje efekt <color=highlight>strach</color> <img=stack_icons:fear,icon_size/>.",
		ptBR = "Uma alma torturada. Causa dano na área de efeito usando as garras e inspira <color=highlight>Medo</color> <img=stack_icons:fear,icon_size/> com os seus gritos desumanos.",
		zhCN = "饱受折磨的灵魂。 挥动利爪造成范围伤害， 发出不似人类的尖叫声， 激发敌人的<color=highlight>恐惧</color> <img=stack_icons:fear,icon_size/>。 "
	},
	enemy_name_walking_flesh = {
		de = "Strauchler",
		en = "Шамблер",
		es = "Cojeador",
		fr = "Boîteux",
		ja = "シャンブラー",
		ko = "샴블러",
		pl = "Człapacz",
		ptBR = "Arrastado",
		zhCN = "行尸"
	},
	enemy_description_walking_flesh = {
		de = "Gewöhnliche Fleisch-Infanterie. Nutzt einen Hiebangriff",
		en = "Обычная плотяная пехота. Атакует размашистым ударом.",
		es = "Infantería de carne básica que realiza un ataque desgarrador.",
		fr = "Unité d’infanterie de base. Utilise une attaque de type balayage.",
		ja = "基本的な肉の歩兵。 振り攻撃を使う。 ",
		ko = "기본 육신 보병입니다. 범위 공격을 사용합니다.",
		pl = "Podstawowa jednostka piechoty ciała. Używa ataku z rozmachem.",
		ptBR = "Infantaria de carne básica. Usa um ataque de pancada.",
		zhCN = "基础的血肉步兵， 劈斩攻击。 "
	},
	enemy_name_wraith = {
		de = "Totengespenst",
		en = "Призрак",
		es = "Espectro",
		fr = "Spectre",
		ja = "レイス",
		ko = "망령",
		pl = "Widmo",
		ptBR = "Espectro",
		zhCN = "幽魂"
	},
	enemy_description_wraith = {
		de = "Untot. Fügt bei einem Treffer <color=highlight>Furcht</color> <img=stack_icons:fear,icon_size/> und bei einem Krit. <color=highlight>Brüchig</color> <img=stack_icons:brittle,icon_size/> zu.",
		en = "Нежить. При попадании накладывает <color=highlight>Страх</color> <img=stack_icons:fear,icon_size/>, а при критическом ударе - <color=highlight>Хрупкость</color> <img=stack_icons:brittle,icon_size/>.",
		es = "Un no muerto. Inflige <color=highlight>miedo</color> <img=stack_icons:fear,icon_size/> al golpear y <color=highlight>fragilidad</color> <img=stack_icons:brittle,icon_size/> al realizar un ataque crítico.",
		fr = "Mort-vivant. Applique <color=highlight>Frayeur</color> <img=stack_icons:fear,icon_size/> à l’impact et <color=highlight>Fragilité</color> <img=stack_icons:brittle,icon_size/> lors d’un coup critique.",
		ja = "不死者。 命中時に<color=highlight>恐怖</color> <img=stack_icons:fear,icon_size/>を与え、 クリティカル時に<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/>を与える。 ",
		ko = "언데드입니다. 공격 시 <color=highlight>공포</color> <img=stack_icons:fear,icon_size/>를 유발하고, 치명타 공격시 <color=highlight>불안정</color> <img=stack_icons:brittle,icon_size/>을 유발합니다.",
		pl = "Nieumarły. Przy trafieniu zadaje efekt <color=highlight>strach</color> <img=stack_icons:fear,icon_size/>, a przy ciosie kryt. również efekt <color=highlight>osłabienie</color> <img=stack_icons:brittle,icon_size/>.",
		ptBR = "Morto-vivo. Causa <color=highlight>Medo</color> <img=stack_icons:fear,icon_size/> ao atingir e <color=highlight>Frágil</color> <img=stack_icons:brittle,icon_size/> ao acertar um crítico.",
		zhCN = "不死者， 命中时施加<color=highlight>恐惧</color> <img=stack_icons:fear,icon_size/> 状态， 暴击时施加<color=highlight>脆弱</color> <img=stack_icons:brittle,icon_size/> 状态。 "
	},
	unit_stats_damage = {
		de = "Schaden",
		en = "Урон",
		es = "Daño",
		fr = "Dégâts",
		ja = "ダメージ",
		ko = "대미지",
		pl = "Obrażenia",
		ptBR = "Dano",
		zhCN = "伤害"
	},
	unit_stats_attack_cooldown = {
		de = "Angriffsabklingzeit",
		en = "Перезарядка атаки",
		es = "Recarga de ataque",
		fr = "Recharge de l’attaque",
		ja = "攻撃クールダウン",
		ko = "공격 초기화시간",
		pl = "Czas odnowienia ataku",
		ptBR = "Tempo de recarga do ataque",
		zhCN = "攻击冷却时间"
	},
	unit_stats_crit_chance = {
		de = "Kritische Trefferchance",
		en = "Шанс крит. удара",
		es = "Probabilidad de crítico",
		fr = "Proba. de coup critique",
		ja = "クリティカル率",
		ko = "치명타 확률",
		pl = "Szansa na cios kryt.",
		ptBR = "Chance de acerto crítico",
		zhCN = "暴击率"
	},
	unit_stats_crit_multiplier = {
		de = "Kritische Treffer Multiplikator",
		en = "Множитель крит. удара",
		es = "Multiplicador de crítico",
		fr = "Multiplicateur de coup critique",
		ja = "クリティカル倍率",
		ko = "치명타 배율",
		pl = "Mnożnik ciosu kryt.",
		ptBR = "Multiplicador de acerto crítico",
		zhCN = "暴击率加成"
	},
	unit_stats_knockback = {
		de = "Rückstoß",
		en = "Отбрасывание",
		es = "Retroceso",
		fr = "Recul",
		ja = "ノックバック",
		ko = "넉백",
		pl = "Odrzut",
		ptBR = "Empurrão",
		zhCN = "击退"
	},
	unit_stats_health = {
		de = "Max. Leben",
		en = "Макс. здоровье",
		es = "Salud máxima",
		fr = "PV max.",
		ja = "最大HP",
		ko = "최대 체력",
		pl = "Maks. zdrowie",
		ptBR = "Saúde máxima",
		zhCN = "最大生命值"
	},
	unit_stats_armor = {
		de = "Rüstung",
		en = "Броня",
		es = "Armadura",
		fr = "Armure",
		ja = "アーマー",
		ko = "방어력",
		pl = "Pancerz",
		ptBR = "Armadura",
		zhCN = "护甲"
	},
	unit_stats_dodge = {
		de = "Ausweichen",
		en = "Уклонение",
		es = "Esquiva",
		fr = "Esquive",
		ja = "回避率",
		ko = "회피",
		pl = "Unik",
		ptBR = "Esquiva",
		zhCN = "闪避率"
	},
	unit_stats_respawn_time = {
		de = "Wiedererweckungszeit",
		en = "Время возрождения",
		es = "Tiempo de regeneración",
		fr = "Temps de réapparition",
		ja = "リスポーン時間",
		ko = "부활 시간",
		pl = "Czas odradzania się",
		ptBR = "Tempo de renascimento",
		zhCN = "复活时间"
	},
	tier1 = {
		de = "Rekrut",
		en = "Новобранец",
		es = "Reclutar",
		fr = "Recrue",
		ja = "雇用",
		ko = "신병",
		pl = "Rekrut",
		ptBR = "Recruta",
		zhCN = "招募"
	},
	tier2 = {
		de = "Veteran",
		en = "Ветеран",
		es = "Veterano",
		fr = "Vétéran",
		ja = "熟練者",
		ko = "베테랑",
		pl = "Weteran",
		ptBR = "Veterano",
		zhCN = "老兵"
	},
	tier3 = {
		de = "Champion",
		en = "Чемпион",
		es = "Campeón",
		fr = "Champion",
		ja = "王者",
		ko = "챔피언",
		pl = "Czempion",
		ptBR = "Campeão",
		zhCN = "精锐"
	},
	insufficient = {
		de = "NICHT AUSREICHEND",
		en = "НЕДОСТАТОЧНО",
		es = "INSUFICIENTES",
		fr = "INSUFFISANT",
		ja = "不足",
		ko = "부족",
		pl = "ZA MAŁO",
		ptBR = "INSUFICIENTE",
		zhCN = "不足"
	},
	luck_drop = {
		de = "Glück!",
		en = "Удача!",
		es = "¡Qué suerte!",
		fr = "Chance !",
		ja = "Luck!",
		ko = "행운 발동!",
		pl = "Szczęście!",
		ptBR = "Sorte!",
		zhCN = "运气加成！ "
	},
	clear_the_dungeon = {
		de = "Restliche Gegner vernichten",
		en = "Победите оставшихся врагов",
		es = "Derrota a los enemigos restantes.",
		fr = "Éliminez les derniers ennemis restants.",
		ja = "残っている敵を倒せ",
		ko = "남은 적들을 처치하세요",
		pl = "Pokonaj pozostałych wrogów",
		ptBR = "Derrote os inimigos restantes",
		zhCN = "剿灭残余敌军"
	},
	threat_description_threat_discount_level = {
		de = "Gegner erscheinen in größerer Zahl.",
		en = "Враги появляются в большем количестве.",
		es = "Aparecen más enemigos.",
		fr = "Les ennemis sont plus nombreux.",
		ja = "敵の数が増える。 ",
		ko = "등장하는 적의 수가 크게 증가합니다.",
		pl = "Wrogów jest więcej.",
		ptBR = "Os inimigos aparecem em números maiores.",
		zhCN = "敌方数量增多。 "
	},
	threat_description_threat_damage_level = {
		de = "Gegner werden stärker.",
		en = "Враги становятся сильнее.",
		es = "Los enemigos son más fuertes.",
		fr = "Les ennemis sont plus puissants.",
		ja = "敵が強くなる。 ",
		ko = "적이 더욱 강해집니다.",
		pl = "Wrogowie stają się silniejsi.",
		ptBR = "Os inimigos se fortalecem.",
		zhCN = "敌方力量增强。 "
	},
	threat_description_threat_health_level = {
		de = "Gegner werden widerstandsfähiger.",
		en = "Враги становятся выносливее.",
		es = "Los enemigos son más resistentes.",
		fr = "Les ennemis sont plus résistants.",
		ja = "敵の耐久力が増す。 ",
		ko = "적의 회복력이 증가합니다.",
		pl = "Wrogowie stają się bardziej wytrzymali.",
		ptBR = "Os inimigos se tornam mais resilientes.",
		zhCN = "敌方耐久度增强。 "
	},
	challenge_reward = {
		de = "Belohnung",
		en = "Награда",
		es = "Recompensa",
		fr = "Récompense",
		ja = "報酬",
		ko = "보상",
		pl = "Nagroda",
		ptBR = "Recompensa",
		zhCN = "奖励"
	},
	challenge_completed = {
		de = "Herausforderung abgeschlossen",
		en = "Испытание завершено",
		es = "Desafío completado",
		fr = "Défi terminé !",
		ja = "チャレンジクリア",
		ko = "챌린지 완료",
		pl = "Ukończono wyzwanie",
		ptBR = "Desafio concluído",
		zhCN = "挑战已完成"
	},
	challenge_title_gong = {
		de = "Echos der Schlacht",
		en = "Эхо битвы",
		es = "Ecos de la batalla",
		fr = "Échos du combat",
		ja = "戦の木霊",
		ko = "전장의 메아리",
		pl = "Echa bitwy",
		ptBR = "Ecos da Batalha",
		zhCN = "战争残响"
	},
	challenge_description_gong = {
		de = "Der Gong <waveletters>lockt</waveletters> zum Anschlagen ...<br/><br/>Welche Schrecken wird er heraufbeschwören?",
		en = "Гонг <waveletters>манит</waveletters> ударить по нему...<br/><br/>Какие ужасы он призовет?",
		es = "El gong <waveletters>te llama</waveletters> para que lo golpees...<br/><br/>¿Qué terrores invocará?",
		fr = "Le gong <waveletters>demande</waveletters> à être frappé...<br/><br/>Mais quelles horreurs fera-t-il apparaître ?",
		ja = "ドラが鳴らしてくれと<waveletters>合図</waveletters>している……<br/><br/>どんな恐ろしいものが召喚されるのだろうか？ ",
		ko = "징을 울리라고 <waveletters>손짓</waveletters>하고 있습니다...<br/><br/>어떤 무서운 일이 벌어질까요?",
		pl = "Gong <waveletters>wzywa</waveletters>, by w niego uderzyć...<br/><br/>Jakie koszmary przywoła?",
		ptBR = "O gongo <waveletters>acena</waveletters> para ser tocado...<br/><br/>Quais terrores ele o conjurará?",
		zhCN = "战锣<waveletters>渴望</waveletters>被人鸣响。 <br/><br/>敲响它， 它会召来何等恐怖的景象呢？ "
	},
	challenge_title_time_well = {
		de = "Brunnen der Zeit",
		en = "Колодец времени",
		es = "Pozo del tiempo",
		fr = "Puits du temps",
		ja = "時間の源",
		ko = "시간의 우물",
		pl = "Studnia Czasu",
		ptBR = "Roda do Tempo",
		zhCN = "时光之井"
	},
	challenge_description_time_well = {
		de = "Genieße die Gegenwart; opfere die Zukunft.<br/><br/>Erhöhe dauerhaft die Rate, mit der die <color=bad_red><shakeletters>Dungeon-Bedrohung</shakeletters></color> steigt, um 5 %.",
		en = "Наслаждайтесь настоящим; пожертвуйте будущим.<br/><br/>Скорость роста <color=bad_red><shakeletters>угрозы подземелья</shakeletters></color> навсегда увеличивается на 5%.",
		es = "Disfruta el presente, sacrifica el futuro.<br/><br/>Aumenta permanentemente en un 5 % la frecuencia a la que se incrementa el nivel de <color=bad_red><shakeletters>amenaza de la mazmorra</shakeletters></color>.",
		fr = "Vivez le présent, sacrifiez l’avenir.<br/><br/>Augmente de façon permanente la rapidité avec laquelle la <color=bad_red><shakeletters>dangerosité du donjon</shakeletters></color> augmente de 5 %.",
		ja = "未来を犠牲に、 今を享受せよ。 <br/><br/><color=bad_red><shakeletters>ダンジョンの脅威</shakeletters></color>の上昇速度が永続的に5%増加する。 ",
		ko = "지금 현재를 즐기고; 마래를 희생하십시오.<br/><br/><color=bad_red><shakeletters>던전 위험도</shakeletters></color>가 증가하는 속도가 영구적으로 5% 빨라집니다.",
		pl = "Ciesz się teraźniejszością, poświęć przyszłość.<br/><br/>Na stałe zwiększa prędkość zwiększania się <color=bad_red><shakeletters>poziomu zagrożenia</shakeletters></color> o 5%.",
		ptBR = "Desfrute do presente; sacrifique o futuro.<br/><br/>Aumenta permanentemente a taxa com que a <color=bad_red><shakeletters>ameaça da masmorra</shakeletters></color> aumenta em 5%.",
		zhCN = "牺牲将来， 及时行乐。 <br/><br/>永久增加5%<color=bad_red><shakeletters>地城威胁值</shakeletters></color>上涨速度。 "
	},
	challenge_title_sacrificial_altar = {
		de = "Opferaltar",
		en = "Жертвенный алтарь",
		es = "Altar de sacrificios",
		fr = "Autel sacrificiel",
		ja = "生贄の祭壇",
		ko = "희생의 제단",
		pl = "Ołtarz ofiarny",
		ptBR = "Altar do Sacrifício",
		zhCN = "祭坛"
	},
	challenge_description_sacrificial_altar = {
		de = "Der Altar verlangt ein Pfund Fleisch, aber vielleicht reichen auch Knochen aus.<br/><br/>Alle Einheiten in deinem Trupp erleiden <color=bad_red><shakeletters>Schaden</shakeletters></color> in Höhe von 75 % ihres verbleibenden Lebens.",
		en = "Алтарь требует фунт плоти, но, возможно, кости тоже сгодятся.<br/><br/>Все бойцы вашего отряда <color=bad_red><shakeletters>получат урон</shakeletters></color>, равный 75% от их оставшегося здоровья.",
		es = "El altar exige un sacrificio de carne, pero quizá baste con huesos.<br/><br/>Todas las unidades de tu pelotón <color=bad_red><shakeletters>sufren daño</shakeletters></color> igual al 75 % de su salud restante.",
		fr = "L’autel exige une livre de chair, mais peut-être que des ossements suffiront...<br/><br/>Toutes les unités de votre escouade <color=bad_red><shakeletters>subissent des dégâts</shakeletters></color> à hauteur de 75 % de leurs PV restants.",
		ja = "祭壇が要求しているのは肉の山だが、 骨でも十分だろう。 <br/><br/>部隊の全ユニットが、 残りHPの75%に等しい<color=bad_red><shakeletters>ダメージを受ける</shakeletters></color>。 ",
		ko = "제단에는 1파운드의 살덩어리를 바쳐야 합니다만, 뼈를 바치는 것도 문제없을 겁니다.<br/><br/>분대의 모든 유닛들이 남은 체력의 75%에 해당하는 <color=bad_red><shakeletters>대미지를 입습니다</shakeletters></color>.",
		pl = "Ołtarz żąda funta ciała, ale może kość wystarczy.<br/><br/>Wszystkie jednostki w twoim oddziale <color=bad_red><shakeletters>otrzymają obrażenia</shakeletters></color> równe 75% obecnego zdrowia.",
		ptBR = "O altar exige um quilo de carne, mas talvez ossos deem conta do recado.<br/><br/>Todas as unidades em sua equipe irão <color=bad_red><shakeletters>sofrer dano</shakeletters></color> equivalente a 75% de sua saúde restante.",
		zhCN = "需要一磅血肉作为祭品， 不过只献上骨头应该也足够了。 <br/><br/>战队中所有单位将<color=bad_red><shakeletters>受到伤害</shakeletters></color>， 伤害等于其剩余生命值的75%。 "
	},
	challenge_title_whirlpool = {
		de = "Strudel",
		en = "Водоворот",
		es = "Remolino",
		fr = "Tourbillon temporel",
		ja = "渦巻",
		ko = "월풀",
		pl = "Wir",
		ptBR = "Vórtice",
		zhCN = "涡流"
	},
	challenge_description_whirlpool = {
		de = "Wenn du mit dem, was du jetzt weißt, in der Zeit zurückgehen könntest ... Würdest du es tun?<br/><br/><br/>Kehre an den Anfang der vorherigen Ebene zurück. Die angewachsene <color=bad_red><shakeletters>Dungeon-Bedrohung</shakeletters></color> bleibt bestehen.",
		en = "Если бы вы могли вернуться назад во времени с тем, что знаете сейчас... сделали бы это?<br/><br/><br/>Вернуться в начало предыдущего этажа. Накопленная <color=bad_red><shakeletters>угроза подземелья</shakeletters></color> сохранится.",
		es = "Si pudieras volver atrás en el tiempo sabiendo lo que sabes ahora..., ¿lo harías?<br/><br/><br/>Vuelves al inicio de la planta anterior. Se mantiene el nivel de <color=bad_red><shakeletters>amenaza de la mazmorra</shakeletters></color> acumulado.",
		fr = "Si vous pouviez retourner dans le passé avec ce que vous savez maintenant... Le feriez-vous ?<br/><br/><br/>Retournez au début du niveau précédent. La <color=bad_red><shakeletters>dangerosité du donjon</shakeletters></color> accumulée reste telle quelle.",
		ja = "今の知識を持って過去に戻れるとしたら…… どうする？ <br/><br/><br/>蓄積された<color=bad_red><shakeletters>ダンジョンの脅威</shakeletters></color>はそのままで、 前のフロアのスタート地点に戻る。 ",
		ko = "현재 알고 있는 것을 가지고 과거로 돌아갈 수 있다면... 어떻게 하시겠습니까?<br/><br/><br/>이전층의 시작 지점으로 돌아갑니다. 누적된 <color=bad_red><shakeletters>던전 위험도</shakeletters></color>는 그대로 유지됩니다.",
		pl = "Gdyby można było cofnąć czas, ale zachowując całą swoją obecną wiedzę... zdecydowałbyś się na to?<br/><br/><br/>Wróć na początek poprzedniego piętra. Zachowany zostanie aktualny <color=bad_red><shakeletters>poziom zagrożenia</shakeletters></color>.",
		ptBR = "Se você pudesse voltar no tempo levando tudo o que você já sabe... Você voltaria?<br/><br/><br/>Volte ao início do andar anterior. Toda a <color=bad_red><shakeletters>ameaça acumulada da masmorra</shakeletters></color> permanecerá.",
		zhCN = "如果能带着记忆回溯时间…… 你愿意吗？ <br/><br/><br/>回到上一楼层的起点。 累计的<color=bad_red><shakeletters>地城威胁值</shakeletters></color>保持不变。 "
	},
	challenge_title_raise_the_flag = {
		de = "Banner der Knochen",
		en = "Знамя костей",
		es = "Estandarte de huesos",
		fr = "Oriflamme osseux",
		ja = "骨の旗",
		ko = "뼈의 깃발",
		pl = "Kościany sztandar",
		ptBR = "Estandarte de Ossos",
		zhCN = "骸骨军旗"
	},
	challenge_description_raise_the_flag = {
		de = "Steigere die Moral – und bringe deine Feinde gegen dich auf. <br/><br/>Bleibe im markierten Bereich, bis die Flagge gehisst ist.",
		en = "Поднимите боевой дух и раззадорьте врагов.<br/><br/>Оставайтесь в отмеченной зоне, пока знамя не будет поднято.",
		es = "Aumenta la moral y enfada a tus rivales.<br/><br/>Quédate dentro del área indicada hasta que se ice la bandera.",
		fr = "Renforce le moral de vos troupes et provoque vos ennemis.<br/><br/>Restez dans la zone indiquée jusqu’à ce que l’étendard soit entièrement levé.",
		ja = "士気を高め、 敵に対抗せよ。 <br/><br/>旗が掲げられるまで、 指定されたエリア内に留まれ。 ",
		ko = "사기를 올려 적들을 물리치십시오.<br/><br/>깃발이 세워질 때까지 표시된 영역에 머무르십시오.",
		pl = "Zwiększa morale - i drażni twoich wrogów.<br/><br/>Pozostań na wyznaczonym obszarze, aż sztandar zostanie wzniesiony.",
		ptBR = "Aumento de moral - e hostilização de seus inimigos.<br/><br/>Fique dentro da área indicada até que a bandeira seja erguida.",
		zhCN = "提振士气， 英勇杀敌。 <br/><br/>在所示范围圈內等待军旗升起。 "
	},
	challenge_title_nemesis = {
		de = "Nemesis",
		en = "Немезида",
		es = "Némesis",
		fr = "Némésis",
		ja = "破滅",
		ko = "네메시스",
		pl = "Nemezis",
		ptBR = "Nêmesis",
		zhCN = "附骨之疽"
	},
	challenge_description_nemesis = {
		de = "<shakeletters>Unerbittliche</shakeletters> Verfolgung; schlaffes Fleisch, das verzweifelt nach der formgebenden Kraft der Knochen strebt, um ihre mächtige Belastbarkeit spüren zu können.<br/><br/>Ein starker Feind wird dich für den Rest des Laufs verfolgen.",
		en = "Оно преследует вас <shakeletters>неотступно</shakeletters>; обвисшая плоть в отчаянии ищет могучую силу костей, чтобы обрести форму и опору.<br/><br/>Могущественный враг будет преследовать вас до конца забега.",
		es = "Persigue <shakeletters>incansablemente</shakeletters> en una búsqueda desesperada de robustos huesos que puedan darle forma y fuerza.<br/><br/>Un poderoso enemigo te sigue durante el resto de la partida.",
		fr = "Elle suit <shakeletters>sans répit</shakeletters>, cette chair molle cherchant désespérément des os puissants auxquels s’accrocher afin d’obtenir forme et robustesse.<br/><br/>Un puissant ennemi vous poursuivra pour le restant de la partie.",
		ja = "ソレは<shakeletters>執拗</shakeletters>に追ってくる…… 垂れ下がった肉が、 形と丈夫さを求め、 骨の力にすがろうとするだろう。 <br/><br/>強力な敵が残りのランの間、 付いてくる。 ",
		ko = "<shakeletters>끈질기게</shakeletters> 쫓아옵니다; 축 늘어진 살덩이는 자신에게 형태와 골격을 줄 수 있는 강력한 뼈를 절실히 원하기 때문입니다.<br/><br/>강력한 적이 남은 플레이 동안 계속 쫓아오게 됩니다.",
		pl = "<shakeletters>Nieustannie</shakeletters> podąża za potencjalną ofiarą - to nędzne ciało, które rozpaczliwie pożąda potęgi kości, by móc nadać sobie kształt i mieć się o co oprzeć.<br/><br/>Potężny wróg będzie podążał za tobą przez resztę rozgrywki.",
		ptBR = "Seguirá <shakeletters>de forma implacável</shakeletters>; a carne flácida procurará desesperadamente pela força poderosa do osso para fornecer forma e robustez para se apoiar.<br/><br/>Um inimigo poderoso o perseguirá pelo resto da partida.",
		zhCN = "<shakeletters>无休无止</shakeletters>， 如影随形。 松垮下垂的肉块， 歇斯底里地寻找着可供依附的坚实骨骼。 <br/><br/>在本局接下来的时间中， 一名强大的敌人将全程追在你身后。 "
	},
	challenge_title_cease = {
		de = "Haltet ein!",
		en = "Стой!",
		es = "¡Basta!",
		fr = "Cessez !",
		ja = "止まれ！ ",
		ko = "정지!",
		pl = "Stać!",
		ptBR = "Pare!",
		zhCN = "止步！ "
	},
	challenge_description_cease = {
		de = "Die Hand wirkt <shakeletters>beklemmend</shakeletters>. Sie gebietet, anzuhalten und die dargebotene Gabe zurückzuweisen. Weiter vorzurücken wäre ein ehrfurchtsloser Akt der Anmaßung.<br/><br/>Wenn du annimmst, benötigen Einheiten 90 Sekunden lang <color=bad_red>3 Sekunden länger zur Wiedererweckung</color>.",
		en = "Эта рука <shakeletters>давит</shakeletters> на вас. Она велит остановиться и отвергнуть предложенный дар. Продолжать путь дальше было бы дерзким святотатством.<br/><br/>Если вы примете дар, бойцы будут <color=bad_red>возрождаться на 3 секунды дольше</color> в течение 90 секунд.",
		es = "La mano <shakeletters>oprime</shakeletters>. Te indica que te detengas y rechaza la ofrenda. Continuar adelante sería un acto de irreverencia y transgresión.<br/><br/>Si aceptas, las unidades tardarán <color=bad_red>3 segundos más en reaparecer</color> durante 90 segundos.",
		fr = "La main est <shakeletters>oppressante</shakeletters>. Elle vous invite à vous arrêter et à refuser le présent offert. Aller plus loin serait un acte d’irrévérence et de transgression.<br/><br/>Si vous acceptez, les unités mettront <color=bad_red>3 secondes de plus à réapparaître</color> pendant 90 secondes.",
		ja = "<shakeletters>圧迫感</shakeletters>を放つ手が、 立ち止まり、 差し出された贈り物を拒めと合図している。 これ以上進むことは、 不敬なる行いだ。 <br/><br/>承認すれば、 90秒間ユニットの<color=bad_red>リスポーンが3秒遅くなる</color>。 ",
		ko = "그 손은 <shakeletters>강압적</shakeletters>입니다. 플레이어에게 멈추라고 손짓하며, 제안한 선물도 거절합니다. 더 앞으로 나아가는 것은 불경한 행위가 될 것입니다.<br/><br/>만약 받아들인다면,90초동안 <color=bad_red>유닛들의 부활 속도가 3초 증가합니다</color>.",
		pl = "Dłoń jest <shakeletters>przytłaczająca</shakeletters>. Nakazuje, byś się zatrzymał i odrzucił oferowany dar. Pójście dalej byłoby aktem zuchwałej transgresji.<br/><br/>Jeśli jej posłuchasz, przez 90 sekund jednostki będą odradzać się o <color=bad_red>3 sekundy dłużej</color>.",
		ptBR = "A mão é <shakeletters>opressiva</shakeletters>. Ela acena para que você pare e recuse a oferenda. Prosseguir seria considerado um ato de transgressão irreverente.<br/><br/>Se você aceitar, as unidades levarão <color=bad_red>3 segundos a mais para renascerem</color> durante 90 segundos.",
		zhCN = "这只手<shakeletters>压迫感十足</shakeletters>。 它要求你拒绝馈赠， 在此止步。 若继续前行， 便会被视作对它领地的亵渎。 <br/><br/>如果你接受这份馈赠， 在接下来的90秒内， 单位<color=bad_red>复活时间延长3秒</color>。 "
	},
	challenge_description_cave = {
		de = "Eine Gelegenheit, vom Pfad abzuweichen. Es locken sowohl Gefahr als auch das Versprechen eines Schatzes. Ist es das Risiko wert?<br/><br/>Es gibt kein Zurück.",
		en = "Возможность свернуть с пути. Вы чувствуете и опасность, и обещание сокровищ. Рискнете?<br/><br/>Обратного пути не будет.",
		es = "Una oportunidad para alejarte del camino. Percibes peligro, pero también un posible tesoro. ¿Quieres correr el riesgo?<br/><br/>No puedes dar marcha atrás.",
		fr = "Une occasion de sortir des sentiers battus. Vous sentez à la fois le danger et la promesse d’un trésor... Prenez-vous le risque ?<br/><br/>Pas de retour en arrière possible !",
		ja = "道から逸れる機会だ。 危険の匂いとお宝の匂いが同時にする。 危険を冒してみようか？ <br/><br/>後戻りはできない。 ",
		ko = "길을 벗어날 기회입니다. 위험함과 동시에 보물의 기운이 느껴집니다. 위험을 감수하겠습니까?<br/><br/>되돌아갈 수 없습니다.",
		pl = "Szansa, by zboczyć z utartej ścieżki. Wiąże się z niebezpieczeństwem, ale i możliwością zdobycia skarbu. Zaryzykujesz?<br/><br/>Nie będzie odwrotu.",
		ptBR = "Uma oportunidade de desviar-se do caminho. Tanto o perigo quanto a promessa pelo tesouro são sentidos por você. Você aceitará o risco?<br/><br/>Não é possível se arrepender.",
		zhCN = "这是一次偏离正轨的机会。 你嗅到危险与宝藏的气息。 要放手一搏吗？ <br/><br/>一旦做出选择， 就没有回头路了。 "
	},
	challenge_reward_legendary_item = {
		de = "Ein <color=tier3>Legendärer</color> Gegenstand",
		en = "Один <color=tier3>легендарный</color> предмет",
		es = "Un objeto <color=tier3>legendario</color>.",
		fr = "Un artefact <color=tier3>Légendaire</color>",
		ja = "<color=tier3>レジェンダリー</color>アイテムを1つ獲得する。 ",
		ko = "<color=tier3>전설</color> 아이템 1개",
		pl = "Jeden <color=tier3>legendarny</color> przedmiot",
		ptBR = "Um item <color=tier3>Lendário</color>",
		zhCN = "1个<color=tier3>传奇</color>物品"
	},
	challenge_reward_free_units = {
		de = "Rekrutiere 3 Einheiten <color=highlight>gratis</color>",
		en = "Нанять 3 бойцов <color=highlight>бесплатно</color>",
		es = "Recluta 3 unidades <color=highlight>gratis</color>.",
		fr = "Recrutez 3 unités <color=highlight>gratuitement</color>",
		ja = "3体のユニットを<color=highlight>無料で</color>雇用する。 ",
		ko = "3개 유닛을 <color=highlight>무료</color>로 고용합니다.",
		pl = "Zrekrutuj 3 jednostki <color=highlight>za darmo</color>",
		ptBR = "Recrute 3 unidades <color=highlight>de graça</color>",
		zhCN = "<color=highlight>免费</color>招募3个单位"
	},
	challenge_reward_currency = {
		de = "Erhalte 50 % deiner aktuellen Korpuskel <img=HUD:xp_icon,icon_size/> und Dukaten <img=HUD:money_icon,icon_size/>.",
		en = "Получить 50% от текущего запаса корпускул <img=HUD:xp_icon,icon_size/> и дукатов <img=HUD:money_icon,icon_size/>.",
		es = "Obtienes un 50 % de tu saldo actual de corpúsculos <img=HUD:xp_icon,icon_size/> y de ducados <img=HUD:money_icon,icon_size/>.",
		fr = "Obtenez 50 % de votre solde de corpuscules <img=HUD:xp_icon,icon_size/> et de ducats <img=HUD:money_icon,icon_size/>.",
		ja = "残りの血球<img=HUD:xp_icon,icon_size/>とダカット<img=HUD:money_icon,icon_size/>の50%を獲得する。 ",
		ko = "현재 소지중인 혈괴 <img=HUD:xp_icon,icon_size/>와 두카트 <img=HUD:money_icon,icon_size/> 잔고의 50%를 획득합니다.",
		pl = "Otrzymujesz 50% swojej obecnej liczby kropli krwi <img=HUD:xp_icon,icon_size/> i dukatów <img=HUD:money_icon,icon_size/>.",
		ptBR = "Ganhe 50% do saldo de seu corpúsculo <img=HUD:xp_icon,icon_size/> e ducado <img=HUD:money_icon,icon_size/>.",
		zhCN = "获得已有血细胞<img=HUD:xp_icon,icon_size/>和达卡金币<img=HUD:money_icon,icon_size/>的50%。 "
	},
	challenge_reward_reduce_threat = {
		de = "Reduziere die <color=bad_red><shakeletters>Dungeon-Bedrohung</shakeletters></color> um drei Stufen.",
		en = "Снизить <color=bad_red><shakeletters>угрозу подземелья</shakeletters></color> на три уровня.",
		es = "Se reduce en 3 niveles el nivel de <color=bad_red><shakeletters>amenaza de la mazmorra</shakeletters></color>.",
		fr = "Diminue la <color=bad_red><shakeletters>dangerosité du donjon</shakeletters></color> de trois paliers.",
		ja = "<color=bad_red><shakeletters>ダンジョンの脅威</shakeletters></color>を3段階減らす。 ",
		ko = "<color=bad_red><shakeletters>던전 위험도</shakeletters></color>를 3단계 줄여줍니다.",
		pl = "O trzy stopnie zmniejsza <color=bad_red><shakeletters>poziom zagrożenia</shakeletters></color>.",
		ptBR = "Reduz a <color=bad_red><shakeletters>ameaça da masmorra</shakeletters></color> em três etapas.",
		zhCN = "<color=bad_red><shakeletters>地城威胁值</shakeletters></color>下降3档。 "
	},
	kill_the_elite = {
		de = "Töte den Elite-Gegner, um fortzufahren.",
		en = "Убейте элиту, чтобы пройти дальше.",
		es = "Mata a la unidad de élite para avanzar.",
		fr = "Tuez l’unité d’élite pour progresser.",
		ja = "精鋭を倒して先に進め。 ",
		ko = "엘리트 적을 처치하고 나아가세요.",
		pl = "Zabij elitarnego wroga, aby przejść dalej.",
		ptBR = "Derrote o elite para avançar.",
		zhCN = "击杀精英以继续前进。 "
	},
	portal_has_appeared = {
		de = "Das Portal ist nun erschienen.",
		en = "Портал открылся.",
		es = "Ha aparecido el portal.",
		fr = "Le portail vient d’apparaître.",
		ja = "ポータルが出現した。 ",
		ko = "포털이 나타났습니다.",
		pl = "Pojawił się portal.",
		ptBR = "O portal já apareceu.",
		zhCN = "传送门已出现。 "
	},
	find_correct_doll = {
		de = "Nähere dich der richtigen Puppe. Meide die Betrüger.",
		en = "Подойдите к правильной кукле. Избегайте подделок.",
		es = "Acércate a la muñeca correcta e ignora a las impostoras.",
		fr = "Approchez la bonne poupée en évitant les leurres.",
		ja = "正しい人形に近付け。 偽物は避けろ。 ",
		ko = "올바른 인형에 접근하되, 가짜 인형은 건드리지 마세요.",
		pl = "Podejdź do właściwej lalki. Unikaj pozostałych.",
		ptBR = "Aproxime-se da boneca correta. Evite as impostoras.",
		zhCN = "靠近正确的玩偶。 避开冒牌货。 "
	},
	challenge_reward_potion = {
		de = "Erhalte einen <color=highlight>Trank</color>",
		en = "Получить <color=highlight>зелье</color>",
		es = "Obtienes una <color=highlight>poción</color>.",
		fr = "Vous obtenez une <color=highlight>potion</color>.",
		ja = "<color=highlight>ポーション</color>を1つ獲得する。 ",
		ko = "<color=highlight>포션</color> 획득",
		pl = "Zdobądź <color=highlight>miksturę</color>",
		ptBR = "Ganhe uma <color=highlight>poção</color>.",
		zhCN = "获得一瓶<color=highlight>药水</color>"
	},
	character_select = {
		de = "Charakterauswahl",
		en = "Выбор персонажа",
		es = "Selección de personaje",
		fr = "Sélection de personnage",
		ja = "キャラクター選択",
		ko = "캐릭터 선택",
		pl = "Wybór postaci",
		ptBR = "Seleção de Personagem",
		zhCN = "选择角色"
	},
	character_select_attack = {
		de = "ANGRIFF",
		en = "АТАКА",
		es = "ATAQUE",
		fr = "ATTAQUE",
		ja = "攻撃",
		ko = "공격",
		pl = "ATAK",
		ptBR = "ATAQUE",
		zhCN = "攻击"
	},
	character_select_ability = {
		de = "FÄHIGKEIT",
		en = "УМЕНИЕ",
		es = "HABILIDAD",
		fr = "CAPACITÉ",
		ja = "アビリティ",
		ko = "능력",
		pl = "UMIEJĘTNOŚĆ",
		ptBR = "HABILIDADE",
		zhCN = "能力"
	},
	character_select_completion = {
		de = "Charakter-Fortschritt",
		en = "Прогресс персонажа",
		es = "Finalización de personaje",
		fr = "Progression du personnage",
		ja = "キャラクター達成度",
		ko = "캐릭터 완료",
		pl = "Postępy postaci",
		ptBR = "Conclusão do personagem",
		zhCN = "角色完成度"
	},
	dungeon_xp_title = {
		de = "XP-Belohnung",
		en = "Награда опыта",
		es = "Recompensa de XP",
		fr = "Récompense d’EXP",
		ja = "XP報酬",
		ko = "XP 보상",
		pl = "PD za poziom",
		ptBR = "Recompensa de EXP",
		zhCN = "经验奖励"
	},
	dungeon_description_locked = {
		de = "Dieser Dungeon ist gesperrt.",
		en = "Это подземелье пока запечатано.",
		es = "Esta mazmorra está cerrada.",
		fr = "Ce donjon est verrouillé.",
		ja = "このダンジョンにはまだ入れない。 ",
		ko = "이 던전은 잠겨 있습니다.",
		pl = "Nie możesz wejść do tego lochu.",
		ptBR = "Esta masmorra está bloqueada.",
		zhCN = "该地城尚未解锁。 "
	},
	dungeon_name_dungeon = {
		de = "Katakomben",
		en = "Катакомбы",
		es = "Catacumbas",
		fr = "Catacombes",
		ja = "地下墓地",
		ko = "지하묘지",
		pl = "Katakumby",
		ptBR = "Catacumbas",
		zhCN = "地下墓穴"
	},
	dungeon_description_dungeon = {
		de = "Du bist deinem Grabe entkommen, es ist jetzt an der Zeit, deine Häscher Rache spüren zu lassen.",
		en = "Ты вырвался из собственной гробницы. Настал час обрушить возмездие на тех, кто держал тебя в оковах.",
		es = "Has escapado de tu tumba. Ahora ha llegado el momento de vengarte de tus carceleros.",
		fr = "Vous vous êtes échappé de votre tombe. Il est temps de vous venger de vos geôliers !",
		ja = "自分の墓から脱出した。 \n今こそ、 自由を奪われた復讐を果たす時だ。 ",
		ko = "무덤에서 가까스로 탈출했습니다. 이제 당신을 가둔 자들에게 복수할 시간입니다.",
		pl = "Uciekłeś ze swojego grobu. Nadszedł czas, by zemścić się na tych, którzy cię uwięzili.",
		ptBR = "Você escapou de sua tumba. Agora é hora de se vingar dos seus carcereiros.",
		zhCN = "你成功逃出了自己的坟墓。 现在， 是时候向囚禁你的人复仇了。 "
	},
	dungeon_name_sewer = {
		de = "Kanalisation",
		en = "Канализация",
		es = "Alcantarillas",
		fr = "Égouts",
		ja = "下水道",
		ko = "하수도",
		pl = "Ścieki",
		ptBR = "Esgotos",
		zhCN = "下水道"
	},
	dungeon_description_sewer = {
		de = "Ein verwesendes Labyrinth voller verrottender Kreaturen. Es ist mit einer Horde aus schwachen Gegnern zu rechnen.",
		en = "Смердящий лабиринт, кишащий гниющими тварями. Жди орды слабых, но многочисленных врагов.",
		es = "Un laberinto putrefacto lleno de hordas de criaturas putrefactas. Encontrarás un buen puñado de enemigos débiles.",
		fr = "Un labyrinthe putride peuplé de hordes de créatures en décomposition. Attendez-vous à affronter une multitude d’ennemis faibles.",
		ja = "腐りかけの生き物がひしめく、 悪臭漂う迷宮。 \n数多の弱い敵が待ち受けている。 ",
		ko = "썩어가는 괴물들로 가득 찬 악취 나는 미로입니다. 약한 적들이 무리를 지어 나타납니다.",
		pl = "Gnijący labirynt wypełniony hordami rozkładających się istot. Spodziewaj się dużej liczby słabych wrogów.",
		ptBR = "Um labirinto pútrido repleto de hordas de criaturas em decomposição. Espere encontrar muitos inimigos fracos.",
		zhCN = "弥漫着恶臭味的迷宫， 挤满了发腐溃烂的生物。 这里的敌人不堪一击， 但数量十分可观。 "
	},
	dungeon_name_cemetery = {
		de = "Friedhof",
		en = "Кладбище",
		es = "Cementerio",
		fr = "Cimetière",
		ja = "墓地",
		ko = "묘지",
		pl = "Cmentarz",
		ptBR = "Cemitério",
		zhCN = "墓地"
	},
	dungeon_description_cemetery = {
		de = "Zurück an dem Ort, an dem du begraben wurdest. Zahlreiche kaum fassbare untote Geister mit extrem hoher Ausweichrate erwarten dich.",
		en = "Возвращение туда, где тебя предали земле. Здесь бродят бесчисленные мертвенные духи, почти лишенные плоти и неуловимые для удара.",
		es = "El lugar donde te enterraron. Encontrarás montones de espíritus de no muertos con esquivas increíblemente altas.",
		fr = "De retour là où vous avez été enterré ! Des dizaines d’esprits morts-vivants à peine corporels, présentant des valeurs d’esquive extrêmement élevées.",
		ja = "前に埋められていた場所。 \nかろうじて実体を持っている不死の霊が多く、 \nそのような敵は回避率が非常に高い。 ",
		ko = "그동안 묻혀 있던 곳으로 다시 돌아왔습니다. 형체가 희미한, 높은 회피력을 지닌 수많은 언데드의 영혼들이 무리 지어 다니고 있습니다.",
		pl = "Powróciłeś tam, gdzie cię pochowano. Roi się tu od nieumarłych dusz, bardzo wprawnych w wykonywaniu uników.",
		ptBR = "De volta ao lugar onde você foi enterrado. Dezenas de espíritos dos mortos-vivos quase que incorpóreos com valores de esquiva extremamente altos.",
		zhCN = "你曾经的葬身之所。 此地徘徊着大量没有实体的幽魂， 闪避值极高。 "
	},
	dungeon_name_arena = {
		de = "Arena",
		en = "Арена",
		es = "Arena",
		fr = "Arène",
		ja = "闘技場",
		ko = "투기장",
		pl = "Arena",
		ptBR = "Arena",
		zhCN = "竞技场"
	},
	dungeon_description_arena = {
		de = "In ein ewiges Schlachtfeld gesperrt, kämpfst du zur perversen Unterhaltung unsichtbarer Zuschauender. Dich erwartet ein Ansturm schwer gepanzerter Gegner.",
		en = "На этом вечном поле брани ты сражаешься на потеху незримым зрителям. Впереди - натиск тяжело бронированных врагов.",
		es = "Te atrapa un campo de batalla eterno; luchas para divertir a unos espectadores invisibles y retorcidos. Te enfrentarás al embate de enemigos con mucha armadura.",
		fr = "Prisonnier d’un champ de bataille éternel, vous combattez pour le divertissement pervers de spectateurs invisibles. Vous affronterez une horde d’ennemis lourdement blindés.",
		ja = "姿の見えない観客を喜ばせるために、 \n永遠に戦いを強要される場所。 \n重武装の敵の猛攻にさらされるだろう。 ",
		ko = "영겁의 전장에 갇힌 채, 보이지 않는 관객들의 뒤틀린 즐거움을 위해 싸우고 있습니다. 당신은 중무장한 적들의 공격에 직면하게 됩니다.",
		pl = "Uwięziony na wiecznym polu bitwy, walczysz ku uciesze niewidocznej gawiedzi. Zmierzysz się z falami mocno opancerzonych wrogów.",
		ptBR = "Trancafiado em um campo de batalhas eterno, lutando para o divertimento perverso dos espectadores invisíveis. Você enfrentará uma investida de inimigos muito blindados.",
		zhCN = "禁锢于永恒的战场上， 为取悦无形的观众而战。 你将面对一波又一波全副武装的重甲敌人。 "
	},
	dungeon_name_cathedral_of_flesh = {
		de = "Kathedrale des Fleisches",
		en = "Собор Плоти",
		es = "Catedral de Carne",
		fr = "Cathédrale de Chair",
		ja = "肉の大聖堂",
		ko = "육신의 성당",
		pl = "Katedra Ciała",
		ptBR = "Catedral de Carne",
		zhCN = "血肉大教堂"
	},
	dungeon_description_cathedral_of_flesh = {
		de = "Die letzte Machtprobe. Deine Kraft wird gemessen.",
		en = "Последнее противостояние. Здесь испытают предел твоей силы.",
		es = "El desenlace final donde se te pondrá a prueba.",
		fr = "L’affrontement final. Vos capacités seront mises à rude épreuve.",
		ja = "最終決戦だ。 \n力が試されるだろう。 ",
		ko = "마지막 결전입니다. 심판을 받게 될 것입니다.",
		pl = "Ostateczne starcie. Czeka cię moment próby.",
		ptBR = "O confronto final. Você será testado.",
		zhCN = "最终决战的时刻来了。 你将接受考验。 "
	},
	cathedral_of_flesh_hands = {
		de = "Obacht! Hände fallen herab!",
		en = "Берегись рук, падающих с небес!",
		es = "¡Ten cuidado con las manos que caen de las alturas!",
		fr = "Attention aux mains qui tombent du ciel !",
		ja = "上から降ってくる手に気を付けろ！ ",
		ko = "하늘에서 떨어지는 손들에 주의하세요!",
		pl = "Uwaga na ręce atakujące z góry!",
		ptBR = "Cuidado com as mãos caindo de cima!",
		zhCN = "小心从天而降的手！ "
	},
	challenge_name_arena = {
		de = "Bereite dich auf den Kampf vor!",
		en = "Готовьтесь к бою!",
		es = "¡Prepárate para la batalla!",
		fr = "Préparez-vous au combat !",
		ja = "戦闘準備！ ",
		ko = "전투에 대비하세요!",
		pl = "Przygotuj się do bitwy!",
		ptBR = "Prepare-se para a Batalha!",
		zhCN = "准备战斗！ "
	},
	challenge_description_arena = {
		de = "Werde stärker. Folge dem Ruf, wenn du bereit bist, dich den <color=bad_red><shakeletters>Champions</shakeletters></color> der Arena zu stellen.\n\nSchreine werden nach dem Kampf erneuert.",
		en = "Копите силы. Примите этот вызов, когда будете готовы встретиться с <color=bad_red><shakeletters>чемпионами</shakeletters></color> Арены.\n\nПосле окончания боя святилища обновятся.",
		es = "Reúne fuerzas y acepta la llamada cuando sientas que puedes enfrentarte a los <color=bad_red><shakeletters>campeones</shakeletters></color> de la arena.\n\nSe restaurarán los santuarios cuando termine el combate.",
		fr = "Rassemblez vos forces. Répondez à cet appel lorsque vous serez prêt à affronter les <color=bad_red><shakeletters>Champions</shakeletters></color> de l’Arène.\n\nLes sanctuaires seront réinitialisés à la fin du combat.",
		ja = "力を蓄えろ。 闘技場の<color=bad_red><shakeletters>覇者</shakeletters></color>に挑む準備ができたら、 この呼びかけを受け入れよ。 \n\n戦闘後、 祠は更新される。 ",
		ko = "힘을 모으세요. 투기장의 <color=bad_red><shakeletters>챔피언들</shakeletters></color>과 맞설 준비가 되거든 부름에 응답하세요.\n\n전투가 끝나면 상자의 내용물이 전부 변경됩니다.",
		pl = "Zbierz siły. Przyjmij to wezwanie, gdy będziesz gotów stawić czoła <color=bad_red><shakeletters>czempionom</shakeletters></color> areny.\n\nPo zakończeniu walki kapliczki zostaną odnowione.",
		ptBR = "Reúna forças. Aceite este chamado quando estiver pronto para enfrentar os <color=bad_red><shakeletters>Campeões</shakeletters></color> da Arena.\n\nOs santuários serão renovados após o fim do combate.",
		zhCN = "养精蓄锐， 等到你有能力直面竞技场的<color=bad_red><shakeletters>斗士</shakeletters></color> 时， 再接受这场战斗吧。 \n\n战斗结束后， 神龛将会刷新。 "
	},
	arena_defeat_champions = {
		de = "Besiege alle Champions.",
		en = "Победите всех Чемпионов.",
		es = "Derrota a todos los campeones.",
		fr = "Venez à bout de tous les Champions.",
		ja = "覇者を全員倒せ。 ",
		ko = "모든 챔피언들을 물리치세요.",
		pl = "Pokonaj wszystkich czempionów.",
		ptBR = "Derrote todos os Campeões.",
		zhCN = "击败所有斗士。 "
	},
	endless_portal_title = {
		de = "Ätherische Wegkreuzung",
		en = "Эфирный перекресток",
		es = "Encrucijada etérea",
		fr = "Carrefour de l’Éther",
		ja = "霊界の分岐路",
		ko = "천상의 교차로",
		pl = "Eteryczne rozdroża",
		ptBR = "Encruzilhada Etérea",
		zhCN = "虚无十字路口"
	},
	endless_portal_description = {
		de = "Du erreichst eine Gabelung des dimensionalen Weges. Setzt du deine Endlosschleife fort, oder beendest du deine Reise?",
		en = "На пути меж измерений открывается развилка. Продолжишь вечный круг или положишь конец своему странствию?",
		es = "Te aproximas a un cruce en el camino dimensional. ¿Quieres continuar en infinito o prefieres finalizar tu viaje?",
		fr = "Vous arrivez à une bifurcation sur la route dimensionnelle. Poursuivez-vous votre boucle sans fin, ou mettez-vous fin à votre périple ?",
		ja = "次元の道の分岐点に辿り着いた。 終わりなき戦いを続けるか？ それとも旅を終えるか？ ",
		ko = "차원의 길에서 갈림길을 마주했습니다. 끝없는 고리를 계속하시겠습니까, 아니면 여기서 여정을 마치시겠습니까?",
		pl = "Docierasz do rozwidlenia na drodze wymiarów. Czy będziesz dalej krążył w nieskończoność w pętli, czy zakończysz podróż?",
		ptBR = "Você chega a uma bifurcação na estrada dimensional. Você irá continuar com o seu ciclo infindável ou encerrará a sua jornada?",
		zhCN = "你到了次元之路的分叉口。 你选择继续无尽循环， 还是结束这场旅程？ "
	},
	endless_portal_continue = {
		de = "Schleife fortsetzen",
		en = "Продолжить цикл",
		es = "Continuar en infinito",
		fr = "Continuer la boucle",
		ja = "戦いを続ける",
		ko = "계속 반복한다",
		pl = "Kontynuuj w pętli",
		ptBR = "Continuar o ciclo",
		zhCN = "继续循环"
	},
	endless_portal_end = {
		de = "Dem Ende entgegentreten",
		en = "Шагнуть к финалу",
		es = "Ir hasta el fin",
		fr = "Droit vers la fin",
		ja = "旅を終える",
		ko = "끝을 향해 나아간다",
		pl = "Kieruj się ku końcowi",
		ptBR = "Prosseguir para o final",
		zhCN = "奔向终点"
	},
	dungeon_name_cave_dungeon = {
		de = "Verderbte Behausung",
		en = "Оскверненное жилище",
		es = "Morada corrupta",
		fr = "Demeure corrompue",
		ja = "腐敗した住処",
		ko = "타락한 거처",
		pl = "Spaczone siedlisko",
		ptBR = "Residência Corrompida",
		zhCN = "堕落居所"
	},
	dungeon_name_cave_forgotten_tomb = {
		de = "Vergessene Grabstätte",
		en = "Забытая усыпальница",
		es = "Tumba olvidada",
		fr = "Mausolée oublié",
		ja = "忘れられた墓",
		ko = "잊혀진 무덤",
		pl = "Zapomniany grobowiec",
		ptBR = "Tumba Esquecida",
		zhCN = "被遗忘的墓穴"
	},
	dungeon_name_cave_torture_chamber = {
		de = "Folterkammer",
		en = "Пыточная",
		es = "Cámara de tortura",
		fr = "Chambre de torture",
		ja = "拷問部屋",
		ko = "고문실",
		pl = "Sala tortur",
		ptBR = "Câmara de Tortura",
		zhCN = "拷问室"
	},
	dungeon_name_cave_drain_pipe = {
		de = "Übles Abflussrohr",
		en = "Скверный водосток",
		es = "Cañería vil",
		fr = "Conduit immonde",
		ja = "汚れた排水管",
		ko = "불쾌한 하수관",
		pl = "Plugawy rurociąg",
		ptBR = "Canal Pútrido",
		zhCN = "污秽的排水管"
	},
	dungeon_name_cave_sewer_water = {
		de = "Überflutetes Aquädukt",
		en = "Затопленный акведук",
		es = "Acueducto inundado",
		fr = "Aqueduc inondé",
		ja = "浸水した水道橋",
		ko = "침수된 수로",
		pl = "Zalany akwedukt",
		ptBR = "Aqueduto Inundado",
		zhCN = "水淹的水道桥"
	},
	dungeon_name_cave_sewer_pipes = {
		de = "Verrostetes Rohrwerk",
		en = "Ржавые трубы",
		es = "Tuberías oxidadas",
		fr = "Canalisations rouillées",
		ja = "錆びた配管",
		ko = "녹슨 배관시설",
		pl = "Zardzewiałe rury",
		ptBR = "Encana­mento Enferrujado",
		zhCN = "生锈的管道工程"
	},
	dungeon_name_cave_arena = {
		de = "Amphitheater der Verdammten",
		en = "Амфитеатр Проклятых",
		es = "Anfiteatro de los malditos",
		fr = "Amphithéâtre des Damnés",
		ja = "呪われた円形劇場",
		ko = "저주받은 자들의 원형 경기장",
		pl = "Amfiteatr Potępionych",
		ptBR = "Anfiteatro dos Condenados",
		zhCN = "受诅的露天剧场"
	},
	dungeon_name_cave_spiders_lair = {
		de = "Spinnenhöhle",
		en = "Логово Паука",
		es = "Guarida de la araña",
		fr = "Antre de l’araignée",
		ja = "蜘蛛の巣窟",
		ko = "거미 둥지",
		pl = "Leże pająka",
		ptBR = "Covil da Aranha",
		zhCN = "蜘蛛巢穴"
	},
	dungeon_name_cave_goat_cult = {
		de = "Kult der Geschundenen Ziege",
		en = "Культ Освежеванной Козы",
		es = "Secta de la cabra desollada",
		fr = "Culte de la Chèvre écorchée",
		ja = "皮を剥がれた山羊の教団",
		ko = "박피 염소 교단",
		pl = "Wyznawcy Oskórowanej Kozy",
		ptBR = "Culto da Cabra Esfolada",
		zhCN = "剥皮山羊异教团"
	},
	dungeon_name_cave_cemetery = {
		de = "Begräbnisstätte",
		en = "Погост",
		es = "Camposanto",
		fr = "Dernières demeures",
		ja = "埋葬地",
		ko = "묘지",
		pl = "Miejsce pochówku",
		ptBR = "Terras de Sepultamento",
		zhCN = "埋骨地"
	},
	dungeon_name_cave_cemetery_creepy_forest = {
		de = "Verfluchter Hain",
		en = "Проклятая чаща",
		es = "Bosque maldito",
		fr = "Bois Hantés",
		ja = "呪われた森",
		ko = "귀신들린 숲",
		pl = "Nawiedzony las",
		ptBR = "Bosques Assombrados",
		zhCN = "诅咒林地"
	},
	dungeon_name_cave_cemetery_charred_forest = {
		de = "Verkohltes Wald",
		en = "Обугленный лес",
		es = "Bosque calcinado",
		fr = "Forêt Calcinée",
		ja = "焼き焦げた森",
		ko = "불타버린 숲",
		pl = "Spopielony las",
		ptBR = "Floresta Carbonizada",
		zhCN = "烧焦森林"
	},
	dungeon_name_cave_treasure_vault = {
		de = "Schatzkammer",
		en = "Сокровищница",
		es = "Cámara del tesoro",
		fr = "Chambre au trésor",
		ja = "宝物庫",
		ko = "보물 창고",
		pl = "Skarbiec",
		ptBR = "Câmara do Tesouro",
		zhCN = "宝库"
	},
	difficulty_heading = {
		de = "Schwierigkeitsgrad",
		en = "Сложность",
		es = "Dificultad",
		fr = "Difficulté",
		ja = "難易度",
		ko = "난이도",
		pl = "Poziom trudności",
		ptBR = "Dificuldade",
		zhCN = "难度选择"
	},
	difficulty_no_special_effects = {
		de = "Keine Spezialeffekte.",
		en = "Без особых эффектов.",
		es = "Sin efectos especiales.",
		fr = "Aucun effet spécial.",
		ja = "特殊効果がない。 ",
		ko = "특수 효과 없음.",
		pl = "Brak specjalnych efektów.",
		ptBR = "Sem efeitos especiais.",
		zhCN = "无特殊效果。 "
	},
	difficulty_xp_multiplier = {
		de = "XP-Multiplikator: <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		en = "Множитель XP: <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		es = "Multiplicador de XP: <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		fr = "Multiplicateur d’EXP : <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		ja = "XP倍率： <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		ko = "XP 배율: <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		pl = "Mnożnik XP: <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		ptBR = "Multiplicador de EXP.: <waveletters><color=good_green>xmultiplier_amount</color></waveletters>",
		zhCN = "经验加成： <waveletters><color=good_green>xmultiplier_amount</color></waveletters>"
	},
	difficulty_curses = {
		de = "Es müssen <color=bad_red>replace_num</color> Flüche ausgewählt werden.",
		en = "Вам нужно будет выбрать <color=bad_red>replace_num</color> проклятий.",
		es = "Tendrás que seleccionar <color=bad_red>replace_num</color> maldiciones.",
		fr = "Vous devrez sélectionner <color=bad_red>replace_num</color> Malédictions.",
		ja = "呪いを<color=bad_red>replace_num</color>個選択しなければならない。 ",
		ko = "<color=bad_red>replace_num</color>개의 저주를 선택해야 합니다",
		pl = "Konieczne będzie wybranie <color=bad_red>replace_num</color> klątw.",
		ptBR = "Você precisará selecionar <color=bad_red>replace_num</color> Maldição(ões).",
		zhCN = "你需要选择<color=bad_red>replace_num</color>个诅咒。 "
	},
	difficulty_endless = {
		de = "<color=highlight><waveletters>Endlosmodus!</waveletters></color>",
		en = "<color=highlight><waveletters>Бесконечный режим!</waveletters></color>",
		es = "<color=highlight><waveletters>¡Modo infinito!</waveletters></color>",
		fr = "<color=highlight><waveletters>Mode Infini !</waveletters></color>",
		ja = "<color=highlight><waveletters>エンドレスモード！ </waveletters></color>",
		ko = "<color=highlight><waveletters>무한 모드!</waveletters></color>",
		pl = "<color=highlight><waveletters>Tryb bez końca!</waveletters></color>",
		ptBR = "<color=highlight><waveletters>Modo infinito!</waveletters></color>",
		zhCN = "<color=highlight><waveletters>无尽模式！ </waveletters></color>"
	},
	difficulty_endless2 = {
		de = "Fleisch ist unendlich. Dein Rechner nicht.",
		en = "Плоть бесконечна. Ваш процессор нет.",
		es = "La carne es infinita, pero tu CPU no...",
		fr = "La chair est infinie. Mais votre processeur ne l’est pas, lui.",
		ja = "CPUに限界はあっても、 肉は無限。 ",
		ko = "육신은 일시적이지만. CPU는 그렇지 않습니다.",
		pl = "Ciało nie zna granic. Ale twój procesor tak.",
		ptBR = "A carne é infinita. Mas a sua CPU, não.",
		zhCN = "你的CPU终有极限， 但血肉无穷无尽。 "
	},
	difficulty_enemies_surprised = {
		de = "Du hast deine Gegner <color=good_green><waveletters>überrascht</waveletters></color>!",
		en = "Вы застали врагов <color=good_green><waveletters>врасплох</waveletters></color>!",
		es = "¡Has pillado a los enemigos por <color=good_green><waveletters>sorpresa</waveletters></color>!",
		fr = "Vous avez pris vos ennemis par <color=good_green><waveletters>surprise</waveletters></color> !",
		ja = "敵を<color=good_green><waveletters>不意打ち</waveletters></color>にした！ ",
		ko = "적들에게 <color=good_green><waveletters>기습</waveletters></color> 공격을 받았습니다!!",
		pl = "Wziąłeś wrogów <color=good_green><waveletters>z zaskoczenia</waveletters></color>!",
		ptBR = "Você pegou os inimigos de <color=good_green><waveletters>surpresa</waveletters></color>!",
		zhCN = "你打了敌人一个<color=good_green><waveletters>措手不及</waveletters></color>！ "
	},
	difficulty_enemies_tougher = {
		de = "Gegner sind <color=bad_red>stärker</color>.",
		en = "Враги стали <color=bad_red>крепче</color>.",
		es = "Los enemigos son <color=bad_red>más fuertes</color>.",
		fr = "Les ennemis sont <color=bad_red>plus coriaces</color>.",
		ja = "敵が<color=bad_red>丈夫</color>になる。 ",
		ko = "적들이 <color=bad_red>더 강해졌습니다</color>.",
		pl = "Wrogowie są <color=bad_red>twardsi</color>.",
		ptBR = "Os inimigos serão <color=bad_red>mais resistentes</color>.",
		zhCN = "敌人变得更<color=bad_red>强大</color>了。 "
	},
	difficulty_enemies_vicious = {
		de = "Gegner sind <color=bad_red>bösartig</color>.",
		en = "Враги стали <color=bad_red>свирепее</color>.",
		es = "Los enemigos son <color=bad_red>agresivos</color>.",
		fr = "Les ennemis sont plus <color=bad_red>dangereux</color>.",
		ja = "敵が<color=bad_red>凶暴</color>になる。 ",
		ko = "적들이 <color=bad_red>흉포해졌습니다</color>.",
		pl = "Wrogowie są <color=bad_red>bezwzględni</color>.",
		ptBR = "Os inimigos serão <color=bad_red>perversos</color>.",
		zhCN = "敌人变得更<color=bad_red>凶狠</color>了。 "
	},
	difficulty_enemies_ruthless = {
		de = "Gegner sind <color=bad_red>unbarmherzig</color>.",
		en = "Враги стали <color=bad_red>безжалостнее</color>.",
		es = "Los enemigos son <color=bad_red>implacables</color>.",
		fr = "Les ennemis sont <color=bad_red>impitoyables</color>.",
		ja = "敵が<color=bad_red>無慈悲</color>になる。 ",
		ko = "적들은 <color=bad_red>무자비합니다</color>.",
		pl = "Wrogowie są <color=bad_red>bezwzględni</color>.",
		ptBR = "Os inimigos serão <color=bad_red>impiedosos</color>.",
		zhCN = "敌人变得更<color=bad_red>残暴</color>了。 "
	},
	difficulty_poison_flower = {
		de = "Im Dungeon erscheinen <color=#364236>Giftige Blumen</color>, die <color=bad_red>toxisches Gas</color> versprühen.",
		en = "В подземелье появляются <color=#949568>ядовитые цветы</color>, выпускающие <color=bad_red>токсичный газ</color>.",
		es = "En la mazmorra aparecen <color=#949568>flores de veneno</color> que lanzan <color=bad_red>gases tóxicos</color>.",
		fr = "Des <color=#364236>fleurs toxiques</color> apparaissent dans le donjon, projetant un <color=bad_red>gaz toxique</color>.",
		ja = "ダンジョンに<color=#949568>毒の花</color>が出現し、 <color=bad_red>毒ガス</color>を噴き出す。 ",
		ko = "<color=#949568>독성 꽃</color>이 던전에 나타나 <color=bad_red>맹독 가스</color>를 분사합니다.",
		pl = "W lochach pojawiają się <color=#364236>trujące kwiaty</color>, które emitują <color=bad_red>zabójczy gaz</color>.",
		ptBR = "<color=#364236>Flores Venenosas</color> aparecerão na masmorra, liberando o <color=bad_red>gás tóxico</color>.",
		zhCN = "地城中会出现<color=#364236>毒花</color>， 四处喷出<color=bad_red>毒雾</color>。 "
	},
	difficulty_cemetery_bell = {
		de = "Es erscheint eine <color=highlight>Friedhofsglocke</color>. Bis sie geläutet wird, klammern sich Geister an die Seelen deiner Truppen und die <color=bad_red>Wiedererweckungszeiten verlängern sich um 2 Sekunden</color>.",
		en = "Появляется <color=highlight>кладбищенский колокол</color>. Пока в него не ударят, духи цепляются за души ваших бойцов, и <color=bad_red>время возрождения увеличивается на 2 секунды</color>.",
		es = "Aparece la <color=highlight>campana de un ataúd</color>. Hasta que no se haga sonar, los espíritus continuarán aferrándose a las almas de tus tropas y <color=bad_red>los tiempos de reaparición serán 2 segundos más lentos</color>.",
		fr = "Une <color=highlight>cloche du cimetière</color> apparaît. Tant qu’elle n’a pas été sonnée, des esprits s’agrippent aux âmes de vos troupes et <color=bad_red>les temps de réapparition sont augmentés de 2 secondes</color>.",
		ja = "<color=highlight>墓地の鐘</color>が現れる。 鳴らされるまで霊が部隊に取り憑き、 <color=bad_red>リスポーン時間が2秒長くなる</color>。 ",
		ko = "<color=highlight>묘지의 종</color> 이 나타납니다. 종이 울릴 때까지, 정령이 플레이어의 분대원들의 영혼에 빙의되며 <color=bad_red>부활 시간이 2초 증가합니다</color>.",
		pl = "Pojawia się <color=highlight>dzwon cmentarny</color>. Dopóki nie zadzwoni, duchy kurczowo trzymają się dusz twoich oddziałów, przez co <color=bad_red>czas odrodzenia jest o 2 sekundy dłuższy</color>.",
		ptBR = "Um <color=highlight>sino do cemitério</color> aparece. Até que ele seja tocado, os espíritos se agarram às almas de suas tropas e <color=bad_red>os tempos de renascimento ficam 2 segundos mais longos</color>.",
		zhCN = "出现了一口<color=highlight>墓园之钟</color>。 在这口钟敲响前， 幽魂将会死死纠缠你麾下士兵的灵魂， <color=bad_red>复活时间延长2秒</color>。 "
	},
	difficulty_performance = {
		de = "Gegner erhalten pro Kill 3 Stapel <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/>. Bei 20 Stapeln lösen sie ein <color=highlight>Crescendo</color> aus, bei dem Noten entfesselt werden, die herumspringen und deinen Einheiten Schaden zufügen.",
		en = "За каждое убийство враги получают 3 <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/>. На 20 уровнях они вызывают <color=highlight>Crescendo</color>, выпуская музыкальные ноты, которые отскакивают вокруг и наносят урон вашему отряду.",
		es = "Los enemigos obtienen 3 de <color=TROUPE1>rendimiento</color> <img=stack_icons:performance,icon_size/> por asesinato. Con 20 acumulaciones, activan un <color=highlight>crescendo</color> que lanza notas musicales que rebotan e infligen daño a tu pelotón.",
		fr = "Les ennemis obtiennent 3 cumuls de <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/> par élimination. À 20 cumuls, ils déclenchent un <color=highlight>Crescendo</color> : l’ennemi libère des notes de musique qui rebondissent et infligent des dégâts aux ennemis à proximité.",
		ja = "敵がキルごとに<color=TROUPE1>演奏</color> <img=stack_icons:performance,icon_size/>を3スタック獲得する。 20スタックで<color=highlight>クレッシェンド</color>が発動。 敵が音符を放ち、 跳ね回りながら部隊にダメージを与える。 ",
		ko = "적들은 상대를 처치할 때마다 <color=TROUPE1>퍼포먼스</color> <img=stack_icons:performance,icon_size/>를 3스택 획득합니다. 스택이 20개가 쌓이면, <color=highlight>크레센도</color>가 발동합니다. 크레센도는 주변을 마구 튕겨 다니는 음표를 방출해 플레이어의 분대에 대미지를 줍니다.",
		pl = "Wrogowie zyskują 3 punkty <color=TROUPE1>Występu</color> <img=stack_icons:performance,icon_size/> za każdego zabitego wroga. Przy 20 punktach aktywują  <color=highlight>crescendo</color>, strzelając nutami, które odbijają się i zadają obrażenia twoim oddziałom.",
		ptBR = "Os inimigos ganham 3 pontos acumulados de <color=TROUPE1>Performance</color> <img=stack_icons:performance,icon_size/> por cada abate. Com 20 pontos, eles ativam <color=highlight>Crescendo</color>, liberando notas musicais que quicam e causam dano à sua equipe.",
		zhCN = "敌人每次击杀， 获得3层<color=TROUPE1>演出</color> <img=stack_icons:performance,icon_size/> 状态。 累计叠加到20层时， 触发<color=highlight>渐强</color>状态， 发射音符， 音符在周围弹跳， 对附近敌人造成伤害。 "
	},
	difficulty_beating_heart = {
		de = "Verwünschte <color=bad_red>Herzen</color> erscheinen im Dungeon. Solange sie <shakeletters>schlagen</shakeletters> werden gefallene Gegner alle 20 Sekunden reanimiert.",
		en = "В подземелье появляются проклятые <color=bad_red>сердца</color>. Пока они <shakeletters>бьются</shakeletters>, павшие враги оживают каждые 20 секунд.",
		es = "Aparecen en la mazmorra <color=bad_red>corazones</color> malditos. Mientras siguen <shakeletters>latiendo</shakeletters>, los enemigos caídos se reaniman cada 20 segundos.",
		fr = "Des <color=bad_red>cœurs</color> maudits apparaissent dans le donjon. Tant qu’ils <shakeletters>battent</shakeletters>, les ennemis vaincus sont ranimés toutes les 20 secondes.",
		ja = "ダンジョンに呪われた<color=bad_red>心臓</color>が出現する。 それが<shakeletters>鼓動</shakeletters>している間は、 倒れた敵が20秒ごとに蘇生する。 ",
		ko = "저주받은 <color=bad_red>심장</color>이 던전에 등장합니다. 저주받은 심장이 <shakeletters>뛰는 동안</shakeletters>, 20초마다 쓰러뜨린 적들이 다시 부활합니다.",
		pl = "W lochach pojawiają się przeklęte <color=bad_red>serca</color>. Póki <shakeletters>biją</shakeletters>, polegli wrogowie są wskrzeszani co 20 sekund.",
		ptBR = "<color=bad_red>Corações</color> amaldiçoados aparecem na masmorra. Enquanto eles ainda <shakeletters>baterem</shakeletters>, os inimigos caídos serão reanimados a cada 20 segundos.",
		zhCN = "地牢中出现受诅咒的<color=bad_red>心脏</color>。 心脏<shakeletters>搏动</shakeletters>期间， 倒下的敌人每20秒受到一次征召。 "
	},
	skill_tree_points_remaining = {
		de = "Verbleibende Punkte: ",
		en = "Осталось очков: ",
		es = "Puntos restantes: ",
		fr = "Points restants : ",
		ja = "残りポイント： ",
		ko = "남은 포인트:",
		pl = "Pozostałe punkty: ",
		ptBR = "Pontos restantes: ",
		zhCN = "剩余点数： "
	},
	skill_tree = {
		de = "Fertigkeitenbaum",
		en = "Древо навыков",
		es = "Árbol de habilidades",
		fr = "Arbre de compétences",
		ja = "スキルツリー",
		ko = "스킬 트리",
		pl = "Drzewko umiejętności",
		ptBR = "Árvore de habilidades",
		zhCN = "技能树"
	},
	skill_tree_reset = {
		de = "Fertigkeitenbaum zurücksetzen",
		en = "Сбросить древо навыков",
		es = "Restablecer árbol de habilidades",
		fr = "Réinitialiser l’arbre de compétences",
		ja = "スキルツリーをリセット",
		ko = "스킬 트리 초기화",
		pl = "Zresetuj drzewko umiejętności",
		ptBR = "Redefinir árvore de habilidades",
		zhCN = "重置技能树"
	},
	skill_tree_reset_single_skill = {
		de = "Diese Fertigkeit zurücksetzen",
		en = "Сбросить этот навык",
		es = "Restablecer esta habilidad",
		fr = "Réinitialiser cette compétence",
		ja = "このスキルをリセット",
		ko = "이 스킬 초기화",
		pl = "Zresetuj tę umiejętność",
		ptBR = "Redefinir esta habilidade",
		zhCN = "重置此技能"
	},
	skill_tree_exit = {
		de = "Fertigkeitenbaum verlassen",
		en = "Выйти из древа навыков",
		es = "Salir del árbol de habilidades",
		fr = "Quitter l’arbre de compétences",
		ja = "スキルツリーを終了",
		ko = "스킬 트리 닫기",
		pl = "Zamknij drzewko umiejętności",
		ptBR = "Sair da árvore de habilidades",
		zhCN = "退出技能树"
	},
	skill_tree_maxed = {
		de = "<color=highlight>Maximal</color>",
		en = "<color=highlight>Предел</color>",
		es = "<color=highlight>Al máximo</color>",
		fr = "<color=highlight>Au maximum</color>",
		ja = "<color=highlight>最大</color>",
		ko = "<color=highlight>최대</color>",
		pl = "<color=highlight>Maks.</color>",
		ptBR = "<color=highlight>Maximizado</color>",
		zhCN = "<color=highlight>已升满</color>"
	},
	skill_tree_unavailable = {
		de = "<color=bad_red>Nicht verfügbar</color>",
		en = "<color=bad_red>Недоступно</color>",
		es = "<color=bad_red>No disponible</color>",
		fr = "<color=bad_red>Indisponible</color>",
		ja = "<color=bad_red>利用不可</color>",
		ko = "<color=bad_red>사용 불가</color>",
		pl = "<color=bad_red>Niedostępne</color>",
		ptBR = "<color=bad_red>Indisponível</color>",
		zhCN = "<color=bad_red>不可用</color>"
	},
	curses_title = {
		de = "Flüche auswählen",
		en = "Выберите проклятия",
		es = "Seleccionar maldiciones",
		fr = "Sélectionner des Malédictions",
		ja = "呪いを選択",
		ko = "저주 선택",
		pl = "Wybierz klątwy",
		ptBR = "Selecionar Maldições",
		zhCN = "选择诅咒"
	},
	curses_select_more = {
		de = "Du musst noch <color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color> Flüche auswählen, bevor du fortfahren kannst.",
		en = "Прежде чем продолжить, вам нужно выбрать еще <color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color> проклятий.",
		es = "Tienes que seleccionar <color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color> maldiciones más antes de continuar.",
		fr = "Vous devez sélectionner <color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color> Malédictions supplémentaires pour pouvoir continuer.",
		ja = "先に進むには、 あと<color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color>個の呪いを選択する必要がある。 ",
		ko = "계속하려면 <color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color>개의 저주를 더 선택해야 합니다",
		pl = "Musisz wybrać jeszcze <color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color> klątw(y), aby kontynuować",
		ptBR = "Você precisa selecionar mais <color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color> Maldição(ões) para continuar.",
		zhCN = "你需要再选择<color=bad_red><size=0.15><shakeletters>replace_num</shakeletters></size></color>个诅咒才能继续游戏。 "
	},
	curses_enough = {
		de = "Wenn du weitere Flüche auswählst, erhältst du <color=good_green>Riten</color>.",
		en = "Если вы выберете дополнительные проклятия, то получите <color=good_green>ритуалы</color>.",
		es = "Si seleccionas maldiciones adicionales, recibirás <color=good_green>ritos</color>.",
		fr = "Si vous sélectionnez des Malédictions supplémentaires, vous obtiendrez des <color=good_green>Rites</color>.",
		ja = "追加で呪いを選択すると、 <color=good_green>儀式</color>が手に入る。 ",
		ko = "추가로 저주를 선택하면 <color=good_green>의식</color>을 획득합니다.",
		pl = "Jśli wybierzesz dodatkowe klątwy, otrzymasz <color=good_green>obrzędy</color>.",
		ptBR = "Se você selecionar Maldições adicionais, receberá <color=good_green>Ritos</color>.",
		zhCN = "如果你选择的诅咒数量超过要求， 你将获得<color=good_green>仪式</color>。 "
	},
	curses_earned_rites = {
		de = "Du hast <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> Riten erhalten.",
		en = "Вы получили <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> ритуалов.",
		es = "Has obtenido <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> ritos.",
		fr = "Vous avez obtenu <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> Rites.",
		ja = "<color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>個の儀式を獲得した。 ",
		ko = "<color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>개의 의식을 획득했습니다.",
		pl = "Zdobyto tyle obrzędów: <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>.",
		ptBR = "Você recebeu <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> Rito(s).",
		zhCN = "你已获得<color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>个仪式。 "
	},
	rites_title = {
		de = "Riten auswählen",
		en = "Выберите ритуалы",
		es = "Seleccionar ritos",
		fr = "Sélectionnez des Rites",
		ja = "儀式を選択",
		ko = "의식을 선택하세요",
		pl = "Wybierz rytuały",
		ptBR = "Selecione os Ritos",
		zhCN = "选择仪式"
	},
	rites_select_more = {
		de = "Wähle bis zu <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> Riten aus.",
		en = "Выберите до <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> ритуалов.",
		es = "Selecciona hasta <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> ritos.",
		fr = "Sélectionnez jusqu’à <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> Rites.",
		ja = "最大<color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>個の儀式を獲得できる。 ",
		ko = "최대 <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>개의 의식을 선택하세요",
		pl = "Wybierz maks. tyle rytuałów: <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>.",
		ptBR = "Selecione até <color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color> Rito(s).",
		zhCN = "最多选择<color=good_green><size=0.15><wavewords>replace_num</wavewords></size></color>个仪式"
	},
	run_end_victory = {
		de = "Sieg",
		en = "Победа",
		es = "Victoria",
		fr = "Victoire",
		ja = "勝利",
		ko = "승리",
		pl = "Zwycięstwo",
		ptBR = "Vitória",
		zhCN = "胜利"
	},
	run_end_defeat = {
		de = "Niederlage",
		en = "Поражение",
		es = "Derrota",
		fr = "Défaite",
		ja = "敗北",
		ko = "패배",
		pl = "Porażka",
		ptBR = "Derrota",
		zhCN = "失败"
	},
	run_end_stat_cost = {
		de = "Eingesetzte Dukaten",
		en = "Потрачено дукатов",
		es = "Ducados gastados",
		fr = "Ducats dépensés",
		ja = "使用したダカット",
		ko = "사용한 두카트",
		pl = "Wydane dukaty",
		ptBR = "Ducados gastos",
		zhCN = "已花费达卡金币"
	},
	run_end_stat_damage_dealt = {
		de = "Verursachter Schaden",
		en = "Нанесённый урон",
		es = "Daño infligido",
		fr = "Dégâts infligés",
		ja = "与えたダメージ",
		ko = "가한 피해",
		pl = "Zadane obrażenia",
		ptBR = "Dano causado",
		zhCN = "造成伤害"
	},
	run_end_stat_dps = {
		de = "Schaden pro Sekunde",
		en = "Урон в секунду",
		es = "Daño por segundo",
		fr = "Dégâts par seconde",
		ja = "1秒あたりのダメージ",
		ko = "초당 피해량",
		pl = "Obrażenia na sekundę",
		ptBR = "Dano por segundo",
		zhCN = "每秒伤害"
	},
	run_end_stat_kills = {
		de = "Kills",
		en = "Убийства",
		es = "Bajas",
		fr = "Éliminations",
		ja = "キル数",
		ko = "처치 수",
		pl = "Zabójstwa",
		ptBR = "Abates",
		zhCN = "击杀数"
	},
	run_end_stat_damage_received = {
		de = "Erhaltener Schaden",
		en = "Полученный урон",
		es = "Daño recibido",
		fr = "Dégâts reçus",
		ja = "受到したダメージ",
		ko = "받은 피해",
		pl = "Otrzymane obrażenia",
		ptBR = "Dano recebido",
		zhCN = "受到伤害"
	},
	run_end_stat_deaths = {
		de = "Tode",
		en = "Смерти",
		es = "Muertes",
		fr = "Morts",
		ja = "死亡回数",
		ko = "사망 횟수",
		pl = "Zgony",
		ptBR = "Mortes",
		zhCN = "死亡次数"
	},
	run_end_level_difficulty = {
		de = "Level-Schwierigkeitsgrad",
		en = "Сложность уровня",
		es = "Dificultad del nivel",
		fr = "Difficulté du niveau",
		ja = "ステージ難易度",
		ko = "레벨 난이도",
		pl = "Trudność poziomu",
		ptBR = "Dificuldade do nível",
		zhCN = "关卡难度"
	},
	run_end_time_played = {
		de = "Spielzeit",
		en = "Время в забеге",
		es = "Tiempo jugador",
		fr = "Temps de jeu",
		ja = "プレイ時間",
		ko = "플레이 시간",
		pl = "Czas gry",
		ptBR = "Tempo de jogo",
		zhCN = "游玩时间"
	},
	run_end_threat_level = {
		de = "Bedrohungsstufe",
		en = "Уровень угрозы",
		es = "Nivel de amenaza",
		fr = "Niveau de menace",
		ja = "脅威レベル",
		ko = "위협 수준",
		pl = "Poziom zagrożenia",
		ptBR = "Nível da ameaça",
		zhCN = "威胁等级"
	},
	run_end_ducats_gained = {
		de = "Erhaltene Dukaten <img=HUD:money_icon,icon_size/>",
		en = "Дукаты за забег <img=HUD:money_icon,icon_size/>",
		es = "Ducados obtenidos <img=HUD:money_icon,icon_size/>",
		fr = "Ducats obtenus <img=HUD:money_icon,icon_size/>",
		ja = "獲得したダカット<img=HUD:money_icon,icon_size/>",
		ko = "획득한 두카트 <img=HUD:money_icon,icon_size/>",
		pl = "Zdobyte dukaty <img=HUD:money_icon,icon_size/>",
		ptBR = "Ducados adquiridos <img=HUD:money_icon,icon_size/>",
		zhCN = "获得的达卡金币 <img=HUD:money_icon,icon_size/>"
	},
	run_end_corpuscles_gained = {
		de = "Erhaltene Korpuskel <img=HUD:xp_icon,icon_size/>",
		en = "Полученные корпускулы <img=HUD:xp_icon,icon_size/>",
		es = "Corpúsculos obtenidos <img=HUD:xp_icon,icon_size/>",
		fr = "Corpuscules obtenus <img=HUD:xp_icon,icon_size/>",
		ja = "獲得した血球<img=HUD:xp_icon,icon_size/>",
		ko = "획득한 혈괴 <img=HUD:xp_icon,icon_size/>",
		pl = "Zdobyte krople krwi <img=HUD:xp_icon,icon_size/>",
		ptBR = "Corpúsculos adquiridos <img=HUD:xp_icon,icon_size/>",
		zhCN = "获得的血细胞 <img=HUD:xp_icon,icon_size/>"
	},
	run_end_items_gained = {
		de = "Erhaltene Gegenstände",
		en = "Добытые предметы",
		es = "Objetos obtenidos",
		fr = "Objets obtenus",
		ja = "獲得したアイテム",
		ko = "획득한 아이템",
		pl = "Zdobyte przedmioty",
		ptBR = "Itens obtidos",
		zhCN = "获得的物品"
	},
	run_end_enemies_killed = {
		de = "Getötete Gegner",
		en = "Убито врагов",
		es = "Enemigos asesinados",
		fr = "Ennemis éliminés",
		ja = "倒した敵",
		ko = "처치한 적",
		pl = "Zabici wrogowie",
		ptBR = "Inimigos abatidos",
		zhCN = "击杀的敌人"
	},
	run_end_curses = {
		de = "Flüche",
		en = "Проклятия",
		es = "Maldiciones",
		fr = "Malédictions",
		ja = "呪い",
		ko = "저주",
		pl = "Klątwy",
		ptBR = "Maldições",
		zhCN = "诅咒"
	},
	run_end_rites = {
		de = "Riten",
		en = "Ритуалы",
		es = "Ritos",
		fr = "Rites",
		ja = "儀式",
		ko = "의식",
		pl = "Obrzędy",
		ptBR = "Ritos",
		zhCN = "仪式"
	},
	run_end_difficulty_multiplier = {
		de = "Schwierigkeitsmultiplikator",
		en = "Множитель сложности",
		es = "Multiplicador de dificultad",
		fr = "Multiplicateur de difficulté",
		ja = "難易度倍率",
		ko = "난이도 배율",
		pl = "Mnożnik poziomu trudności",
		ptBR = "Multiplicador de dificuldade",
		zhCN = "难度倍数"
	},
	run_end_progress_multiplier = {
		de = "Fortschrittsmultiplikator",
		en = "Множитель прогресса",
		es = "Multiplicador de progreso",
		fr = "Multiplicateur de progression",
		ja = "進行度倍率",
		ko = "진행도 배율",
		pl = "Mnożnik postępów",
		ptBR = "Multiplicador de progresso",
		zhCN = "进度倍数"
	},
	run_end_achievement_bonus = {
		de = "Errungenschaftsbonus",
		en = "Бонус достижений",
		es = "Bonificación de logro",
		fr = "Bonus de succès",
		ja = "実績ボーナス",
		ko = "업적 보너스",
		pl = "Bonus za osiągnięcia",
		ptBR = "Bônus de conquista",
		zhCN = "成就加成"
	},
	run_end_level_up = {
		de = "Stufenaufstieg!",
		en = "Новый уровень!",
		es = "¡Nuevo nivel!",
		fr = "Niveau supérieur !",
		ja = "レベルアップ！ ",
		ko = "레벨 업!",
		pl = "Zdobyto poziom!",
		ptBR = "Subiu de nível!",
		zhCN = "升级！ "
	},
	new_unlocks = {
		de = "Neues freigeschaltet!",
		en = "Новые открытия!",
		es = "¡Nuevos desbloqueos!",
		fr = "Nouveaux déblocages !",
		ja = "新規アンロック！ ",
		ko = "신규 요소 잠금 해제!",
		pl = "Odblokowano coś nowego!",
		ptBR = "Novos desbloqueios!",
		zhCN = "解锁新内容！ "
	},
	unlock_type_level = {
		de = "Level",
		en = "Уровень",
		es = "Nivel",
		fr = "Niveau",
		ja = "ステージ",
		ko = "레벨",
		pl = "Poziom",
		ptBR = "Nível",
		zhCN = "关卡"
	},
	unlock_type_unit = {
		de = "Einheit",
		en = "Боец",
		es = "Unidad",
		fr = "Unité",
		ja = "ユニット",
		ko = "유닛",
		pl = "Jednostka",
		ptBR = "Unidade",
		zhCN = "单位"
	},
	unlock_type_item = {
		de = "Gegenstand",
		en = "Предмет",
		es = "Objeto",
		fr = "Objet",
		ja = "アイテム",
		ko = "아이템",
		pl = "Przedmiot",
		ptBR = "Item",
		zhCN = "物品"
	},
	unlock_type_playable_character = {
		de = "Spielbarer Charakter",
		en = "Игровой персонаж",
		es = "Personaje jugable",
		fr = "Personnage jouable",
		ja = "プレイアブルキャラクター",
		ko = "플레이 가능 캐릭터",
		pl = "Grywalna postać",
		ptBR = "Personagem jogável",
		zhCN = "可操作角色"
	},
	achievement_ascensions = {
		de = "Aufstiege",
		en = "Вознесения",
		es = "Ascensiones",
		fr = "Ascensions",
		ja = "昇華",
		ko = "승천",
		pl = "Wstąpienia",
		ptBR = "Ascensões",
		zhCN = "晋升"
	},
	achievement_acquisitions = {
		de = "Erwerbe",
		en = "Обретения",
		es = "Adquisiciones",
		fr = "Acquisitions",
		ja = "獲得",
		ko = "습득",
		pl = "Nabytki",
		ptBR = "Aquisições",
		zhCN = "收获"
	},
	achievement_enlistments = {
		de = "Einberufungen",
		en = "Вербовка",
		es = "Alistamientos",
		fr = "Recrutements",
		ja = "入隊",
		ko = "입대",
		pl = "Werbunek",
		ptBR = "Alistamentos",
		zhCN = "入队"
	},
	achievement_feats = {
		de = "Großtaten",
		en = "Подвиги",
		es = "Hazañas",
		fr = "Hauts faits",
		ja = "功績",
		ko = "기능",
		pl = "Dokonania",
		ptBR = "Feitos",
		zhCN = "功绩"
	},
	achievement_reward_xp = {
		de = "Erhalte replace_num XP.",
		en = "Получите replace_num опыта.",
		es = "Obtienes replace_num XP.",
		fr = "Accumuler replace_num EXP.",
		ja = "replace_numXPを獲得する。 ",
		ko = "replace_num xp을(를) 획득했다.",
		pl = "Zdobądź replace_num PD.",
		ptBR = "Ganhe replace_num de EXP.",
		zhCN = "获得replace_num点经验。 "
	},
	achievement_reward_unlock = {
		de = "replace_name freischalten.",
		en = "Открывает: replace_name.",
		es = "Desbloquea esto: replace_name.",
		fr = "Débloquer replace_name.",
		ja = "replace_nameをアンロックする。 ",
		ko = "replace_name을(를) 잠금해제했다.",
		pl = "Odblo­kuj: replace_name.",
		ptBR = "Desbloqueia replace_name.",
		zhCN = "解锁replace_name。 "
	},
	achievement_in_progress = {
		de = "In Bearbeitung",
		en = "В процессе",
		es = "En progreso",
		fr = "En cours",
		ja = "進行中",
		ko = "진행중",
		pl = "W trakcie",
		ptBR = "Em andamento",
		zhCN = "进行中"
	},
	achievement_not_currently_possible = {
		de = "Derzeit nicht möglich",
		en = "Сейчас невыполнимо",
		es = "Imposible ahora mismo",
		fr = "Impossible pour l’instant",
		ja = "現在は達成不可",
		ko = "현재 이용 불가",
		pl = "Obecnie niemożliwe",
		ptBR = "Não é possível no momento",
		zhCN = "目前无法完成"
	},
	achievement_title_win_run_with_no_oaths = {
		de = "Ungebunden",
		en = "Несвязанный",
		es = "Sin vínculos",
		fr = "Sans attaches",
		ja = "自由な体",
		ko = "자유의 몸",
		pl = "Sam sobie panem",
		ptBR = "Desatado",
		zhCN = "自由身"
	},
	achievement_description_win_run_with_no_oaths = {
		de = "Schließe einen Lauf ab, ohne einen Eid anzunehmen.",
		en = "Завершите забег, не приняв ни одной Клятвы.",
		es = "Completa una partida sin aceptar ningún juramento.",
		fr = "Terminer une partie sans accepter aucun Serment.",
		ja = "まったく誓いを受けずにランをクリアする。 ",
		ko = "어떤 맹세도 맺지 않고 회차를 완료했다.",
		pl = "Ukończ rozgrywkę bez składania jakiejkolwiek Przysięgi.",
		ptBR = "Complete uma partida sem aceitar nenhum Juramento.",
		zhCN = "在不接受任何誓约的情况下完成一局游戏。 "
	},
	achievement_title_recruit_three_top_tier_rats = {
		de = "Rattenkönig",
		en = "Крысиный король",
		es = "Rey de las ratas",
		fr = "Roi des rats",
		ja = "ラットキング",
		ko = "생쥐의 왕",
		pl = "Król szczurów",
		ptBR = "Rei Rato",
		zhCN = "鼠王"
	},
	achievement_description_recruit_three_top_tier_rats = {
		de = "Rekrutiere drei Ratten der höchsten Stufe.",
		en = "Наймите трех Крыс высшего ранга.",
		es = "Recluta 3 ratas de mayor rango.",
		fr = "Recruter trois Rats de niveau maximal.",
		ja = "最大ティアのネズミを3体雇用する。 ",
		ko = "탑 티어 생쥐를 3마리 고용했다.",
		pl = "Zwerbuj trzy Szczury najwyższego poziomu.",
		ptBR = "Recrute três Ratos de nível máximo.",
		zhCN = "招募3只顶级骨鼠。 "
	},
	achievement_title_recruit_five_top_tier_petards = {
		de = "Flammender Ruhm",
		en = "Пламя славы",
		es = "Llamas de gloria",
		fr = "Flammes de la gloire",
		ja = "栄光の炎",
		ko = "영광의 불길",
		pl = "W ogniu chwały",
		ptBR = "Chama da Glória",
		zhCN = "荣耀烈焰"
	},
	achievement_description_recruit_five_top_tier_petards = {
		de = "Rekrutiere fünf Petarde der höchsten Stufe.",
		en = "Наймите пять Петардиров высшего ранга.",
		es = "Recluta 5 petardos de mayor rango.",
		fr = "Recruter cinq Bombies de niveau maximal.",
		ja = "最大ティアの爆破兵を5体雇用する。 ",
		ko = "탑 티어 자폭병을 고용했다.",
		pl = "Zwerbuj pięć Petard najwyższego poziomu.",
		ptBR = "Recrute cinco Bombinhas de nível máximo.",
		zhCN = "招募5个顶级炸药兵。 "
	},
	achievement_title_reroll_loupe = {
		de = "Wählerisch",
		en = "Разборчивый",
		es = "Esclarecimiento",
		fr = "Avisé",
		ja = "目利き",
		ko = "분별력",
		pl = "Wybredny",
		ptBR = "Discernimento",
		zhCN = "挑剔"
	},
	achievement_description_reroll_loupe = {
		de = "Würfle 100-mal in einem Lauf neu.",
		en = "Обновите выбор 100 раз за один забег.",
		es = "Usa 100 reintentos en una partida.",
		fr = "Regénérer les choix 100 fois en une partie.",
		ja = "1回のランで100回リロールする。 ",
		ko = "한번의 회차에서 새로고침 100회를 달성했다.",
		pl = "Przelosuj 100 razy w jednym podejściu.",
		ptBR = "Revigore 100 vezes em uma partida.",
		zhCN = "在一局游戏内刷新100次。 "
	},
	achievement_title_thespian = {
		de = "Mime",
		en = "Лицедей",
		es = "Acto dramático",
		fr = "Thespien",
		ja = "役者",
		ko = "연기자",
		pl = "Aktor",
		ptBR = "Artista",
		zhCN = "演员"
	},
	achievement_description_thespian = {
		de = "Rekrutiere drei verschiedene Ensemble-Einheiten der höchsten Stufe.",
		en = "Наймите три разных отряда труппы высшего ранга.",
		es = "Recluta a 3 unidades de tropa distintas de mayor rango.",
		fr = "Recruter trois unités de type Piétaille de niveau maximal différentes.",
		ja = "異なる最大ティアの劇団員ユニットを3体雇用する。 ",
		ko = "각기 다른 3 탑 티어 트룹 유닛을 고용했다.",
		pl = "Zwerbuj trzy różne jednostki trupy najwyższego poziomu.",
		ptBR = "Recrute três unidades diferentes do tipo Trupe de nível máximo.",
		zhCN = "招募3种不同的顶级剧团单位。 "
	},
	achievement_title_unholy_hymn = {
		de = "Unheilige Hymne",
		en = "Нечестивая песнь",
		es = "Himno impío",
		fr = "Hymne impie",
		ja = "不浄な賛美歌",
		ko = "위험한 찬가",
		pl = "Bluźnierczy hymn",
		ptBR = "Canção Profana",
		zhCN = "渎神赞美诗"
	},
	achievement_description_unholy_hymn = {
		de = "Töte 10 Gegner mit Musiknoten.",
		en = "Убейте 10 врагов Музыкальными нотами.",
		es = "Mata a 10 enemigos usando notas musicales.",
		fr = "Tuer 10 ennemis à l’aide de Notes musicales.",
		ja = "音符で敵を10体倒す。 ",
		ko = "음표를 사용해 적 10명을 처치했다.",
		pl = "Zabij 10 wrogów za pomocą nut.",
		ptBR = "Mate 10 inimigos usando as Notas Musicais.",
		zhCN = "用音符杀死10个敌人。 "
	},
	achievement_title_fire_tornadoes = {
		de = "Glutmantie",
		en = "Повелитель углей",
		es = "Dominio del fuego",
		fr = "Tisseur de braises",
		ja = "残火の魔術師",
		ko = "불의 마법사",
		pl = "Mag żaru",
		ptBR = "Necromante das Cinzas",
		zhCN = "余烬法师"
	},
	achievement_description_fire_tornadoes = {
		de = "Habe gleichzeitig 5 Feuer-Tornados.",
		en = "Поддерживайте одновременно 5 огненных смерчей.",
		es = "Ten 5 tornados de fuego activos simultáneamente.",
		fr = "Avoir 5 Tornades enflammées simultanément.",
		ja = "同時に炎の旋風を5つ発生させる。 ",
		ko = "동시에 5개의 화염 폭풍을 소환했다.",
		pl = "Miej jednocześnie 5 ognistych tornad.",
		ptBR = "Tenha 5 tornados de fogo simultaneamente.",
		zhCN = "同时拥有5股火龙卷。 "
	},
	achievement_title_freeze_an_enemy = {
		de = "Frostweber",
		en = "Ткач льда",
		es = "Tejescarcha",
		fr = "Tisseur de givre",
		ja = "氷の紡ぎ手",
		ko = "프로스트 위버",
		pl = "Tkający mróz",
		ptBR = "Tecelão de Geada",
		zhCN = "织霜者"
	},
	achievement_description_freeze_an_enemy = {
		de = "Friere einen Gegner ein.",
		en = "Заморозьте врага.",
		es = "Congela a un enemigo.",
		fr = "Geler un ennemi.",
		ja = "敵を凍らせる。 ",
		ko = "적을 얼려버렸다.",
		pl = "Zamroź wroga.",
		ptBR = "Congele um inimigo.",
		zhCN = "让1个敌人陷入霜冻状态。 "
	},
	achievement_title_plague_enemies = {
		de = "Schwarzer Tod",
		en = "Черная смерть",
		es = "Muerte negra",
		fr = "Peste noire",
		ja = "黒死病",
		ko = "흑사병",
		pl = "Czarna śmierć",
		ptBR = "Peste Negra",
		zhCN = "黑死病"
	},
	achievement_description_plague_enemies = {
		de = "Habe gleichzeitig 20 gegnerische Einheiten mit Seuche infiziert.",
		en = "Одновременно заразите Чумой 20 вражеских бойцов.",
		es = "Infecta a 20 enemigos con plaga simultáneamente.",
		fr = "Infecter 20 unités ennemies avec la Peste simultanément.",
		ja = "同時に20体の敵に疫病を感染させる。 ",
		ko = "적 유닛 20마리를 동시에 전염병으로 감염시켰다.",
		pl = "Zadaj Zarazę 20 wrogim jednostkom jednocześnie.",
		ptBR = "Infecte 20 unidades inimigas com a Peste simultaneamente.",
		zhCN = "同时感染20个敌方单位， 使其获得瘟疫状态。 "
	},
	achievement_title_max_money = {
		de = "Langfinger",
		en = "Воришка",
		es = "Pillaje",
		fr = "Pilleur",
		ja = "こそ泥",
		ko = "좀도둑",
		pl = "Rabuś",
		ptBR = "Gatuno",
		zhCN = "小偷小摸"
	},
	achievement_description_max_money = {
		de = "Sammle 999 Dukaten an.",
		en = "Накопите 999 дукатов.",
		es = "Reúne 999 ducados.",
		fr = "Amasser 999 ducats.",
		ja = "ダカットを999集める。 ",
		ko = "999개의 두카트를 모았다.",
		pl = "Zgromadź 999 dukatów.",
		ptBR = "Junte 999 ducados.",
		zhCN = "累计获得999枚达卡金币。 "
	},
	achievement_title_max_xp = {
		de = "Fleischsammler",
		en = "Собиратель плоти",
		es = "Recolección de carne",
		fr = "Collectionneur de chair",
		ja = "肉の収集家",
		ko = "육신 수집가",
		pl = "Kolekcjoner mięsa",
		ptBR = "Colecionador de Carne",
		zhCN = "血肉收藏家"
	},
	achievement_description_max_xp = {
		de = "Sammle 999 Korpuskel an.",
		en = "Накопите 999 корпускул.",
		es = "Reúne 999 corpúsculos.",
		fr = "Amasser 999 corpuscules.",
		ja = "血球を999集める。 ",
		ko = "999개의 혈괴를 모았다.",
		pl = "Zgromadź 999 kropli krwi.",
		ptBR = "Junte 999 corpúsculos.",
		zhCN = "累计获得999个血细胞。 "
	},
	achievement_title_have_zombies = {
		de = "Prometheus",
		en = "Прометей",
		es = "Prometeo",
		fr = "Prométhée",
		ja = "プロメテウス",
		ko = "프로메테우스",
		pl = "Prometeusz",
		ptBR = "Prometeu",
		zhCN = "普罗米修斯"
	},
	achievement_description_have_zombies = {
		de = "Lasse drei reanimierte Gegner gleichzeitig für dich kämpfen (mit Aas-Schlag und Psychoaktiver Fungus).",
		en = "Заставьте трех оживленных врагов одновременно сражаться на вашей стороне (с помощью Carrion Strike и Psychoactive Fungus).",
		es = "Ten 3 enemigos reanimados luchando para ti a la vez (usando Golpe carroñero y Moho psicoactivo).",
		fr = "Faire combattre simultanément trois ennemis ranimés pour vous (avec Frappe charognarde et Champignon psychoactif).",
		ja = "同時に3体の再生した敵に、 味方として戦わせる（腐敗攻撃と幻覚キノコを使用）。 ",
		ko = "부활시킨 적 3명이 동시에 플레이어 편에서 싸우도록 했다 (부패 공격 및 향정신성 균류 사용).",
		pl = "Spraw, by jednocześnie walczyło dla ciebie trzech ożywionych wrogów (używając Uderzenia rozkładu i Psychoaktywnego grzyba).",
		ptBR = "Faça com que três inimigos reanimados lutem por você ao mesmo tempo (usando Golpe Repugnante e Fungo Psicoativo).",
		zhCN = "同时征召3名敌人为你而战（使用腐肉突袭和致幻蘑菇）。 "
	},
	achievement_title_win_with_zombie = {
		de = "Unreiner Lehm",
		en = "Оскверненная глина",
		es = "Arcilla mancillada",
		fr = "Argile souillée",
		ja = "汚れた粘土",
		ko = "더러워진 점토",
		pl = "Spaczona glina",
		ptBR = "Barro Corrompido",
		zhCN = "污秽陶土"
	},
	achievement_description_win_with_zombie = {
		de = "Schließe einen Lauf mit Adam ab.",
		en = "Завершите забег за Адама.",
		es = "Completa una partida con Adán.",
		fr = "Terminer une partie avec Adam.",
		ja = "アダムでランをクリアする。 ",
		ko = "아담과 함께 회차를 완료했다.",
		pl = "Ukończ podejście Adamem.",
		ptBR = "Conclua uma partida usando Adam.",
		zhCN = "用亚当完成一局游戏。 "
	},
	achievement_title_win_with_low_tier = {
		de = "Bevölkerungsplaner",
		en = "Архитектор орды",
		es = "Planificación de población",
		fr = "Planificateur de population",
		ja = "人口プランナー",
		ko = "인구계획 전문가",
		pl = "Planowanie populacji",
		ptBR = "Planejador Populacional",
		zhCN = "人口规划师"
	},
	achievement_description_win_with_low_tier = {
		de = "Schließe einen Lauf mit Den Vielen ab.",
		en = "Завершите забег за Множество.",
		es = "Completa una partida con La Multitud.",
		fr = "Terminer une partie avec la Multitude.",
		ja = "数多なる者でランをクリアする。 ",
		ko = "매니와 함께 회차를 완료했다.",
		pl = "Ukończ podejście Legionem.",
		ptBR = "Conclua uma partida usando A Multidão.",
		zhCN = "用大众完成一局游戏。 "
	},
	achievement_title_recruit_two_top_tier_mages = {
		de = "Arkanist",
		en = "Арканист",
		es = "Arcanismo",
		fr = "Arcaniste",
		ja = "秘技の使い手",
		ko = "아르카니스트",
		pl = "Mistrz sztuk tajemnych",
		ptBR = "Arcanista",
		zhCN = "奥术师"
	},
	achievement_description_recruit_two_top_tier_mages = {
		de = "Rekrutiere zwei unterschiedliche arkane Einheiten der höchsten Stufe.",
		en = "Наймите два разных арканных отряда высшего ранга.",
		es = "Recluta a 2 unidades de arcano distintas de mayor rango.",
		fr = "Recruter deux unités de type Arcanes de niveau maximal différentes.",
		ja = "異なる最大ティアの神秘ユニットを2体雇用する。 ",
		ko = "각각 다른 2명의 탑티어 아케인 유닛을 고용했다.",
		pl = "Zwerbuj dwie różne jednostki tajemne najwyższego poziomu.",
		ptBR = "Recrute duas unidades Arcanas diferentes de nível máximo.",
		zhCN = "招募2种不同的顶级秘法单位。 "
	},
	achievement_title_recruit_top_tier_cleric = {
		de = "Fanatiker",
		en = "Фанатик",
		es = "Fanatismo",
		fr = "Zélote",
		ja = "狂信者",
		ko = "광신도",
		pl = "Fanatyk",
		ptBR = "Fanático",
		zhCN = "狂信徒"
	},
	achievement_description_recruit_top_tier_cleric = {
		de = "Rekrutiere einen Kleriker der höchsten Stufe.",
		en = "Наймите Клирика высшего ранга.",
		es = "Recluta a 1 clérigo de mayor rango.",
		fr = "Recruter un Clerc de niveau maximal.",
		ja = "最大ティアの聖職者を雇用する。 ",
		ko = "탑 티어 성직자를 모집했다.",
		pl = "Zwerbuj Kleryka najwyższego poziomu.",
		ptBR = "Recrute um Clérigo de nível máximo.",
		zhCN = "招募1个顶级祭司。 "
	},
	achievement_title_get_rooted_items = {
		de = "Rankenweber",
		en = "Плетельщик лоз",
		es = "Tejenredaderas",
		fr = "Tisseur de lianes",
		ja = "ツルの紡ぎ手",
		ko = "덩굴 방직공",
		pl = "Tkający pnącza",
		ptBR = "Tecelão de Videiras",
		zhCN = "编织藤蔓之人"
	},
	achievement_description_get_rooted_items = {
		de = "Erhalte Fesselranken und Verdorbene Wurzeln.",
		en = "Получите Shacklevines и Blighted Roots.",
		es = "Obtén Cadenas de vid y Raíces de plaga.",
		fr = "Obtenir Entraves végétales et Racines gangrenées.",
		ja = "束縛するツルと枯れた根を入手する。 ",
		ko = "덩굴족쇄와 말라죽은 뿌리를 손에 넣었다.",
		pl = "Zdobądź Krępujące pnącza i Przeklęte korzenie.",
		ptBR = "Obtenha Videiras Aprisionadoras e Raízes Frágeis.",
		zhCN = "获得藤蔓镣铐和枯树根。 "
	},
	achievement_title_win_with_blood_bond = {
		de = "Purpurpakt",
		en = "Багровый пакт",
		es = "Pacto carmesí",
		fr = "Pacte écarlate",
		ja = "深紅の契約",
		ko = "피의 협정",
		pl = "Karmazynowy pakt",
		ptBR = "Pacto Carmesim",
		zhCN = "猩红契约"
	},
	achievement_description_win_with_blood_bond = {
		de = "Gewinne einen Lauf mit Blutsband.",
		en = "Победите в забеге, взяв Blood Bond.",
		es = "Gana una partida con Vínculo de sangre.",
		fr = "Gagner une partie avec Lien de sang.",
		ja = "血の契約を所持してランをクリアする。 ",
		ko = "피의 계약을 가지고 회차를 완료했다.",
		pl = "Wygraj podejście, używając Więzi krwi.",
		ptBR = "Vença uma partida com o Vínculo Sanguíneo.",
		zhCN = "用血之契约赢得一局游戏。 "
	},
	achievement_title_get_thorns = {
		de = "Stachelig",
		en = "Колючий",
		es = "Espinoso",
		fr = "Piquant",
		ja = "トゲトゲ",
		ko = "뾰족뾰족",
		pl = "Kolczasty",
		ptBR = "Espinhoso",
		zhCN = "扎手"
	},
	achievement_description_get_thorns = {
		de = "Erhalte Splitterdornen.",
		en = "Получите Splinterthorns.",
		es = "Obtén Espinas astilladas.",
		fr = "Obtenir Épines osseuses.",
		ja = "トゲの破片を入手する。 ",
		ko = "질주하는 가시를 획득했다.",
		pl = "Zdobądź Ciernie.",
		ptBR = "Obtenha Lascas de Espinhos.",
		zhCN = "获得破碎荆棘。 "
	},
	achievement_title_thorns_kills = {
		de = "Unbeugsam",
		en = "Несокрушимый",
		es = "Irrompible",
		fr = "Inébranlable",
		ja = "不屈",
		ko = "언브레이커블",
		pl = "Nie do pobicia",
		ptBR = "Inquebrável",
		zhCN = "坚不可摧"
	},
	achievement_description_thorns_kills = {
		de = "Töte 100 Gegner mit Dornenschaden.",
		en = "Убейте 100 врагов уроном от шипов.",
		es = "Mata a 100 enemigos con daño de espinas.",
		fr = "Tuer 100 ennemis avec des dégâts d’épines.",
		ja = "トゲダメージで敵を100体倒す。 ",
		ko = "가시 대미지로 적 100마리를 처치했다.",
		pl = "Zabij 100 wrogów obrażeniami od kolców.",
		ptBR = "Mate 100 inimigos usando o dano de espinhos.",
		zhCN = "用荆棘伤害击杀100个敌人。 "
	},
	achievement_title_tangled = {
		de = "Verwickelt",
		en = "Опутанный",
		es = "Enredado",
		fr = "Pris dans la toile",
		ja = "蜘蛛の巣",
		ko = "엉망진창",
		pl = "Splątanie",
		ptBR = "Enredado",
		zhCN = "千丝万缕"
	},
	achievement_description_tangled = {
		de = "Betrete die Spinnenhöhle.",
		en = "Войдите в Логово Паука.",
		es = "Accede a la guarida de la araña.",
		fr = "Entrer dans l’Antre de l’araignée.",
		ja = "蜘蛛の巣窟に入る。 ",
		ko = "거미의 은신처에 진입했다.",
		pl = "Wejdź do Leża pająka.",
		ptBR = "Entre no Covil da Aranha.",
		zhCN = "进入蜘蛛巢穴。 "
	},
	achievement_title_invulnerable_friendlies = {
		de = "Unantastbar",
		en = "Неуязвимый",
		es = "Insensibilidad",
		fr = "Insensible",
		ja = "鉄壁",
		ko = "불변",
		pl = "Niezniszczalny",
		ptBR = "Impenetrável",
		zhCN = "无懈可击"
	},
	achievement_description_invulnerable_friendlies = {
		de = "Habe gleichzeitig 5 Einheiten mit Unverwundbar.",
		en = "Одновременно держите 5 бойцов под эффектом Invulnerable.",
		es = "Ten 5 unidades con invulnerabilidad simultáneamente.",
		fr = "Avoir 5 unités avec Invulnérable simultanément.",
		ja = "同時に5体のユニットを無敵状態にする。 ",
		ko = "동시에 5마리의 무적 유닛을 보유했다.",
		pl = "Miej jednocześnie 5 jednostek z efektem Niewrażliwość.",
		ptBR = "Tenha 5 unidades com a condição Invulnerável simultaneamente.",
		zhCN = "同时让5个单位处于无敌状态。 "
	},
	achievement_title_incisive_stacks = {
		de = "Adlerauge",
		en = "Орлиный глаз",
		es = "Perfección",
		fr = "20/20",
		ja = "正常視力",
		ko = "20/20",
		pl = "20/20",
		ptBR = "20/20",
		zhCN = "千里眼"
	},
	achievement_description_incisive_stacks = {
		de = "Habe eine Einheit mit 10 Stapeln Präzise.",
		en = "Соберите 10 зарядов Incisive на одном бойце.",
		es = "Ten una unidad con 10 acumulaciones de incisión.",
		fr = "Avoir une unité avec 10 cumuls d’Incisif.",
		ja = "ユニット1体に10スタックの鋭敏を付与する。 ",
		ko = "예리 10 스택을 달성한 유닛을 보유했다.",
		pl = "Miej jednostkę z 10 punktami efektu Celność.",
		ptBR = "Tenha uma unidade com 10 acúmulos de Incisivo.",
		zhCN = "让1个单位拥有10层洞察状态。 "
	},
	achievement_title_cloaked_stacks = {
		de = "Verborgen",
		en = "Сокрытый",
		es = "Oculto",
		fr = "Caché",
		ja = "潜伏",
		ko = "엄폐",
		pl = "Ukryty",
		ptBR = "Oculto",
		zhCN = "匿影藏形"
	},
	achievement_description_cloaked_stacks = {
		de = "Habe eine Einheit mit 10 Stapeln Getarnt.",
		en = "Соберите 10 зарядов Cloaked на одном бойце.",
		es = "Ten una unidad con 10 acumulaciones de velo.",
		fr = "Avoir une unité avec 10 cumuls de Camouflage.",
		ja = "ユニット1体に10スタックの隠密を付与する。 ",
		ko = "은신 10스택을 달성한 유닛을 보유했다.",
		pl = "Miej jednostkę z 10 punktami efektu Osłona.",
		ptBR = "Tenha uma unidade com 10 acúmulos de Encoberto.",
		zhCN = "让1个单位拥有10层隐蔽状态。 "
	},
	achievement_title_dodges_1000 = {
		de = "Schlüpfrig",
		en = "Неуловимый",
		es = "Evasión",
		fr = "Insaisissable",
		ja = "俊敏",
		ko = "회피왕",
		pl = "Nieuchwytny",
		ptBR = "Ardiloso",
		zhCN = "闪转腾挪"
	},
	achievement_description_dodges_1000 = {
		de = "Weiche in einem Lauf 1.000-mal aus.",
		en = "Уклонитесь 1000 раз за один забег.",
		es = "Esquiva 1000 veces en una partida.",
		fr = "Esquiver 1000 fois en une partie.",
		ja = "1回のランで1,000回、 回避する。 ",
		ko = "한 회차에서 회피를 1,000회 달성했다.",
		pl = "Wykonaj unik 1000 razy w jednym podejściu.",
		ptBR = "Esquive 1,000 vezes em uma partida.",
		zhCN = "在一局游戏内闪避1000次。 "
	},
	achievement_title_crits_1000 = {
		de = "Verheerend",
		en = "Сокрушительный",
		es = "Devastación",
		fr = "Dévastateur",
		ja = "壊滅",
		ko = "파괴왕",
		pl = "Niszczyciel",
		ptBR = "Devastador",
		zhCN = "毁天灭地"
	},
	achievement_description_crits_1000 = {
		de = "Lande in einem Lauf 1.000 Kritische Treffer.",
		en = "Нанесите 1000 критических ударов за один забег.",
		es = "Inflige daño crítico 1000 veces en una partida.",
		fr = "Réaliser 1000 coups critiques en une partie.",
		ja = "1回のランで1,000回クリティカルヒットする。 ",
		ko = "한 회차에서 치명 공격을 1,000회 달성했다.",
		pl = "Zadaj 1000 trafień krytycznych w jednym podejściu.",
		ptBR = "Acerte 1,000 acertos críticos em uma partida.",
		zhCN = "在一局游戏内暴击1000次。 "
	},
	achievement_title_murderer = {
		de = "Mörder",
		en = "Убийца",
		es = "Masacre",
		fr = "Meurtrier",
		ja = "殺害者",
		ko = "살인자",
		pl = "Morderca",
		ptBR = "Assassino",
		zhCN = "杀人犯"
	},
	achievement_description_murderer = {
		de = "Töte 500 Gegner in einem Lauf.",
		en = "Убейте 500 врагов за один забег.",
		es = "Mata a 500 enemigos en una partida.",
		fr = "Tuer 500 ennemis en une partie.",
		ja = "1回のランで敵を500体倒す。 ",
		ko = "한 회차에서 500명의 적을 처치했다",
		pl = "Zabij 500 wrogów w jednym podejściu.",
		ptBR = "Mate 500 inimigos em uma partida.",
		zhCN = "在一局游戏内击杀500个敌人。 "
	},
	achievement_title_death_tome = {
		de = "Totenschrift",
		en = "Том смерти",
		es = "Libro mortal",
		fr = "Tome de la mort",
		ja = "死の書",
		ko = "죽음의 책",
		pl = "Tom śmierci",
		ptBR = "Tomo da Morte",
		zhCN = "死亡丧钟"
	},
	achievement_description_death_tome = {
		de = "Töte 750 Gegner in einem Lauf.",
		en = "Убейте 750 врагов за один забег.",
		es = "Mata a 750 enemigos en una partida.",
		fr = "Tuer 750 ennemis en une partie.",
		ja = "1回のランで敵を750体倒す。 ",
		ko = "한 회차에서 750명의 적을 처치했다",
		pl = "Zabij 750 wrogów w jednym podejściu.",
		ptBR = "Mate 750 inimigos em uma partida.",
		zhCN = "在一局游戏内击杀750个敌人。 "
	},
	achievement_title_kills_1000 = {
		de = "Killer",
		en = "Палач",
		es = "Ejecución",
		fr = "Tueur",
		ja = "殺し屋",
		ko = "킬러",
		pl = "Zabójca",
		ptBR = "Matador",
		zhCN = "杀人魔"
	},
	achievement_description_kills_1000 = {
		de = "Töte 1.000 Gegner in einem Lauf.",
		en = "Убейте 1000 врагов за один забег.",
		es = "Mata a 1000 enemigos en una partida.",
		fr = "Tuer 1000 ennemis en une partie.",
		ja = "1回のランで敵を1,000体倒す。 ",
		ko = "한 회차에서 1,000명의 적을 처치했다",
		pl = "Zabij 1000 wrogów w jednym podejściu.",
		ptBR = "Mate 1,000 inimigos em uma partida.",
		zhCN = "在一局游戏内击杀1000个敌人。 "
	},
	achievement_title_kills_2000 = {
		de = "Schlächter",
		en = "Истребитель",
		es = "Asesino",
		fr = "Exécuteur",
		ja = "殺人鬼",
		ko = "슬레이어",
		pl = "Rzeźnik",
		ptBR = "Carrasco",
		zhCN = "屠杀者"
	},
	achievement_description_kills_2000 = {
		de = "Töte 2.000 Gegner in einem Lauf.",
		en = "Убейте 2000 врагов за один забег.",
		es = "Mata a 2000 enemigos en una partida.",
		fr = "Tuer 2000 ennemis en une partie.",
		ja = "1回のランで敵を2,000体倒す。 ",
		ko = "한 회차에서 2,000명의 적을 처치했다",
		pl = "Zabij 2000 wrogów w jednym podejściu.",
		ptBR = "Mate 2,000 inimigos em uma partida.",
		zhCN = "在一局游戏内击杀2000个敌人。 "
	},
	achievement_title_kills_3000 = {
		de = "Personifizierter Tod",
		en = "Воплощенная смерть",
		es = "Encarnación de la muerte",
		fr = "La Mort incarnée",
		ja = "死の化身",
		ko = "사신",
		pl = "Uosobienie śmierci",
		ptBR = "Morte Encarnada",
		zhCN = "死神化身"
	},
	achievement_description_kills_3000 = {
		de = "Töte 3.000 Gegner in einem Lauf.",
		en = "Убейте 3000 врагов за один забег.",
		es = "Mata a 3000 enemigos en una partida.",
		fr = "Tuer 3000 ennemis en une partie.",
		ja = "1回のランで敵を3,000体倒す。 ",
		ko = "한 회차에서 3,000명의 적을 처치했다",
		pl = "Zabij 3000 wrogów w jednym podejściu.",
		ptBR = "Mate 3,000 inimigos em uma partida.",
		zhCN = "在一局游戏内击杀3000个敌人。 "
	},
	achievement_title_boss_dungeon = {
		de = "Fleischgauner",
		en = "Плотекрой",
		es = "Trabajo carnoso",
		fr = "Greffeur de chair",
		ja = "肉体を継ぐ者",
		ko = "살점 접붙이",
		pl = "Cielesna kartoga",
		ptBR = "Enxertador de Carne",
		zhCN = "血肉缝合师"
	},
	achievement_description_boss_dungeon = {
		de = "Besiege den Katakomben-Boss.",
		en = "Победите босса Катакомб.",
		es = "Derrota al jefe de las catacumbas.",
		fr = "Vaincre le boss des Catacombes.",
		ja = "地下墓地のボスを倒す。 ",
		ko = "지하묘지 지역 보스를 물리쳤다.",
		pl = "Pokonaj bossa Katakumb.",
		ptBR = "Derrote o chefe das Catacumbas.",
		zhCN = "击败地下墓穴的首领。 "
	},
	achievement_title_boss_sewer = {
		de = "Läuterer",
		en = "Очищатель",
		es = "Limpieza",
		fr = "Purificateur",
		ja = "浄化者",
		ko = "청소부",
		pl = "Sprzątacz",
		ptBR = "Purificador",
		zhCN = "净化者"
	},
	achievement_description_boss_sewer = {
		de = "Besiege den Kanalisation-Boss.",
		en = "Победите босса Канализации.",
		es = "Derrota al jefe de las alcantarillas.",
		fr = "Vaincre le boss des Égouts.",
		ja = "下水道のボスを倒す。 ",
		ko = "하수도 지역 보스를 물리쳤다.",
		pl = "Pokonaj bossa Kanałów.",
		ptBR = "Derrote o chefe dos Esgotos.",
		zhCN = "击败下水道的首领。 "
	},
	achievement_title_boss_cemetery = {
		de = "Exorzist",
		en = "Экзорцист",
		es = "Exorcismo",
		fr = "Exorciste",
		ja = "悪魔払い",
		ko = "엑소시스트",
		pl = "Egzorcysta",
		ptBR = "Exorcista",
		zhCN = "驱魔人"
	},
	achievement_description_boss_cemetery = {
		de = "Besiege den Friedhof-Boss.",
		en = "Победите босса Кладбища.",
		es = "Derrota al jefe del cementerio.",
		fr = "Vaincre le boss du Cimetière.",
		ja = "墓地のボスを倒す。 ",
		ko = "묘지 지역 보스를 물리쳤다.",
		pl = "Pokonaj bossa Cmentarza.",
		ptBR = "Derrote o chefe do Cemitério.",
		zhCN = "击败墓地的首领。 "
	},
	achievement_title_boss_arena = {
		de = "Champion",
		en = "Чемпион",
		es = "Campeón",
		fr = "Champion",
		ja = "覇者",
		ko = "챔피언",
		pl = "Czempion",
		ptBR = "Campeão",
		zhCN = "冠军"
	},
	achievement_description_boss_arena = {
		de = "Besiege die Champions in der Arena.",
		en = "Победите Чемпионов на Арене.",
		es = "Derrota a los campeones de la arena.",
		fr = "Vaincre les Champions dans l’Arène.",
		ja = "闘技場で覇者を倒す。 ",
		ko = "투기장의 챔피언을 물리쳤다.",
		pl = "Pokonaj czempionów na arenie.",
		ptBR = "Derrote os Campeões na Arena.",
		zhCN = "击败竞技场的所有斗士。 "
	},
	achievement_title_timber = {
		de = "Baum fällt!",
		en = "Берегись!",
		es = "¡Leña!",
		fr = "Ça va couper !",
		ja = "倒れろ！ ",
		ko = "나무 넘어가유!",
		pl = "Uwaga, drzewo leci!",
		ptBR = "Madeeeeira!",
		zhCN = "倒下！ "
	},
	achievement_description_timber = {
		de = "Rekrutiere einen Häcksler der höchsten Stufe.",
		en = "Наймите Рубаку высшего ранга.",
		es = "Recluta a 1 cortador de mayor rango.",
		fr = "Recruter un Hallebardier de niveau maximal.",
		ja = "最大ティアの裁断者を雇用する。 ",
		ko = "탑 티어 초퍼를 고용했다.",
		pl = "Zrekrutuj Rębacza najwyższego poziomu.",
		ptBR = "Recrute um Cortador de alto nível.",
		zhCN = "招募1个顶级砍刀手。 "
	},
	achievement_title_nimble = {
		de = "Gewandt",
		en = "Проворный",
		es = "Destreza",
		fr = "Agile",
		ja = "敏速",
		ko = "민첩",
		pl = "Zwinny",
		ptBR = "Ágil",
		zhCN = "敏捷"
	},
	achievement_description_nimble = {
		de = "Habe mindestens +20% Angriffsrate-Multiplikator.",
		en = "Достигните как минимум 20% к скорости атаки.",
		es = "Ten al menos un 20 % de multiplicador de frecuencia de ataque.",
		fr = "Avoir un multiplicateur de vitesse d’attaque supérieur ou égal à +20 %.",
		ja = "攻撃速度倍率を20%以上にする。 ",
		ko = "최소 20%의 공격 속도 배율을 달성했다.",
		pl = "Miej mnożnik prędkości ataku wynoszący co najmniej 20%.",
		ptBR = "Tenha pelo menos 20% de multiplicador de frequência de ataque.",
		zhCN = "攻击速度加成至少达到20%。 "
	},
	achievement_title_archer_kills = {
		de = "Pfeilregen",
		en = "Ливень стрел",
		es = "Lluvia de flechas",
		fr = "Pluie de flèches",
		ja = "矢の雨",
		ko = "화살비",
		pl = "Grad strzał",
		ptBR = "Chuva de Flechas",
		zhCN = "箭如雨发"
	},
	achievement_description_archer_kills = {
		de = "Erziele 50 Kills mit Bogenschützen.",
		en = "Совершите 50 убийств Лучниками.",
		es = "Consigue 50 asesinatos con arqueros.",
		fr = "Réaliser 50 éliminations avec des Archers.",
		ja = "弓術士で50回キルする。 ",
		ko = "궁수로 50마리의 적을 처치했다.",
		pl = "Zabij 50 wrogów łucznikami.",
		ptBR = "Consiga 50 abates com Arqueiros.",
		zhCN = "用弓兵击杀50个敌人。 "
	},
	achievement_title_legendary_items = {
		de = "Beflügelt",
		en = "Озаренный",
		es = "Inspiración",
		fr = "Inspiré",
		ja = "ひらめき",
		ko = "고무",
		pl = "Zainspirowany",
		ptBR = "Inspirado",
		zhCN = "鼓舞"
	},
	achievement_description_legendary_items = {
		de = "Erhalte 3 legendäre Gegenstände.",
		en = "Получите 3 легендарных предмета.",
		es = "Obtén 3 objetos legendarios.",
		fr = "Obtenir 3 objets légendaires.",
		ja = "レジェンダリーアイテムを3つ獲得する。 ",
		ko = "전설 등급 아이템을 3개 획득했다.",
		pl = "Zdobądź 3 legendarne przedmioty.",
		ptBR = "Obtenha 3 itens Lendários.",
		zhCN = "获得3个传奇物品。 "
	},
	achievement_title_crit_kill = {
		de = "Kritischer Erfolg",
		en = "Чистая двадцатка",
		es = "20 natural",
		fr = "20 naturel",
		ja = "ナチュラル20",
		ko = "Nat 20",
		pl = "Nat 20",
		ptBR = "20 Natural",
		zhCN = "大成功"
	},
	achievement_description_crit_kill = {
		de = "Töte einen Gegner mit einem Kritischen Treffer.",
		en = "Убейте врага критическим ударом.",
		es = "Mata a un enemigo con un golpe crítico.",
		fr = "Tuer un ennemi avec un coup critique.",
		ja = "クリティカルヒットで敵を倒す。 ",
		ko = "치명타로 적을 처치했다.",
		pl = "Zabij wroga trafieniem krytycznym.",
		ptBR = "Mate um inimigo com um acerto crítico.",
		zhCN = "用1次暴击击杀1个敌人。 "
	},
	achievement_title_deadeye = {
		de = "Zielwasser",
		en = "Верный глаз",
		es = "Diana",
		fr = "Œil de lynx",
		ja = "射撃の名手",
		ko = "데드아이",
		pl = "Sokole oko",
		ptBR = "Olhos de Águia",
		zhCN = "百步穿杨"
	},
	achievement_description_deadeye = {
		de = "Rekrutiere einen Scharfschützen der höchsten Stufe.",
		en = "Наймите Меткого стрелка высшего ранга.",
		es = "Recluta a 1 francotirador de mayor rango.",
		fr = "Recruter un Tireur d’élite de niveau maximal.",
		ja = "最大ティアの狙撃兵を雇用する。 ",
		ko = "탑 티어 저격수를 고용했다.",
		pl = "Zrekrutuj strzelca wyborowego najwyższego poziomu.",
		ptBR = "Recrute um Atirador de Elite de alto nível.",
		zhCN = "招募1个顶级神射手。 "
	},
	achievement_title_haunted = {
		de = "Heimgesucht",
		en = "Одержимый",
		es = "Maldición",
		fr = "Hanté",
		ja = "呪われし者",
		ko = "빙의",
		pl = "Nawiedzony",
		ptBR = "Assombrado",
		zhCN = "鬼气森森"
	},
	achievement_description_haunted = {
		de = "Rekrutiere drei verschiedene Tyrannen-Einheiten der höchsten Stufe.",
		en = "Наймите три разных отряда Палачей высшего ранга.",
		es = "Recluta a 3 unidades asesinas distintas de mayor rango.",
		fr = "Recruter trois unités de type Exécuteur de niveau maximal différentes.",
		ja = "異なる最大ティアの惨殺者ユニットを3体雇用する。 ",
		ko = "3명의 각기 다른 탑 티어 슬레이어 유닛을 고용했다.",
		pl = "Zrekrutuj trzy różne jednostki z tagiem zabójca najwyższego poziomu.",
		ptBR = "Recrute três unidades de Carrasco diferentes de alto nível.",
		zhCN = "招募3种不同的顶级屠杀者单位。 "
	},
	achievement_title_stand_still_60 = {
		de = "Gefasst",
		en = "Невозмутимый",
		es = "Imperturbable",
		fr = "Impassible",
		ja = "不動",
		ko = "침착함",
		pl = "Niewzruszony",
		ptBR = "Inabalável",
		zhCN = "不动如山"
	},
	achievement_description_stand_still_60 = {
		de = "Stehe 60 Sekunden still.",
		en = "Стойте неподвижно 60 секунд.",
		es = "Quédate inmóvil durante 60 segundos.",
		fr = "Rester immobile pendant 60 secondes.",
		ja = "60秒間動かない。 ",
		ko = "60초동안 가만히 서있었다.",
		pl = "Stój nieruchomo przez 60 sekund.",
		ptBR = "Fique parado por 60 segundos.",
		zhCN = "原地不动60秒。 "
	},
	achievement_title_burn_kills = {
		de = "Asche zu Asche",
		en = "Прах к праху",
		es = "Polvo al polvo",
		fr = "Des cendres aux cendres",
		ja = "灰は灰に",
		ko = "잿더미에서 잿더미로",
		pl = "W proch się obrócisz",
		ptBR = "Das Cinzas ao Pó",
		zhCN = "尘归尘， 土归土"
	},
	achievement_description_burn_kills = {
		de = "Töte 1.000 Gegner mit Verbrennung.",
		en = "Убейте 1000 врагов Горением.",
		es = "Mata a 1000 enemigos con quemadura.",
		fr = "Tuer 1000 ennemis avec Brûlure.",
		ja = "火傷で敵を1,000体倒す。 ",
		ko = "화상 대미지로 적 1,000마리를 처치했다.",
		pl = "Zabij 1000 wrogów oparzeniem.",
		ptBR = "Mate 1,000 inimigos com Queimação.",
		zhCN = "用烧伤状态击杀1000个敌人。 "
	},
	achievement_title_plague_kills = {
		de = "Pockenmagus",
		en = "Маг мора",
		es = "Magia de plaga",
		fr = "Magus putrefactus",
		ja = "病の魔術師",
		ko = "폭스 마구스",
		pl = "Mag plagi",
		ptBR = "Mago da Pestilência",
		zhCN = "病魔"
	},
	achievement_description_plague_kills = {
		de = "Töte 1.000 Gegner mit Seuche.",
		en = "Убейте 1000 врагов Чумой.",
		es = "Mata a 1000 enemigos con plaga.",
		fr = "Tuer 1000 ennemis avec Peste.",
		ja = "疫病で敵を1,000体倒す。 ",
		ko = "전염병 대미지로 적 1,000마리를 처치했다.",
		pl = "Zabij 1000 wrogów zarazą.",
		ptBR = "Mate 1,000 inimigos com Praga.",
		zhCN = "用瘟疫状态击杀1000个敌人。 "
	},
	achievement_title_rot_kills = {
		de = "Natürliche Ordnung",
		en = "Естественный порядок",
		es = "Orden natural",
		fr = "Ordre naturel",
		ja = "自然の摂理",
		ko = "자연의 질서",
		pl = "Naturalny porządek",
		ptBR = "Ordem Natural",
		zhCN = "生死有命"
	},
	achievement_description_rot_kills = {
		de = "Töte 1.000 Gegner mit Fäulnis.",
		en = "Убейте 1000 врагов Гнилью.",
		es = "Mata a 1000 enemigos con podredumbre.",
		fr = "Tuer 1000 ennemis avec Putréfaction.",
		ja = "腐敗で敵を1,000体倒す。 ",
		ko = "부패 대미지로 적 1,000마리를 처치했다.",
		pl = "Zabij 1000 wrogów rozkładem.",
		ptBR = "Mate 1,000 inimigos com Putrefação.",
		zhCN = "用腐烂状态击杀1000个敌人。 "
	},
	achievement_title_freeze_many = {
		de = "Absoluter Nullpunkt",
		en = "Абсолютный ноль",
		es = "Bajo cero",
		fr = "Zéro absolu",
		ja = "絶対零度",
		ko = "앱솔루트 제로",
		pl = "Zero absolutne",
		ptBR = "Zero Absoluto",
		zhCN = "绝对零度"
	},
	achievement_description_freeze_many = {
		de = "Friere 273 Gegner ein.",
		en = "Заморозьте 273 врага.",
		es = "Congela a 273 enemigos.",
		fr = "Geler 273 ennemis.",
		ja = "273体の敵を凍らせる。 ",
		ko = "적 273마리를 얼렸다.",
		pl = "Zamróź 273 wrogów.",
		ptBR = "Congele 273 inimigos.",
		zhCN = "让273个敌人陷入霜冻状态。 "
	},
	achievement_title_many_zombies = {
		de = "Fädenzieher",
		en = "Кукловод",
		es = "Marionetista",
		fr = "Marionnettiste",
		ja = "操り人形師",
		ko = "퍼펫 주인님",
		pl = "Mistrz marionetek",
		ptBR = "Mestre das Marionetes",
		zhCN = "傀儡大师"
	},
	achievement_description_many_zombies = {
		de = "Wandle 1.000 Gegner in verbündete Zombies um.",
		en = "Обратите 1000 врагов в союзных зомби.",
		es = "Convierte a 1000 enemigos en zombis aliados.",
		fr = "Convertir 1000 ennemis en zombies alliés.",
		ja = "1,000体の敵を味方のゾンビに変える。 ",
		ko = "적 1,000마리를 아군 좀비로 전환시켰다.",
		pl = "Zamień 1000 wrogów w przyjazne zombie.",
		ptBR = "Converta 1,000 inimigos em zumbis aliados.",
		zhCN = "将1000个敌人转化为友方僵尸。 "
	},
	achievement_title_many_oaths = {
		de = "Unständig",
		en = "Непостоянный",
		es = "Volubilidad",
		fr = "Polyvalent",
		ja = "気まぐれ",
		ko = "변덕쟁이",
		pl = "Zmienność",
		ptBR = "Instável",
		zhCN = "反复无常"
	},
	achievement_description_many_oaths = {
		de = "Erlange 5 Eide in einem Lauf.",
		en = "Получите 5 Клятв за один забег.",
		es = "Obtén 5 juramentos en una partida.",
		fr = "Obtenir 5 serments en une partie.",
		ja = "1回のランで誓いを5つ獲得する。 ",
		ko = "한 회차에서 5개의 맹세를 맺었다.",
		pl = "Zdobądź 5 Przysiąg w jednym podejściu.",
		ptBR = "Adquira 5 juramentos em uma partida.",
		zhCN = "在一局游戏内获得5个誓言。 "
	},
	achievement_title_boss_cathedral_of_flesh = {
		de = "Demi-Lich",
		en = "Полулич",
		es = "Semiliche",
		fr = "Demi-liche",
		ja = "デミリッチ",
		ko = "데미리치",
		pl = "Półlicz",
		ptBR = "Demilich",
		zhCN = "半巫妖"
	},
	achievement_description_boss_cathedral_of_flesh = {
		de = "Besiege deinen Leib.",
		en = "Победите собственное тело.",
		es = "Derrota a tu cuerpo.",
		fr = "Vaincre votre corps.",
		ja = "自分の体を倒す。 ",
		ko = "자신과의 싸움에서 승리했다.",
		pl = "Pokonaj swoje ciało.",
		ptBR = "Derrote o seu corpo.",
		zhCN = "击败你的肉身。 "
	},
	achievement_title_enter_goat_cult = {
		de = "Ziegenmann",
		en = "Козлоногий",
		es = "Hombre cabra",
		fr = "Homme-bouc",
		ja = "ゴートマン",
		ko = "염소교 신도",
		pl = "Kozioł",
		ptBR = "Homem-Cabra",
		zhCN = "羊人"
	},
	achievement_description_enter_goat_cult = {
		de = "Betrete den Kult der Geschundenen Ziege",
		en = "Войдите в Культ Освежеванной Козы.",
		es = "Forma parte de la secta de la cabra desollada.",
		fr = "Accéder au Culte de la Chèvre écorchée.",
		ja = "皮を剥がれた山羊の教団に入る。 ",
		ko = "박피 염소 교단에 진입했다.",
		pl = "Wkrocz do Wyznawców Oskórowanej Kozy.",
		ptBR = "Entre no Culto da Cabra Esfolada",
		zhCN = "加入剥皮山羊异教团。 "
	},
	achievement_title_enter_vault = {
		de = "Einbrecher",
		en = "Взломщик",
		es = "Robo",
		fr = "Voleur",
		ja = "強盗",
		ko = "절도범",
		pl = "Włamywacz",
		ptBR = "Invasor",
		zhCN = "强盗"
	},
	achievement_description_enter_vault = {
		de = "Betrete die Schatzkammer",
		en = "Войдите в Сокровищницу.",
		es = "Entra en la cámara del tesoro.",
		fr = "Entrer dans la Chambre au trésor.",
		ja = "宝物庫に入る。 ",
		ko = "보물 창고에 진입했다.",
		pl = "Wejdź do Skarbca.",
		ptBR = "Entre na Câmara do Tesouro.",
		zhCN = "进入宝库。 "
	},
	achievement_title_lucky = {
		de = "Glücklich",
		en = "Счастливец",
		es = "Fortuna",
		fr = "Chanceux",
		ja = "幸運",
		ko = "행운",
		pl = "Szczęściarz",
		ptBR = "Sorte",
		zhCN = "幸运儿"
	},
	achievement_description_lucky = {
		de = "Erhalte 10 Glück.",
		en = "Получите 10 Удачи.",
		es = "Consigue 10 de suerte.",
		fr = "Obtenir 10 pts de Chance.",
		ja = "幸運を10獲得する。 ",
		ko = "행운 10을 달성했다.",
		pl = "Zdobądź 10 pkt szczęścia.",
		ptBR = "Obtenha 10 de Sorte.",
		zhCN = "获得10点运气。 "
	},
	achievement_title_dungeon_crawler = {
		de = "Dungeon-Spazierer",
		en = "Покоритель подземелий",
		es = "Exploración de mazmorras",
		fr = "Explorateur de donjon",
		ja = "ダンジョンクローラー",
		ko = "던전 크롤러",
		pl = "Odkrywca lochów",
		ptBR = "Explorador de Calabouços",
		zhCN = "地牢探索者"
	},
	achievement_description_dungeon_crawler = {
		de = "Gewinne einen Lauf im Erkundungsmodus.",
		en = "Победите в забеге в режиме Исследователя.",
		es = "Gana una partida en el modo de exploración.",
		fr = "Remporter une partie en mode Exploration.",
		ja = "探索モードでランをクリアする。 ",
		ko = "탐험 모드 플레이에서 승리했다.",
		pl = "Wygraj rozgrywkę w trybie odkrywcy.",
		ptBR = "Vença uma partida no Modo de Exploração.",
		zhCN = "在探索模式赢得一局游戏。 "
	},
	achievement_title_chosen_one = {
		de = "Auserwählt",
		en = "Избранник",
		es = "El elegido",
		fr = "L’Élu",
		ja = "選ばれし者",
		ko = "선택받은 자",
		pl = "Wybraniec",
		ptBR = "O Escolhido",
		zhCN = "天选之人"
	},
	achievement_description_chosen_one = {
		de = "Gewinne einen Lauf mit nur einem Einheitentyp (ab Ebene 3).",
		en = "Победите в забеге, используя только один тип бойцов, начиная с 3-го уровня.",
		es = "Gana una partida usando solo un tipo de unidad (desde la planta 3 en adelante).",
		fr = "Remporter une partie en n’utilisant qu’un seul type d’unité (à partir de l’étage 3).",
		ja = "1種類のユニットでランをクリアする（3フロア目以降）。 ",
		ko = "한가지 유형의 유닛만 사용해 회차를 완료했다 (최소 3층 이상)",
		pl = "Wygraj rozgrywkę, używając jednostek tylko jednego typu (licząc od 3. piętra).",
		ptBR = "Vença uma partida usando apenas um tipo de unidade (a partir do 3° andar).",
		zhCN = "从第3层开始， 只用一个类型的单位， 赢得一局游戏。 "
	},
	achievement_title_win_run_fast = {
		de = "Eilige Tote rosten nicht",
		en = "Мертвые спешат",
		es = "Visto y no visto",
		fr = "Les morts voyagent vite",
		ja = "死者は速く旅する",
		ko = "망자들은 빠르게 달린다",
		pl = "Umarli kroczą prędko",
		ptBR = "Os Mortos Viajam Rápido",
		zhCN = "神出鬼没"
	},
	achievement_description_win_run_fast = {
		de = "Gewinne einen Lauf in unter 10 Minuten.",
		en = "Победите в забеге менее чем за 10 минут.",
		es = "Gana una partida en menos de 10 minutos.",
		fr = "Remporter une partie en moins de 10 minutes.",
		ja = "10分未満でランをクリアする。 ",
		ko = "10분 이내에 회차를 완료했다.",
		pl = "Wygraj rozgrywkę w mniej niż 10 minut.",
		ptBR = "Vença uma partida em menos de 10 minutos.",
		zhCN = "在10分钟内赢得一局游戏。 "
	},
	achievement_title_win_run_few_deaths = {
		de = "Unsterblich",
		en = "Бессмертный",
		es = "Inmortalidad",
		fr = "Immortel",
		ja = "不死",
		ko = "불멸",
		pl = "Nieśmiertelni",
		ptBR = "Imortal",
		zhCN = "长生不死"
	},
	achievement_description_win_run_few_deaths = {
		de = "Gewinne einen Lauf mit weniger als 50 toten Truppen.",
		en = "Победите в забеге, потеряв менее 50 бойцов отряда.",
		es = "Gana una partida con menos de 50 muertes en tu pelotón.",
		fr = "Remporter une partie avec moins de 50 morts au sein de l’escouade.",
		ja = "部隊の死を50回未満に抑えてランをクリアする。 ",
		ko = "분대 사망자 수 50명 미만으로 회차를 완료했다.",
		pl = "Wygraj rozgrywkę, mając mniej niż 50 śmierci w oddziale.",
		ptBR = "Vença uma partida com menos de 50 mortes na equipe.",
		zhCN = "在战队死亡次数小于50次的前提下， 赢得一局游戏。 "
	},
	achievement_title_top_tier_squad_shop = {
		de = "Investor",
		en = "Инвестор",
		es = "Inversión",
		fr = "Investisseur",
		ja = "投資家",
		ko = "투자자",
		pl = "Inwestor",
		ptBR = "Investidor",
		zhCN = "投资者"
	},
	achievement_description_top_tier_squad_shop = {
		de = "Erreiche den ultimativen Rekrutierungsrang.",
		en = "Достигните высшего ранга вербовки.",
		es = "Llega al mayor rango de reclutamiento.",
		fr = "Atteindre le rang de recrutement maximal.",
		ja = "最高の雇用ランクに到達する。 ",
		ko = "최고 고용 랭크를 달성했다.",
		pl = "Osiągnij najwyższy poziom rekrutacji.",
		ptBR = "Alcance o nível máximo de recrutamento.",
		zhCN = "将招募兵种升至顶级。 "
	},
	achievement_title_complete_cemetery_arcane = {
		de = "Beschwörungsritual",
		en = "Ритуал призыва",
		es = "Ritual de invocación",
		fr = "Rituel d’invocation",
		ja = "召喚の儀式",
		ko = "소환 의식",
		pl = "Rytuał przyzywania",
		ptBR = "Ritual de Invocação",
		zhCN = "召唤仪式"
	},
	achievement_description_complete_cemetery_arcane = {
		de = "Schließe den Friedhof mit drei verschiedenen Arkanen-Einheiten ab.",
		en = "Пройдите Кладбище тремя разными арканными отрядами.",
		es = "Completa el cementerio con 3 unidades de arcano diferentes.",
		fr = "Terminer le Cimetière avec trois unités de type Arcanes différentes.",
		ja = "異なる神秘ユニット3体で墓地をクリアする。 ",
		ko = "각기 다른 3가지 아케인 유닛으로 묘지를 완주했다.",
		pl = "Ukończ Cmentarz, mając trzy różne jednostki tajemne.",
		ptBR = "Complete o Cemitério com três unidades Arcanas diferentes.",
		zhCN = "用3种不同的秘法单位打通墓地。 "
	},
	achievement_title_cursed = {
		de = "Verflucht",
		en = "Проклятый",
		es = "Maldición",
		fr = "Maudit",
		ja = "呪いの産物",
		ko = "저주",
		pl = "Przeklęty",
		ptBR = "Amaldiçoado",
		zhCN = "受诅之人"
	},
	achievement_description_cursed = {
		de = "Gewinne einen Lauf, bei dem alle Flüche ausgewählt wurden.",
		en = "Победите в забеге, выбрав все Проклятия.",
		es = "Gana una partida con todas las maldiciones seleccionadas.",
		fr = "Remporter une partie en sélectionnant toutes les malédictions.",
		ja = "すべての呪いを選択してランをクリアする。 ",
		ko = "모든 저주를 선택한 상태로 회차를 완료했다.",
		pl = "Wygraj podejście, mając wybrane wszystkie klątwy.",
		ptBR = "Vença uma partida com todas as Maldições selecionadas.",
		zhCN = "选择所有诅咒， 并赢得一局游戏。 "
	},
	achievement_title_hexed = {
		de = "Verhext",
		en = "Проклятием отмеченный",
		es = "Mal de ojo",
		fr = "Hanté par les malédictions",
		ja = "究極の呪い",
		ko = "저주",
		pl = "Obłożony klątwą",
		ptBR = "Enfeitiçado",
		zhCN = "万劫不复"
	},
	achievement_description_hexed = {
		de = "Gewinne einen Lauf in dem du alle Flüche auswählst und keine Riten annimmst.",
		en = "Победите в забеге, выбрав все Проклятия и не приняв ни одного Ритуала.",
		es = "Gana una partida con todas las maldiciones seleccionadas y ningún rito aceptado.",
		fr = "Remporter une partie en sélectionnant toutes les malédictions et en n’acceptant aucun rite.",
		ja = "すべての呪いを選択し、 儀式を一切受け入れずにランをクリアする。 ",
		ko = "모든 저주를 선택하고, 의식은 하나도 선택하지 않은 상태로 회차를 완료했다.",
		pl = "Wygraj podejście, mając wybrane wszystkie klątwy i żadnych obrzędów.",
		ptBR = "Vença uma partida com todas as Maldições e sem aceitar Rito algum.",
		zhCN = "选择所有诅咒且不接受任何仪式， 并赢得一局游戏。 "
	},
	achievement_title_powerful_melee = {
		de = "Faustkämpfer",
		en = "Кулачный боец",
		es = "Púgil",
		fr = "Pugiliste",
		ja = "拳闘士",
		ko = "권사",
		pl = "Pięściarz",
		ptBR = "Pugilista",
		zhCN = "拳斗士"
	},
	achievement_description_powerful_melee = {
		de = "Erlange den Eid des Faustkämpfers.",
		en = "Получите Клятву Кулачного бойца.",
		es = "Obtén el juramento del púgil.",
		fr = "Obtenir le Serment du Pugiliste.",
		ja = "拳闘士の誓いを獲得する。 ",
		ko = "권투사의 맹세를 획득했다.",
		pl = "Zdobądź Przysięgę Pięściarza.",
		ptBR = "Obtenha o Juramento do Pugilista.",
		zhCN = "获得拳斗士之誓。 "
	},
	achievement_title_powerful_ranged = {
		de = "Schütze",
		en = "Стрелок",
		es = "Tirador",
		fr = "Tireur d’élite",
		ja = "射手",
		ko = "명사수",
		pl = "Strzelec Wyborowy",
		ptBR = "Atirador",
		zhCN = "神射手"
	},
	achievement_description_powerful_ranged = {
		de = "Erlange den Eid des Schützen.",
		en = "Получите Клятву Стрелка.",
		es = "Obtén el juramento del tirador.",
		fr = "Obtenir le Serment du Tireur d’élite.",
		ja = "射手の誓いを獲得する。 ",
		ko = "명사수의 맹세를 획득했다.",
		pl = "Zdobądź Przysięgę Strzelca Wyborowego.",
		ptBR = "Obtenha o Juramento do Atirador.",
		zhCN = "获得神射手之誓。 "
	},
	achievement_title_powerful_magic = {
		de = "Beschwörer",
		en = "Призыватель",
		es = "Invocador",
		fr = "Invocateur",
		ja = "召喚士",
		ko = "소환사",
		pl = "Wzywający",
		ptBR = "Invocador",
		zhCN = "召唤师"
	},
	achievement_description_powerful_magic = {
		de = "Erlange den Eid des Beschwörers.",
		en = "Получите Клятву Призывателя.",
		es = "Obtén el juramento del invocador.",
		fr = "Obtenir le Serment de l’Invocateur.",
		ja = "召喚士の誓いを獲得する。 ",
		ko = "소환사의 맹세를 획득했다.",
		pl = "Zdobądź Przysięgę Wzywającego.",
		ptBR = "Obtenha o Juramento do Invocador.",
		zhCN = "获得召唤师之誓。 "
	},
	achievement_title_win_endless = {
		de = "Dimensionaler Reisender",
		en = "Путник измерений",
		es = "Viajante dimensional",
		fr = "Voyageur interdimensionnel",
		ja = "次元の旅人",
		ko = "차원 여행자",
		pl = "Przebywanie wymiarów",
		ptBR = "Viajante Dimensional",
		zhCN = "次元旅者"
	},
	achievement_description_win_endless = {
		de = "Gewinne einen Lauf im Endlosmodus nach mindestens einer Schleife.",
		en = "Победите в забеге в Бесконечном режиме, совершив хотя бы один цикл.",
		es = "Gana una partida en el modo infinito tras continuar en infinito al menos una vez.",
		fr = "Remporter une partie en mode Sans fin après avoir réalisé au moins une boucle.",
		ja = "エンドレスモードで1回以上周回してからランをクリアする。 ",
		ko = "무한 모드에서 1회 이상 루프를 경험한 뒤 회차를 완료했다.",
		pl = "Wygraj rozgrywkę w trybie nieskończonym po zapętleniu się co najmniej raz.",
		ptBR = "Vença uma partida no Modo Infinito após ter reiniciado o ciclo pelo menos uma vez.",
		zhCN = "在无尽模式中至少循环一次后， 赢得一局游戏。 "
	},
	achievement_title_powerful_aoe = {
		de = "Bombenleger",
		en = "Бомбометатель",
		es = "Bombardero",
		fr = "Artificier",
		ja = "災厄",
		ko = "폭파범",
		pl = "Bomba",
		ptBR = "Bombardeiro",
		zhCN = "天灾"
	},
	achievement_description_powerful_aoe = {
		de = "Erlange den Eid der Verheerung.",
		en = "Получите Клятву Катаклизма.",
		es = "Obtén el juramento de cataclismo.",
		fr = "Obtenir le Serment du Cataclysme.",
		ja = "災厄の誓いを獲得する。 ",
		ko = "대재앙의 맹세를 획득했다.",
		pl = "Zdobądź Przysięgę Kataklizmu",
		ptBR = "Obtenha o Juramento do Cataclismo.",
		zhCN = "获得天灾之誓。 "
	},
	achievement_title_tank = {
		de = "Tank",
		en = "Танк",
		es = "Tanque",
		fr = "Tank",
		ja = "タンク",
		ko = "탱크",
		pl = "Byczek",
		ptBR = "Tanque",
		zhCN = "坦克"
	},
	achievement_description_tank = {
		de = "Erlange mehr als 100 % Rüstungsmultiplikator.",
		en = "Превысьте 100% множителя брони.",
		es = "Ten más del 100 % de multiplicador de armadura.",
		fr = "Avoir un multiplicateur d’armure supérieur à 100 %.",
		ja = "アーマー倍率が100%を超える。 ",
		ko = "방어력 배율을 100% 이상으로 올렸다.",
		pl = "Miej mnożnik pancerza wynoszący ponad 100%.",
		ptBR = "Tenha mais de 100% do multiplicador de armadura.",
		zhCN = "护甲加成超过100%。 "
	},
	achievement_title_top_tier_vampire = {
		de = "Sauger",
		en = "Пиявка",
		es = "Sanguijuela",
		fr = "Sangsue",
		ja = "ヒル",
		ko = "리치",
		pl = "Pijawka",
		ptBR = "Sanguessuga",
		zhCN = "水蛭"
	},
	achievement_description_top_tier_vampire = {
		de = "Rekrutiere einen Markgrafen der höchsten Stufe.",
		en = "Наймите Маркграфа высшего ранга.",
		es = "Recluta a 1 margrave de mayor rango.",
		fr = "Recruter un Souille-tombe de niveau maximal.",
		ja = "最大ティアの侯爵を雇用する。 ",
		ko = "탑 티어 후작을 고용했다.",
		pl = "Zrekrutuj Markiza najwyższego poziomu.",
		ptBR = "Recrute o Marquês de maior nível.",
		zhCN = "招募1个顶级侯爵。 "
	},
	character_base = {
		de = "Venultor",
		en = "Венултор",
		es = "Venultor",
		fr = "Venultor",
		ja = "ヴェヌルトール",
		ko = "악의로 가득찬 자,",
		pl = "Venultor",
		ptBR = "Mascate",
		zhCN = "维努托"
	},
	character_subtitle_base = {
		de = "der Boshafte",
		en = "Злобный",
		es = "el Rencoroso",
		fr = "le Rancunier",
		ja = "悪意に満ちた者",
		ko = "베눌토르",
		pl = "Mściwy",
		ptBR = "o Rancoroso",
		zhCN = "怨毒者"
	},
	character_description_base = {
		de = "Verraten und begraben, um in der Erde in seinem Groll zu verfaulen. Kühn, aber waghalsig, spezialisiert auf die Unterstützung von Vorhut <img=unit_icons:tag_vanguard,icon_size/>-Einheiten.",
		en = "Предан и погребен заживо, чтобы тлеть в земле, питая злобу. Дерзок и безрассуден, он искусен в поддержке бойцов Авангарда <img=unit_icons:tag_vanguard,icon_size/>.",
		es = "Lo traicionaron y lo enterraron para que se pudriera con su resentimiento. Es atrevido, pero temerario, y se especializa en apoyar a las unidades de vanguardia <img=unit_icons:tag_vanguard,icon_size/>.",
		fr = "Trahi et enseveli sous terre pour qu’il y pourrisse consumé par son ressentiment. Audacieux mais imprudent, il excelle dans le soutien des unités de type Avant-garde <img=unit_icons:tag_vanguard,icon_size/>.",
		ja = "裏切られ、 地下に埋められて恨みを募らせてきた。 大胆だが無鉄砲で、 先鋒<img=unit_icons:tag_vanguard,icon_size/>ユニットを支援することに長けている。 ",
		ko = "배신당한 채 지하에 묻힌 그는 오래된 분노로 가득 차 있습니다. 용맹하면서도 무모한 베눌토르는 뱅가드 <img=unit_icons:tag_vanguard,icon_size/> 유닛들을 지원하는 데에 특화되어 있습니다.",
		pl = "Zdradzony i pogrzebany, pozostawiony, by toczyła go uraza. Śmiały, lecz lekkomyślny, specjalizuje się we wspieraniu jednostek straży przedniej <img=unit_icons:tag_vanguard,icon_size/>.",
		ptBR = "Foi traído e enterrado vivo para apodrecer em ressentimento. Ousado, mas imprudente, é especialista em apoiar unidades de Vanguarda <img=unit_icons:tag_vanguard,icon_size/>.",
		zhCN = "他遭到背叛并埋葬于地下， 在怨恨中日渐腐烂。 他性格大胆却又鲁莽， 擅长支援先锋 <img=unit_icons:tag_vanguard,icon_size/> 单位。 "
	},
	character_ability_base = {
		de = "Verleiht allen Einheiten in der Nähe Raserei Raserei<img=stack_icons:frenzy,icon_size/>.",
		en = "Наполняет всех ближайших бойцов Яростью <img=stack_icons:frenzy,icon_size/>.",
		es = "Insufla frenesí <img=stack_icons:frenzy,icon_size/> a todas las unidades cercanas.",
		fr = "Applique Frénésie<img=stack_icons:frenzy,icon_size/> à toutes les unités proches.",
		ja = "近くのユニット全員に狂乱<img=stack_icons:frenzy,icon_size/>を与える。 ",
		ko = "주변의 모든 유닛들을 광란 <img=stack_icons:frenzy,icon_size/>으로 물들입니다.",
		pl = "Zadaje pobliskim jednostkom efekt szał <img=stack_icons:frenzy,icon_size/>.",
		ptBR = "Concede Frenesi <img=stack_icons:frenzy,icon_size/> para todas as unidades nas proximidades.",
		zhCN = "为附近所有单位施加狂乱 <img=stack_icons:frenzy,icon_size/> 状态。 "
	},
	character_attack_base = {
		de = "Schleudert einen <color=highlight>Feuerball</color> auf den am nächsten gelegenen Gegner.",
		en = "Швыряет <color=highlight>огненный шар</color> в ближайшего врага.",
		es = "Lanza una <color=highlight>bola de fuego</color> al enemigo más cercano.",
		fr = "Lance une <color=highlight>boule de feu</color> sur l’ennemi le plus proche.",
		ja = "最も近い敵に<color=highlight>火球</color>を投げる。 ",
		ko = "가장 가까이에 있는 적에게 <color=highlight>파이어 볼</color>을 던집니다.",
		pl = "Rzuca <color=highlight>kulą ognia</color> w najbliższego wroga.",
		ptBR = "Lança uma <color=highlight>bola de fogo</color> no inimigo mais próximo.",
		zhCN = "向最近的敌人投掷1颗<color=highlight>火球</color>。 "
	},
	character_low_tier = {
		de = "Die Vielen",
		en = "Множество",
		es = "La Multitud",
		fr = "La Multitude",
		ja = "数多なる者",
		ko = "만물을 이루는 자,",
		pl = "Legion",
		ptBR = "A Multidão",
		zhCN = "大众"
	},
	character_subtitle_low_tier = {
		de = "Wir sind alle",
		en = "Мы - множество",
		es = "somos muchos",
		fr = "Nous sommes légion",
		ja = "我らは無数",
		ko = "매니",
		pl = "nie zliczysz nas",
		ptBR = "nós somos o povo",
		zhCN = "人多势众"
	},
	character_description_low_tier = {
		de = "Verkörperte Horde. Die Vielen können Trupp-Einheiten nicht <color=highlight>aufwerten</color> und fügen ausschließlich niedere Rekruten hinzu. Qualität ist nicht von Nöten, wenn die Quantität überwältigt.",
		en = "Воплощенная орда. Множество не способно <color=highlight>повышать ранг</color> бойцов отряда и вечно пополняет ряды одними лишь жалкими новобранцами. Там, где число сокрушает, качество не имеет значения.",
		es = "Una horda. La Multitud no puede <color=highlight>subir de rango</color> a las unidades del pelotón, así que siempre se añaden unidades de poca monta. Pero no hace falta calidad cuando la cantidad es espeluznante.",
		fr = "Incarnation de la Horde, la Multitude ne peut pas <color=highlight>améliorer</color> les unités d’escouade et génère sans cesse des recrues de niveau inférieur. La qualité n’est pas nécessaire quand la quantité suffit pour tout écraser !",
		ja = "群れの化身。 部隊ユニットを<color=highlight>アップグレード</color>できず、 低ランクの部隊員を追加しつづける。 数が圧倒的なら、 質はいらない。 ",
		ko = "군단이 실체화되었습니다. 매니는 분대 유닛들의 <color=highlight>티어를 상승시키지</color> 못합니다. 계속해서 낮은 티어의 유닛만 고용할 수 있습니다. 머릿수가 압도적이라면 질은 중요하지 않습니다.",
		pl = "Legion nie może <color=highlight>zwiększyć poziomu</color> jednostek oddziału i dodaje wyłącznie słabe jednostki. Jakość nie ma znaczenia, gdy ilość jest przytłaczająca.",
		ptBR = "A Horda incorporada. A Multidão não consegue <color=highlight>subir o nível</color> das unidades da equipe, adicionando recrutas inferiores infinitamente. É dispensada a qualidade quando a quantidade é absoluta.",
		zhCN = "群体的化身。 大众无法<color=highlight>升级</color>战队单位， 只能一直招募低级兵种。 数量压倒性占优时， 质量无关紧要。 "
	},
	character_ability_low_tier = {
		de = "<color=good_green>Erweckt</color> sofort eine Anzahl an Trupp-Einheiten <color=good_green>wieder</color>.",
		en = "Мгновенно <color=good_green>возрождает</color> несколько бойцов отряда.",
		es = "Hace <color=good_green>reaparecer</color> al instante a un montón de unidades de pelotón.",
		fr = "Fait instantanément <color=good_green>réapparaître</color> un certain nombre d’unités d’escouade.",
		ja = "複数の部隊ユニットを即座に<color=good_green>リスポーン</color>させる。 ",
		ko = "다수의 분대 유닛들을 즉시 <color=good_green>부활시킵니다</color>.",
		pl = "Natychmiast <color=good_green>ponownie przywołuje</color> pewną liczbę jednostek oddziału.",
		ptBR = "Faz <color=good_green>renascer</color> instantaneamente várias unidades da equipe.",
		zhCN = "立即<color=good_green>复活</color>若干战队单位。 "
	},
	character_attack_low_tier = {
		de = "Feuert ein schwaches Kugelprojektil ... kann aber Stärke aus seinen Einheiten ziehen – tot oder lebendig.",
		en = "Выпускает слабый сгусток энергии... но умеет высасывать силу из своих бойцов - живых и мертвых.",
		es = "Dispara un proyectil débil, pero es capaz de extraer fuerza de sus unidades (vivas o muertas).",
		fr = "Tire un projectile en forme d’orbe relativement faible, mais peut siphonner la force de ses unités... mortes ou vivantes.",
		ja = "オーブ弾を放つ。 その威力は弱いが、 生死を問わず味方ユニットから力を吸い取ることができる。 ",
		ko = "약한 구체를 발사합니다... 하지만, 생사에 관계없이 유닛들로부터 힘을 뽑아낼 수 있습니다.",
		pl = "Strzela słabym pociskiem… ale potrafi również wysysać siłę ze swoich jednostek – żywych lub martwych.",
		ptBR = "Dispara um projétil de orbe fraco… Mas é capaz de drenar a força de suas unidades - sejam elas mortas ou vivas.",
		zhCN = "投掷1颗弱小无力的能量球……但他们能够从自己的单位中汲取力量， 不论生死。 "
	},
	character_zombie = {
		de = "Adam",
		en = "Адам",
		es = "Adán",
		fr = "Adam",
		ja = "アダム",
		ko = "흉물의 존재,",
		pl = "Adam",
		ptBR = "Adam",
		zhCN = "亚当"
	},
	character_subtitle_zombie = {
		de = "die Abscheulichkeit",
		en = "Мерзость",
		es = "la Abominación",
		fr = "l’Abomination",
		ja = "忌まわしき者",
		ko = "아담",
		pl = "Abominacja",
		ptBR = "a Abominação",
		zhCN = "畸形体"
	},
	character_description_zombie = {
		de = "Halb Knochen, halb Fleisch – abgelehnt von beidem. Einheiten benötigen <color=bad_red>5× länger zum Wiedererwecken</color> und <color=bad_red>Rekrutieren kostet 10 Dukaten <img=HUD:money_icon,icon_size/>mehr</color>, aber zusätzliche Truppen lassen sich auf andere Weise erlangen …",
		en = "Наполовину кость, наполовину плоть - отвергнутый обеими сторонами. Бойцы <color=bad_red>возрождаются в 5 раз дольше</color>, а их найм <color=bad_red>стоит на 10 дукатов <img=HUD:money_icon,icon_size/> дороже</color>, но новые войска можно обрести и иными путями...",
		es = "Mitad hueso y mitad carne, y rechazado por todos. Las unidades tardan <color=bad_red>x5 más en reaparecer</color> y reclutarlas <color=bad_red>cuesta 10 ducados más <img=HUD:money_icon,icon_size/></color>, pero se pueden obtener otras tropas por otros medios...",
		fr = "Mi-ossements, mi-chair, mais rejeté par tous. Les unités mettent <color=bad_red>5× plus de temps à réapparaître</color> et <color=bad_red>coûtent 10 ducats <img=HUD:money_icon,icon_size/> de plus à recruter</color>, mais d’autres moyens permettent d’obtenir des troupes supplémentaires…",
		ja = "骨と肉が半分ずつの、 どちらにも受け入れられない存在。 ユニットの<color=bad_red>リスポーン時間が5倍長くなり</color>、 <color=bad_red>雇用コストが10ダカット<img=HUD:money_icon,icon_size/>増加する</color>が、 別の手段で追加の兵を得られる……",
		ko = "반은 뼈이고, 반은 살점이지만, 어느쪽으로부터도 받아들여지지 못했습니다. 유닛의 부활에 <color=bad_red>5 배의 시간이 걸리고</color> 또, 고용하는데에는 <color=bad_red>10 두카트 <img=HUD:money_icon,icon_size/> 가 추가로 필요합니다 </color>, 하지만, 추가 병력들은 또다른 방법을 통해 획득할 수 있습니다…",
		pl = "Jest trochę z kości, trochę z ciała, jednak żadna strona go nie akceptuje. Jednostki odradzają się <color=bad_red>5× dłużej</color> i <color=bad_red>kosztują o 10 dukatów<img=HUD:money_icon,icon_size/> więcej</color>, gdy je rekrutujesz, ale dodatkowych żołnierzy można zdobyć na inne sposoby...",
		ptBR = "Metade osso, metade carne - sendo rejeitado pelos dois. As unidades levam <color=bad_red>5x a mais de tempo para renascerem</color> e <color=bad_red>custam 10 ducados <img=HUD:money_icon,icon_size/> a mais</color> para serem recrutadas, mas as tropas adicionais podem ser obtidas por outros meios...",
		zhCN = "一半骨头一半肉， 两边不是人。 单位<color=bad_red>复活时间延长5倍</color>， 并且<color=bad_red>招募所需的达卡金币 <img=HUD:money_icon,icon_size/> 增加10倍</color>， 但还能通过其他方式来招募……"
	},
	character_ability_zombie = {
		de = "<color=good_green>Reanimiert</color> gefallene <color=bad_red>Gegner</color> in der Nähe, die <color=good_green>für dich kämpfen</color>.",
		en = "<color=good_green>Поднимает</color> павших поблизости <color=bad_red>врагов</color>, заставляя их <color=good_green>сражаться на вашей стороне</color>.",
		es = "<color=good_green>Reanima</color> a <color=bad_red>enemigos</color> caídos cercanos para que <color=good_green>luchen en tu bando</color>.",
		fr = "<color=good_green>Ranime</color> les <color=bad_red>ennemis</color> tombés à proximité pour qu’ils <color=good_green>se battent à vos côtés</color>.",
		ja = "近くの倒れた<color=bad_red>敵</color>を<color=good_green>再生</color>し、 <color=good_green>味方として戦わせる</color>。 ",
		ko = "주변에 쓰러진 <color=bad_red>적들을</color> <color=good_green>부활시켜</color> <color=good_green>아군의 편으로 만들 수 있습니다</color>.",
		pl = "<color=good_green>Wskrzesza</color> pobliskich poległych <color=bad_red>wrogów</color>, sprawiając, że będą <color=good_green>walczyć po twojej stronie</color>.",
		ptBR = "<color=good_green>Reanima</color> <color=bad_red>inimigos</color> caídos nas proximidades para <color=good_green>lutarem ao seu lado</color>.",
		zhCN = "<color=good_green>征召</color>附近倒下的<color=bad_red>敌人</color>， 使其<color=good_green>为你而战</color>。 "
	},
	character_attack_zombie = {
		de = "Wirft einen <color=rot>übelriechenden Klumpen</color> mit geringer Reichweite, aber hohem Schaden und verursacht bei Treffer <color=rot>Fäulnis</color><img=stack_icons:rot,icon_size/>.",
		en = "Швыряет <color=rot>зловонный сгусток</color> с малой дальностью, но высоким уроном, накладывая при попадании <color=rot>Гниль</color> <img=stack_icons:rot,icon_size/>.",
		es = "Dispara una <color=rot>bola fétida</color> con poco alcance pero mucho daño, que inflige <color=rot>podredumbre</color> <img=stack_icons:rot,icon_size/> al golpear.",
		fr = "Lance une <color=rot>masse fétide</color> à faible portée mais à dégâts importants, infligeant <color=rot>Putréfaction</color><img=stack_icons:rot,icon_size/> à l’impact.",
		ja = "射程は短いが高威力の<color=rot>悪臭の塊</color>を投げ、 命中時に<color=rot>腐敗</color> <img=stack_icons:rot,icon_size/>を与える。 ",
		ko = "사정거리는 짧지만 높은 대미지를 주는 <color=rot>악취 덩어리</color>를 발사해 <color=rot>부패</color> <img=stack_icons:rot,icon_size/> 대미지를 줍니다.",
		pl = "Rzuca <color=rot>cuchnącą grudą</color> o krótkim zasięgu, ale zadającą duże obrażenia, dającą efekt <color=rot>rozkład</color><img=stack_icons:rot,icon_size/> przy trafieniu.",
		ptBR = "Lança um <color=rot>aglomerado fétido</color> de curto alcance, mas com um dano alto, aplicando a <color=rot>Putrefação</color><img=stack_icons:rot,icon_size/> ao atingir.",
		zhCN = "投掷1团射程短、 伤害高的<color=rot>恶臭肉块</color>， 命中时施加<color=rot>腐烂</color> <img=stack_icons:rot,icon_size/> 状态。 "
	},
	character_yorick = {
		de = "Yorick",
		en = "Йорик",
		es = "Yorick",
		fr = "Yorick",
		ja = "ヨリック",
		ko = "영겁의 광대,",
		pl = "Yorick",
		ptBR = "Yorick",
		zhCN = "约里克"
	},
	character_subtitle_yorick = {
		de = "Ewiger Narr",
		en = "Вечный шут",
		es = "el Bufón Eterno",
		fr = "Fou éternel",
		ja = "永遠の道化師",
		ko = "요릭",
		pl = "Wieczny błazen",
		ptBR = "o Bobo da Eternidade",
		zhCN = "永恒的小丑"
	},
	character_description_yorick = {
		de = "Sehnt sich danach, für immer erinnert zu werden. Ideal zum Anführen von Ensemble <img=unit_icons:tag_troupe,icon_size/>-Einheiten.",
		en = "Жаждет, чтобы его имя помнили вечно. Идеально подходит для руководства ансамблем бойцов Труппы <img=unit_icons:tag_troupe,icon_size/>.",
		es = "Ansía ser recordado para siempre. Es perfecto para dirigir un grupo de unidades de tropa <img=unit_icons:tag_troupe,icon_size/>.",
		fr = "Aspire à rester à jamais dans les mémoires. Idéal pour diriger une troupe d’unités de type Piétaille <img=unit_icons:tag_troupe,icon_size/>.",
		ja = "永遠に記憶されることを望む。 劇団員<img=unit_icons:tag_troupe,icon_size/>ユニットの合奏を指揮するのに最適。 ",
		ko = "요릭은 영원토록 기억되길 갈망합니다. 트룹 <img=unit_icons:tag_troupe,icon_size/> 유닛의 앙상블을 이끄는 데에 놀라울 정도로 최적입니다.",
		pl = "Pragnie zostać zapamiętany na zawsze. Idealny przywódca jednostek trupy <img=unit_icons:tag_troupe,icon_size/>.",
		ptBR = "Aspira por ser lembrado para a eternidade. É ideal para liderar um conjunto das unidades de Trupe <img=unit_icons:tag_troupe,icon_size/>.",
		zhCN = "渴望流传千古， 非常适合带领一组剧团 <img=unit_icons:tag_troupe,icon_size/> 单位。 "
	},
	character_ability_yorick = {
		de = "<color=highlight>Zugabe:</color> Lässt Einheiten in der Nähe sofort ihre „Beim Tod“-Effekte auslösen, ohne zu sterben.",
		en = "<color=highlight>Бис:</color> мгновенно заставляет ближайших бойцов сработать эффекты \"при смерти\", не умирая.",
		es = "<color=highlight>Bis:</color> Provoca al instante que las unidades cercanas activen sus efectos de morir, pero sin morir.",
		fr = "<color=highlight>Rappel :</color> déclenche instantanément les effets \"à la mort\" des unités proches sans les tuer.",
		ja = "<color=highlight>アンコール： </color>近くのユニットが、 死亡せずに「死亡時」の効果を即時発動する。 ",
		ko = "<color=highlight>앙코르:</color> 근처의 유닛들이 사망하지 않고도 \"사망\" 효과를 즉시 발동하도록 유도합니다.",
		pl = "<color=highlight>Bis:</color> natychmiast aktywuje efekty pośmiertne pobliskich jednostek, mimo że nie giną one.",
		ptBR = "<color=highlight>Bis:</color> faz com que as unidades nas proximidades realizem instantaneamente os seus efeitos de \"ao morrer\" sem a necessidade de morrer.",
		zhCN = "<color=highlight>返场： </color>使附近的单位立即触发其“死亡时”效果， 而不必死亡。 "
	},
	character_attack_yorick = {
		de = "Wirft eine <color=TROUPE1>Musiknote</color> auf den nächstgelegenen Gegner.",
		en = "Швыряет <color=TROUPE1>музыкальную ноту</color> в ближайшего врага.",
		es = "Lanza una <color=TROUPE1>nota musical</color> al enemigo más cercano.",
		fr = "Lance une <color=TROUPE1>note musicale</color> sur l’ennemi le plus proche.",
		ja = "最も近い敵に<color=TROUPE1>音符</color>を投げる。 ",
		ko = "가장 가까이에 있는 적에게 <color=TROUPE1>음표</color>를 던집니다.",
		pl = "Rzuca <color=TROUPE1>nutę</color> w najbliższego wroga.",
		ptBR = "Lança uma <color=TROUPE1>nota musical</color> no inimigo mais próximo.",
		zhCN = "向最近的敌人投掷1个<color=TROUPE1>音符</color>。 "
	},
	character_tank = {
		de = "Garg",
		en = "Гарг",
		es = "Garg",
		fr = "Garg",
		ja = "ガルガ",
		ko = "구속된 자,",
		pl = "Garg",
		ptBR = "Garg",
		zhCN = "迦尔各"
	},
	character_subtitle_tank = {
		de = "der Gekettete",
		en = "Скованный",
		es = "el Encadenado",
		fr = "l’Enchaîné",
		ja = "鎖につながれし者",
		ko = "가르그",
		pl = "skuty",
		ptBR = "o Acorrentado",
		zhCN = "桎梏者"
	},
	character_description_tank = {
		de = "Angekettet und geknebelt, aber zu mächtig, um gebändigt zu werden. Rekrutiert nur <color=tier3>Champions</color>. Einheiten haben signifikant <color=bad_red>verringerte Werte</color> von Gesundheit, Schaden und Angriffsrate.",
		en = "В наморднике и цепях, но слишком могуч, чтобы его сдержать. Вербует лишь <color=tier3>Чемпионов</color>. Все бойцы получают серьезные <color=bad_red>штрафы</color> к здоровью, урону и скорости атаки.",
		es = "Lleva bozal y cadenas, pero es demasiado poderoso para contenerlo. Solo recluta a <color=tier3>campeones</color>. Las unidades tienen <color=bad_red>desventajas</color> considerables de salud, daño y frecuencia de ataque.",
		fr = "Bâillonné et enchaîné, mais trop puissant pour être maîtrisé ! Ne recrute que des <color=tier3>Champions</color>. Les unités présentent d’importants <color=bad_red>malus</color> aux PV, dégâts et vitesse d’attaque.",
		ja = "口輪をかけられて鎖でつながれているが、 抑えきれないほどの力を持っている。 <color=tier3>覇者</color>のみを雇用する。 ユニットはHP、 ダメージ、 攻撃速度に大幅な<color=bad_red>デバフ</color>を受ける。 ",
		ko = "재갈이 물리고, 사슬로 구속되어 있지만, 너무나 강력해 제어가 불가능합니다. <color=tier3>챔피언</color>만 고용합니다. 유닛은 체력과 공격력, 공격 속도에 영향을 주는 치명적인 <color=bad_red>디버프</color>를 받습니다.",
		pl = "Skuty i w kagańcu, ale zbyt potężny, by go powstrzymać. Rekrutuje wyłącznie <color=tier3>czempionów</color>. Jednostki mają poważne <color=bad_red>osłabienia</color> zdrowia, obrażeń i prędkości ataku.",
		ptBR = "Amordaçado e acorrentado, mas é muito poderoso para ser contido. Só recruta <color=tier3>Campeões</color>. As unidades têm <color=bad_red>efeitos negativos</color> significativos à saúde, dano e a frequência de ataque.",
		zhCN = "由嘴套与枷锁束缚着， 力量依然过于强大， 无法控制。 只招募<color=tier3>斗士</color>。 单位的生命值、 伤害和攻击速度都受到显著<color=bad_red>削弱</color>。 "
	},
	character_ability_tank = {
		de = "Hängt eine Kette an die nächste verbündete Einheit an. <color=highlight>Gekettete</color> Einheiten bleiben in der Nähe und erhalten erhebliche Boni zu Gesundheit, Schaden und Angriffsrate.",
		en = "Сковывает цепью ближайшего союзника. <color=highlight>Скованные</color> бойцы держатся рядом и получают мощные бонусы к здоровью, урону и скорости атаки.",
		es = "Encadena al aliado más cercano. Las unidades con <color=highlight>encadenamiento</color> permanecen cerca y se benefician de ventajas importantes de salud, daño y frecuencia de ataque.",
		fr = "Attache une chaîne à l’unité alliée la plus proche. Les unités <color=highlight>enchaînées</color> restent à proximité et bénéficient d’importants bonus aux PV, dégâts et vitesse d’attaque.",
		ja = "最も近い味方ユニットを鎖で束縛する。 <color=highlight>束縛</color>状態のユニットは近くに留まり、 HP、 ダメージ、 攻撃速度に大幅なバフを受ける。 ",
		ko = "가장 가까이에 있는 아군 유닛을 쇠사슬로 구속시킵니다. <color=highlight>구속</color> 상태의 유닛은 근거리에 머물며, 체력과 공격력 그리고 공격 속도에 대폭 버프를 받게 됩니다.",
		pl = "Zarzuca łańcuch na najbliższą sojuszniczą jednostkę. <color=highlight>Skute</color> jednostki trzymają się blisko siebie i zyskują duże wzmocnienia zdrowia, obrażenia i prędkości ataku.",
		ptBR = "Prende uma corrente na unidade aliada mais próxima. As unidades <color=highlight>Acorrentadas</color> permanecem próximas e se beneficiam de efeitos positivos significativos à saúde, dano e a frequência de ataque.",
		zhCN = "投掷链条， 束缚最近的友方单位。 <color=highlight>束缚</color>单位与迦尔各的距离保持不变， 生命值、 伤害和攻击速度都得到显著增强。 "
	},
	character_attack_tank = {
		de = "Nichts.",
		en = "Нет.",
		es = "Nada.",
		fr = "Aucune.",
		ja = "なし。 ",
		ko = "없음.",
		pl = "Brak.",
		ptBR = "Nenhum.",
		zhCN = "无。 "
	}
}

return lang
