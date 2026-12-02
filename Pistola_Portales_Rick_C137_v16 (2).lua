--!nonstrict
-- ============================================================
-- PISTOLA DE PORTALES DE RICK C-137 (LocalScript / Delta) - solo tú lo ves
-- v16b: * BOLA corregida: ya no es blanca/Neon (SmoothPlastic + color oscuro), la textura va en los 6 lados (un Decal por NormalId),
--        solo sale en paredes reales (no suelo / techo / aire / salida de TP), fade suave y se destruye al cerrar el portal.
-- v16: * PORTAL NUEVO: se quito el portal feo (malla + textura) y ahora se dibuja el portal REAL de "Rick Portal FULL"
--        (remolino verde de 8 poses, apertura con rafaga, membrana que se infla y ondea, cierre por colapso).
--        Todo va embebido en ESTE archivo (nada por separado). Tamano / ancho / alto del portal siguen funcionando.
--      * AGARRE: ahora trae "Tamano de la pistola" y tamano / ancho / alto del portal (arriba de todo).
--        La pistola sale mas grande por defecto (x1.5).
--      * PASOS: al ENTRAR levantas la pata (derecha, luego izquierda) como al subir un escalon y al SALIR asomas una
--        pata, luego la otra y sales, con rebote como la animacion de equipar (R6 y R15). Duraciones en Config.
-- v15: es la PISTOLA DE PORTALES SOLITARIA v14 COMPLETA (menú, modos, Jugadores/TP, Juegos, Agarre, Colocar,
--      Config, panza, salida animada...) pero con el MODELO REAL de Rick: asset 13392984071 ("5-2 v61").
--      * Se descarga con GetObjects (respaldo LoadAssetAsync / InsertService) y se CLONA.
--      * Piezas: Body28 (principal) + emisores Body8 / Body9 / Body10. Se achica a ~1.65 studs y se agarra recta.
--      * Se equipa sola, dispara proyectil verde (clic / toque), máx. 2 portales enlazados, R los cierra.
--      * El portal nace PARADO por defecto (tecla F / botón lo cambia a acostado o volando).
--      * Cruzar un portal te saca por el otro CONSERVANDO LA VELOCIDAD (se gira con el portal).
--      * Todo cliente: sin RemoteEvents.
-- Versión solitaria: este script ES SOLO la pistola de portales (todo lo demás se quitó).
--
--  * Pistola de portales con todas sus funciones: menú (botón MENU), modos
--    Boton 1 / Boton 2, Jugadores (TP), Juegos, Agarre, Colocar y Config.
--  * TELETRANSPORTE A JUGADORES: Menú > Jugadores > TP marca al objetivo y
--    el siguiente portal que crees abre una SALIDA DETRÁS DE ÉL (lejos pero
--    no tanto). Al cruzar apareces a su espalda mirándolo.
--  * TAMAÑO: stepper "Tamaño del portal" en Boton 1, Boton 2 y Config
--    (también cambia los portales que ya están abiertos).
--  * TRASPASO: si metes la mano / la pistola en un portal, sale por el otro
--    (a 2-3 studs del portal, apuntando el cursor hacia él).
--  * MANO: el brazo derecho sigue el cursor en PC (en celular apunta al
--    centro o al último toque).
--  * ANIMACIONES propias (sin assets): apertura con rebote y chispas,
--    cierre girando, pulso al cruzar, la mano se mueve como si disparara (R6 y R15).
--  * Teclas: F cambia el modo de colocar | R cierra todos los portales.
--  * v4: ANIMACIONES DEL PERSONAJE hechas a mano (R6 y R15): sacar la pistola de la cadera con
--    rebote, apuntar con la cabeza y el torso siguiendo, y disparar con retroceso de hombro / codo /
--    muñeca, torso echado atrás, cabeceo y brazo izquierdo de equilibrio.
--  * v3: sin invisibilidad en 1ra persona, cierre por COLAPSO (selector V2 / NUEVO en Config),
--    salidas animadas por orientacion (pared / suelo / cielo, R6 y R15), copias con ropa,
--    portal en el aire sale hacia abajo y animaciones de equipar / disparar con el brazo.
--  * v2: ANCHO y ALTO del portal (Config / Boton 1 / Boton 2), SALIDA ANIMADA
--    (al salir asoma una pata, luego la otra y sales) y botones con los colores del menu.
--
--  * v5: se QUITARON las animaciones propias (brazo / cuerpo v4 y las del portal: apertura, cierre, pulso,
--    salida pata por pata, mano por el otro portal) y se pusieron SOLO las del script original:
--    equipar (la mano gira y el brazo sube y se asienta), disparar (el brazo baja con retroceso y vuelve) y efectos del disparo
--    (chispas, pulso de luz, destello verde, temblor de camara). Brazo: solo R6.
--
--  * v13: SALIDA DE FRENTE. Si los 2 portales estan en la MISMA estructura (la misma pieza o el mismo Model),
--    entras por uno y sales por el otro por el FRENTE, mirando hacia afuera (antes salias por detras del
--    portal, dentro de la pared y mirando al portal). Los portales pasan SIEMPRE, esten donde esten: no hay
--    ningun bloqueo ni aviso. Los portales PARADOS y los del aire (y cualquier otro caso) salen como en tu v12.
--
--  * v14: PORTAL CON PANZA. El portal nace plano y, al acercarte o al entrar, el CENTRO se infla hacia ti
--    como un domo (de tira flaca de lado a panza gorda, como en el juego de referencia).
--    Config en NX (depthFx / belly / lean / depthProximity) y en Menu > Config.
--
-- Si re-ejecutas, se limpia la versión anterior.
-- ============================================================

local Shared = {}

--##########################################################################
-- HELPERS COMPARTIDOS: candado/arrastre de menús + carga segura de animaciones
--##########################################################################
do
	local UIS = game:GetService("UserInputService")
	local KFS = game:GetService("KeyframeSequenceProvider")
	local env = (getgenv and getgenv()) or _G

	if env.HELPERS_LIMPIAR then
		pcall(env.HELPERS_LIMPIAR)
	end

	local conns = {}
	local function con(senal, fn)
		local c = senal:Connect(fn)
		table.insert(conns, c)
		return c
	end

	-- ===================== CANDADO + ARRASTRE =====================
	-- UN solo candado (botón arriba a la derecha de la pantalla):
	--   abierto  -> botones flotantes y menús se pueden mover
	--   cerrado  -> todo queda fijo
	-- UI.agregar(panel) añade al menú una barra superior para arrastrarlo.
	-- El estado vive mientras el script esté activo.
	local UI = { cerrado = false, boton = nil }
	Shared.UI = UI

	function UI.bloqueado()
		return UI.cerrado == true
	end

	local function pintar()
		local btn = UI.boton
		if btn and btn.Parent then
			btn.Text = UI.cerrado and "🔒" or "🔓"
			btn.BackgroundColor3 = UI.cerrado and Color3.fromRGB(150, 40, 50) or Color3.fromRGB(16, 70, 56)
		end
	end

	function UI.alternar()
		UI.cerrado = not UI.cerrado
		pintar()
	end

	local lockGui = nil

	task.spawn(function()
		local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
		local viejo = pg:FindFirstChild("RickLockGui")
		if viejo then
			viejo:Destroy()
		end

		local g = Instance.new("ScreenGui")
		g.Name = "RickLockGui"
		g.ResetOnSpawn = false
		g.DisplayOrder = 100
		g.Parent = pg
		lockGui = g

		local b = Instance.new("TextButton")
		b.Name = "Candado"
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, -52, 0, 67)
		b.Size = UDim2.new(0, 32, 0, 26)
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.Parent = g

		local esquina = Instance.new("UICorner")
		esquina.CornerRadius = UDim.new(0, 7)
		esquina.Parent = b

		local borde = Instance.new("UIStroke")
		borde.Color = Color3.fromRGB(44, 160, 102)
		borde.Thickness = 1.5
		borde.Parent = b

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 2)
		pad.PaddingBottom = UDim.new(0, 2)
		pad.Parent = b

		UI.boton = b
		pintar()

		con(b.Activated, function()
			UI.alternar()
		end)
	end)

	-- Evita perder el menú fuera de la pantalla
	local function sujetar(panel)
		local padre = panel.Parent
		if not (padre and padre:IsA("GuiBase2d")) then
			return
		end
		local vs = padre.AbsoluteSize
		local ap = panel.AbsolutePosition - padre.AbsolutePosition
		local as = panel.AbsoluteSize
		local dx, dy = 0, 0
		if ap.X + as.X < 80 then
			dx = 80 - (ap.X + as.X)
		elseif ap.X > vs.X - 80 then
			dx = (vs.X - 80) - ap.X
		end
		if ap.Y < 0 then
			dy = -ap.Y
		elseif ap.Y > vs.Y - 50 then
			dy = (vs.Y - 50) - ap.Y
		end
		if dx ~= 0 or dy ~= 0 then
			panel.Position = panel.Position + UDim2.fromOffset(dx, dy)
		end
	end

	function UI.agregar(panel, nombre)
		-- Barra de arrastre (deja libre la X de la derecha)
		local barra = Instance.new("Frame")
		barra.Name = "BarraArrastre"
		barra.BackgroundTransparency = 1
		barra.BorderSizePixel = 0
		barra.Position = UDim2.new(0, 0, 0, 0)
		barra.Size = UDim2.new(1, -60, 0, 46)
		barra.Active = true
		barra.ZIndex = 10
		barra.Parent = panel

		local arrastrando = false
		local inicio, posIni

		con(barra.InputBegan, function(input)
			if UI.bloqueado() then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				arrastrando = true
				inicio = input.Position
				posIni = panel.Position
			end
		end)

		con(UIS.InputChanged, function(input)
			if not arrastrando then
				return
			end
			if UI.bloqueado() then
				arrastrando = false
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch then
				local d = input.Position - inicio
				panel.Position = UDim2.new(
					posIni.X.Scale, posIni.X.Offset + d.X,
					posIni.Y.Scale, posIni.Y.Offset + d.Y
				)
			end
		end)

		con(UIS.InputEnded, function(input)
			if not arrastrando then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				arrastrando = false
				sujetar(panel)
			end
		end)

		return barra
	end

	-- ===================== CARGA SEGURA DE ANIMACIONES =====================
	-- Acepta IDs de animación normales y también IDs de catálogo de emotes:
	-- 1) prueba el ID directo; 2) si no carga, lo abre con GetObjects (Animation o
	-- KeyframeSequence) y usa esa animación. Devuelve nil si no se pudo.
	local cache = {}

	local function funciona(animator, url)
		local a = Instance.new("Animation")
		a.AnimationId = url
		local ok, track = pcall(function()
			return animator:LoadAnimation(a)
		end)
		a:Destroy()
		if not ok or not track then
			return false
		end
		local t0 = os.clock()
		while track.Length <= 0 and os.clock() - t0 < 2 do
			task.wait(0.1)
		end
		local largo = track.Length
		pcall(function() track:Destroy() end)
		return largo > 0
	end

	local function viaObjetos(url)
		local resuelto
		local okO, objs = pcall(function()
			return game:GetObjects(url)
		end)
		if okO and type(objs) == "table" then
			for _, o in ipairs(objs) do
				local anim = o:IsA("Animation") and o or o:FindFirstChildWhichIsA("Animation", true)
				if anim and anim.AnimationId ~= "" then
					resuelto = anim.AnimationId
					break
				end
				local ks = o:IsA("KeyframeSequence") and o or o:FindFirstChildWhichIsA("KeyframeSequence", true)
				if ks then
					local okR, hash = pcall(function()
						return KFS:RegisterKeyframeSequence(ks)
					end)
					if okR and hash then
						resuelto = hash
						break
					end
				end
			end
			for _, o in ipairs(objs) do
				pcall(function() o:Destroy() end)
			end
		end
		return resuelto
	end

	-- Los IDs de catálogo (emotes / bundles) no siempre son el ID real de la animación:
	-- 1) se abre el asset con GetObjects y se usa la animación que trae dentro;
	-- 2) si no, se prueba el ID directo.
	local function resolver(animator, id)
		id = tostring(id)
		if id == "" then
			return nil
		end
		if cache[id] then
			return cache[id]
		end

		local url = "rbxassetid://" .. id

		local resuelto = viaObjetos(url)
		if resuelto and funciona(animator, resuelto) then
			cache[id] = resuelto
			return resuelto
		end

		if funciona(animator, url) then
			cache[id] = url
			return url
		end

		warn("[ANIM] No se pudo cargar el ID " .. id)
		return nil
	end

	Shared.ResolverAnim = resolver

	Shared.CargarPista = function(animator, id)
		local url = resolver(animator, id)
		if not url then
			return nil
		end
		local a = Instance.new("Animation")
		a.AnimationId = url
		local ok, track = pcall(function()
			return animator:LoadAnimation(a)
		end)
		a:Destroy()
		if ok then
			return track, url
		end
		return nil
	end

	env.HELPERS_LIMPIAR = function()
		if lockGui then
			pcall(function() lockGui:Destroy() end)
		end
		for _, c in ipairs(conns) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(conns)
	end
end

--##########################################################################
-- PORTAL REAL DE "RICK PORTAL FULL": render de 8 poses + membrana con ondas (embebido, solo cliente)
--##########################################################################
do
	local UserInputService = game:GetService("UserInputService")
	local AssetService = game:GetService("AssetService")

	local okRick, errRick = pcall(function()
local Inflate =(function() local BASE85_ALPHABET ="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz!#$%&()*+-;<=>?@^_`{|}~" local base85Map ={} for _rU =1, #BASE85_ALPHABET do base85Map[string.byte(BASE85_ALPHABET, _rU)] =_rU -1
end local function buildHuffman(_rW) local _rX, _rY =table.create(15, 0), {} local _rZ =0 for _sa, _sb in ipairs(_rW) do if _sb>0 then _rX[_sb]+=1 _rZ =math.max(_rZ, _sb)
end
end local _sc =0 for _sd =1, _rZ do _sc =(_sc +(_rX[_sd -1] or 0)) *2 _rY[_sd] =_sc
end local _se =2^_rZ local _sf =table.create(_se) for _sg, _sh in ipairs(_rW) do if _sh ==0 then continue
end local _si =_rY[_sh] assert(_si<2^_sh, "Повреждена таблица кодов") _rY[_sh] =_si +1 local _sj =0 for _sk =1, _sh do _sj =_sj *2 +_si%2 _si =math.floor(_si /2)
end for _sl =_sj, _se -1, 2^_sh do _sf[_sl +1] =(_sg -1) *16 +_sh
end
end return{lookup =_sf, mask =_se -1}
end local _sm ={16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15} local _sn ={3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258} local _so ={0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0} local _sp ={1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577} local _sq ={0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13} local _sr, _ss local function inflateRaw(_su, _sv, _sw) local _sx =buffer.create(_sw) local _sy, _sz =0, 0 local function _sA(_sB) local _sC =buffer.readu32(_su, math.floor(_sy /8)) return bit32.band(bit32.rshift(_sC, _sy%8), _sB)
end local function _sD(_sE) local _sF =_sA(2^_sE -1) _sy+=_sE return _sF
end local function _sG(_sH) local _sI =_sH.lookup[_sA(_sH.mask) +1] assert(_sI, "Повреждён код в данных") _sy+=_sI%16 return math.floor(_sI /16)
end local function _sJ() local _sK, _sL, _sM =_sD(5) +257, _sD(5) +1, _sD(4) +4 assert(_sK <=286 and _sL <=32) local _sN =table.create(19, 0) for _sO =1, _sM do _sN[_sm[_sO] +1] =_sD(3)
end local _sP =buildHuffman(_sN) local _sQ, _sR =table.create(_sK +_sL), 0 while _sR<_sK +_sL do local _sS =_sG(_sP) local _sT =1 if _sS ==16 then assert(_sR>0) _sS, _sT =_sQ[_sR], _sD(2) +3 elseif _sS ==17 then _sS, _sT =0, _sD(3) +3 elseif _sS ==18 then _sS, _sT =0, _sD(7) +11
end assert(_sR +_sT <=_sK +_sL) for _sU =_sR +1, _sR +_sT do _sQ[_sU] =_sS
end _sR+=_sT
end local _sV, _sW ={}, {} table.move(_sQ, 1, _sK, 1, _sV) table.move(_sQ, _sK +1, _sK +_sL, 1, _sW) assert(_sV[257]>0) return buildHuffman(_sV), buildHuffman(_sW)
end local _sX repeat
_sX =_sD(1) ==1 local _sY =_sD(2) if _sY ==0 then _sy =math.ceil(_sy /8) *8 local _sZ, _ta =_sD(16), _sD(16) assert(_sZ +_ta ==65535 and _sy /8 +_sZ <=_sv and _sz +_sZ <=_sw) buffer.copy(_sx, _sz, _su, _sy /8, _sZ) _sz+=_sZ _sy+=_sZ *8 continue
end local _tb, _tc if _sY ==1 then if not _sr then local _td =table.create(288) for _te =0, 287 do _td[_te +1] =if _te<144 then 8 elseif _te<256 then 9 elseif _te<280 then 7 else 8 end _sr, _ss =buildHuffman(_td), buildHuffman(table.create(32, 5))
end _tb, _tc =_sr, _ss else assert(_sY ==2, "Повреждён заголовок блока") _tb, _tc =_sJ()
end while true do local _tf =_sG(_tb) if _tf<256 then buffer.writeu8(_sx, _sz, _tf) _sz+=1 elseif _tf ==256 then break else local _tg =_tf -256 assert(_sn[_tg]) local _th =_sn[_tg] +_sD(_so[_tg]) local _ti =_sG(_tc) +1 assert(_sp[_ti]) local _tj =_sp[_ti] +_sD(_sq[_ti]) assert(_tj <=_sz and _sz +_th <=_sw, "Повреждён повтор") local _tk =_sz -_tj while _th>0 do local _tl =math.min(_th, _sz -_tk) buffer.copy(_sx, _sz, _sx, _tk, _tl) _sz+=_tl _th-=_tl
end
end
end until _sX assert(_sz ==_sw and math.ceil(_sy /8) ==_sv, "Данные скопированы не полностью") return _sx
end local function Inflate_open(_tn) local _to =math.ceil(_tn.stored /4) *4 local _tp =buffer.create(_to +4) local _tq =0 for _tr, _ts in ipairs(_tn.lines) do assert(#_ts%5 ==0, "Повреждена строка данных") for _tt =1, #_ts, 5 do local _tu, _tv, _tw, _tx, _ty =string.byte(_ts, _tt, _tt +4) local _tz =(((base85Map[_tu] *85 +base85Map[_tv]) *85 +base85Map[_tw]) *85 +base85Map[_tx]) *85 +base85Map[_ty] assert(_tz <=0xffffffff, "Повреждено число в блоке") buffer.writeu32(_tp, _tq, _tz) _tq+=4
end
end assert(_tq ==_to, "Блок скопирован не полностью") return inflateRaw(_tp, _tn.stored, _tn.size)
end local function Inflate_strings(_tB, _tC) local _tD =Inflate_open(_tB) local _tE =table.create(_tC) local _tF =0 for _tG =1, _tC do local _tH =buffer.readu32(_tD, _tF) _tE[_tG] =buffer.readstring(_tD, _tF +4, _tH) _tF+=4 +_tH
end assert(_tF ==buffer.len(_tD), "Неверный размер таблицы") return _tE
end return{open =Inflate_open, strings =Inflate_strings}
end)()

local PortalRenderer =(function() local portalTables ={angles =384, levels =128, colors ={16448507, 15268852, 13367523, 11924430, 8975819, 8319164, 7138992, 6289824, 4585882, 3537816, 3472786, 7205026, 7202976, 4910749, 9232581, 7921834, 5234617, 5300134, 8244910, 4641960, 6611350, 6544021, 4577941, 5755029, 6079382, 3132054, 4256385, 4777856, 6020742, 4317056, 5494402, 4052352, 3143022, 1636192, 3073639, 4446065, 2545775, 2152797, 4770944, 4181106, 4702851, 4309875, 2475903, 2738289, 2538873, 3852393, 2869095, 3260262, 2868318, 2866270, 1753678, 6860949, 4108678, 2995319, 3844214, 3648877, 3451500, 2862445, 3385454, 3190378, 3320938, 3058794, 3385963, 3124075, 3322467, 2274142, 3320678, 1681248, 2142801, 2008912, 1289284, 568372, 5151870, 2792544, 1548116, 1808723, 1875529, 957513, 1611080, 759112, 1088831, 956222, 823870, 628534, 300588, 2526543, 822587, 625719, 2851149, 3631439, 494899, 559410, 363309, 232231, 427565, 426537, }, inks ={14285033, 7926202, 5239964, 6740400, 5100438, 4841090, 2810727, 3589497, 2868063, 4501634, 3320685, 3255402, 2666082, 1485894, 2792545, 1284425, 693816, 2195782, 428077, }, nearestInk ={1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 2, 4, 3, 2, 4, 4, 5, 4, 5, 5, 5, 5, 5, 5, 8, 6, 6, 6, 6, 6, 6, 7, 7, 7, 6, 7, 7, 6, 8, 10, 8, 8, 8, 8, 8, 9, 9, 9, 9, 14, 10, 10, 11, 11, 11, 11, 12, 11, 12, 12, 12, 11, 12, 12, 13, 12, 13, 14, 14, 14, 17, 10, 15, 16, 16, 16, 16, 16, 16, 16, 17, 17, 17, 17, 18, 17, 17, 18, 18, 19, 19, 19, 19, 19, 19, }, poses ={}, } local portalPoseBlob ={size =396288, stored =119749, lines ={"clo{S@0HhEBv_ZJDGG5V5+Z<t1PMfPMIcdZf;gZGA^|`kNR(3qUYwGVAL@Ur;!dr4c!!=0jCtpjoJ@J+Rx^$`tICxst5tfguB-L>{_3jgeeZf_", "9nW*-v$m1|MKLGZ__(-YXWsXGxz2r`Ue~qv8`~Xw{`I_X&HBH`yZ3)@)As$}>H0s9`TIXd^8BC2?f$=4>GOYYKZ8HVPuc!H{qKL?lk$HL=X>4{", "ec!jO-uM0gH_iKfNA-JN()7Hq<9<IYe_z*)y|2gZ?|bg~JMQ<r_Wiu?dqHp8_53xH_};he<?_5S`FUPfexGNBo@bf*7lrP9NBMeR#`eCi`@e6S", "zwi6r?_2i!9Rc^ef7i|aZ|mCp2f_Ef|F04By&u*1FN@Or^ZfrjCi=cF58e43r{(@X+Y<htx9Hd>)%`zDYyEz&`9J*Yz8^=$AN%h2c_ZZf{QV#P", "elK_v+rVF=&-wm8KTq%QpC`rn`+r-)`u|^>U*vFCJO1>1en0kbsON?G|362;zAp>HqyOg!;Q8Oz2>m}NoDTbrXZaj8>GFRc`}=>d-_86#{6F3P", "Kk@(5|KIig?fyUWf6xA3_<zU#>Hj~w{rG>6oAZBf&+-4?f6w**{y(St>i!?~elz^{i~r|E#{0gX$+r&N_crvu<i6dPf5?~rKcFPeoqs1f&i|78", "OPv4O|Lrf0=6?|jzEvwe{AK^-XaAD__Vwn_<8A*X?G3*_-2am=et*wr%IDiBk(JJW)bhGcG*{m_gcs7I>@u@`hC20};5%~w{3V|NQMT4uAAuc$", "<C^$3gDt=2KcMZjU;NYSnXN?>b3Tt9obeb<`<OaDNx$qYuba{MICjtgo>MdULrVl}{Of<g19qLa?dZ%R=X>Zg!5Zg8DYoYA&|>;C#$c28|DCqm", "*l|{zZfpFumVfwLunD8|-2bUF+boEruJk}8-$RS};m*P>$V#c-dfh`@pR@c#1M3TUO#c#gpjQiEi{K7{{R8+AH~42@fmlCJEx-ObPUpy;pF@jZ", "hME2;FrR2ze3{(Wde86y%WZ(Weu=j}iCY4o`~+YBpx?(kEMLU!dx3oxi%$!l|Ku9x<Zqxw-@`jW(U@@`LU|(>7r^nfeC+=fV%q?SF7qz_gBMKB", "ReLnr=7jdq|Ck`0dVfaeL^^hQe=wbapNtwJ3e+Ge5V?VM__)3eU|d6|&I9-d{7~uX?rQ)bhw0={rHX>*7eD+#ejdc~0bYOLh`)$-yVwyYQIt_b", "{uEsLGwyGnf5*YCTG#}FXW?K6Ux+sU0ZSr9&O{5Z?}6-pa{;PnYXGKe72n1?Z^jybJ-!9>|M^2f`G8lv+49WKj{qcp0OvbJk<$W}Ur>JnRV)lp", "ynoC^A%>&ym!PWkxONB6m1pY0*aUbRaX=BFC=?Bg%v8??k-yG0`rcq}Ua`J)T^xm1vI#Q-3s%;?$=fp!?L9cZO$7;`>zYLS)aY<+!D+fw>ojPm", "!L|bE-M1(HH4Z8Kah$*)Kg`=E>gz~ko|}Dhs^40L^bZyJznb>XM{p=U%n#lmj3F#J^W1H}uUna>Zp_4%+HAf-wCw*6Nmv2ZnyvYe_R>5Hzle5b", "z$Sqq@A!mV{cay3H%K%<>8rBOKh~)E6|f3xApFMuX{LF;6Pu<15jqP%QD$@bzqHDtW%Ba?()31jEob~_wJ*#8GbXjQ8>jps-@qRLf1JQ8I3(-;", "BD>Nbtva84z}jXMe=5dj2ez~BJ->l$e6Hmu@$^e>^TGt{>)3ODC3^SMlr8p}<>9WI9B&uzzlCpqiJ;Q{r_#$6fZxWOpS3{%;nVy;Ox7{@vRYTm", "y=(Y*gHf#S-G3_BRc3?sI0MkOfLJ)3DE|jJHMD1$fOLv#9|ZVch?(ZU59vH_1+D(DyBYT&RO=i0MF;tOH?5hUKi+?Vn*KEVF#kH=fN@*=%mRq%", "{RE8p?;V@@T^G?d>CRwt`6hsM%**ntwx98KM(K(=i8R0*H>c9zuGyc{NZmg+s0i!#mL0?mY|PF4Yft^3Ovm^FwK@L}{}aP|VZWopqSV`i`RV@#", "Xov-7-}!p|M_}~&M{ha^%k!E5XQf<!nV;}a<^?g?C(YGmscg*#&WV@<4e9yc4nDqi7DL_O26z75Z?KI2#yK1<Vczq_AJ!v%OZ-IbG@+Ww$R1yS", "kT*oJ+5IcOd;I(%zec;wsL&3+h~PK<rf2xRrU7hcdr$Dgvl=Ys9e`bbloLPWpUcey5khwJ@M-xy*PenjFf^zZpd|5X51;#99PVMMX$YDA0mHoL", "8oCam1b@%qQw*k^ts4xDWcunAugvg7$9HSK9z@URpUN}{XUN@sKMyJrr}*fLlbn6+_;?GJIR-VGqYU^4qI`r;`(O^SVHmT|f6c<ung=dUu3yJ9", "|2HqeeD0n3eE(Ua&CCKbspD=<-4IS{GK1&-L%R1+PQVn;#@}c09p;twUyQ(A#i$etTCeEm7PZ#h*MGA}pGS+>cc(J&Mh1W0zfp7hr?-sEcfVV8", "ptDbAw?7Ea_y(DofYb-i=#RnzKjNExK-V`jz)<Vo=Y4_F8>s1-{FNdeGXdbYoWMHGvK<>ealT>lbNXofXcSR%r~Q-2*adx7%<t&N0qL5AH}#z6", "DZlLhX}+}nsbiaNH#?i1&W25L%42Ty3P965Y#<iu`IOuA-v|dY<74Phd-CWW2n0CJ!Pw)T@p>(+aOq$+DWUafto>yE;GSR?fZYam=lC7w=4QR8", "NuZqh;vKoBnV&K5U+@KH`~|=FfQ<VR;S1yM|6@P)W1&Cgxi+&+QU`aVyh9aH^tH$#zHe|uOOeL#5k>dw#s=Ni^8kl`NZL|X`CDOuBl&vI5V}uB", "nY8J?z4TY15AcoU=_d!`Bb<1>PfYFJ&0;O=Fa*0!;^%EIocFJ9-Og@rNdJB|GwwjpKcPGwySY1K3_1D2FRpwA>p$S=#L)CwNBoI-3L}H-`!ydh", "GAONd+G21NjM%ZEBy7T^@!aMC9cCMUofFut96)^kK7WLYk3J*hdFhMU`7jS({u6G`ANZdc#fpTMyY&qYVEO+R4ojaxQ;BvIFRAKJe=6F!+wx2~", "_ud)yK7WEX`JeFQ09&dQknaLr4eP6SbszSfJFVapJl}#hX<dflc64P61vRH|ch}}#I{35M27r*;f$R_92l+$id~OLWlI5`s0-W1~uI#ff`5|oh", "W@BnJ6!I*MTlT#0c0=@oe;n+0zB?e1egMCT`PsJ>4i9T4wh5RAVjV|+FR>~<aD9FX1NOxcvuK*uYk$OF#!P@6m<1Xe1Dw;=XpAv5Mtk-yH}TEa", "Hq2PIc5{1O{9!WyUWWo_R=_LUArxuC`Pu&j!h7k)5AgQ?=c|1`(#kiTz$)AGjM=<aSp_~eAl{n2)aP0LM_;Im<EllEjR6L=E%~5E33k9Z;Gi|&", "!JL$e{}^wco0%)D`PU;Cn^{g~{t?-W1>HL{_wo79-#e&V+7Iw(8Vx646*tfE%%Wz01V1!}Z9&Zof0}k31aE!A+sLB+k~#r&l|J(TTlwa<VPAlb", "Fz5UWVZtc5ehn0cX8HdZKk=LR^n7&63(XIO?po!rc$~b<Xil5=w2b*C3BGr~{%()^88ZPh<J;3SWv^QRV>;hai?rrA{8N1Y=HLq*g&**>jO{bO", "@opP7A%@?doLPN<X;1McNzlrrj*TNZq0D^}{g7<$((pbvJo%mfr@s&bKj!mQo$uu3`ZSN$c=pwuV{@E^cPoF<f6cHq63%iyje6es%=HJaMcIUu", "^RxaGCW7w~Vr*asX8d8bk6#b`XZ*kBu+R7#P2wq~e<Ia+!kE_~Ls3apot3b#gwObqh+O{Ij!SFh?0fjapbm>`Cg*t-0F<Vu0R(*cKj#|e<}K$V", "&-ufrzkq#eeuT{cmOAqq3E4G#fG#x5GdIIE1SK^$o9E1!sg7^q7H8aNbgKW}1ClmpY2O#<XwUX4D?c7<WY@g@$&u;Ao&X^!?*0TvM^BThgXRI~", "wdP&sB9V1n&CJA5y{~O&3x8DRfI8~?E;cJ>&7xEM0VnfGe-`>|XFg!9`4K;--j)W>sS~>z)}cE1Ah)yYphdrg=b3`(HngXF<iDcF3;WNXx=(fx", "P#I|HY}WCV`~CO>me**{0(bCs7XB94%`f17rx);FzYp_c_&%c}XaJk_<saOz@qWmT)y3L7d?K5@e+SSkE1(BxnxErfa^#O<eE=po<3KK=JWj>@", "vtm-e^I)F^*DwnA2;YAs&-s+l=M?kt80Wz&j!5=%r^p5U+DrqK?!zbizDFp@R-^p>ph+Tp1$)c^d|%FpVEz|pXeIvsKOE_yPJf+E_6tokAC&wT", "tpGY~Y4V)P@<_1u05EHxglj9Q0MSaX_7kyAwBxVCa?g+iP<;7Z$$1zTH2kFO{4Oc+NA&?*JFno*Dr6o2B(<5KRzC{u)uFBpf!ZD>TmdcknkIGd", "@&POLlKyU!-hZ2e70OMw9?E$2(Yc)btLOntik)+?-G%@lZhy%+JRlU(ura9o7qbjCrvz!mZM6LICP+U1@NeMFfTvAoIw6z@51&7+f!lx*YYU&?", "1X&ltf)u6_-#`do??nbl@-J^j@`^c06wxuPyr<jXPds>I@KH8tz}~IrH}PC}@r%d=CTeGx>(;-VpW;PK&mZxVgR*!>$*?~^KV08m?`hrV5r+@K", "FXG}p;P3N!*O@=XALm-mzmLR@1yi0pe7@T6UQ__6r$2~@0Onvi{)=ZO7y#j<9Aze@4}`R!8R*%XkH*kk1$fK?KjICT+kZ9ZTk|FXxbvUniyPg6", "<qwoN`Aq*$boj6GC;UMG&++`-(#in5i&JAl{xK|>RQi)sJqELi6&*?Ex4iQ|pW<J{^Kig$Kl}v;1G|4onEM3(;1Z=uZ{|J#2&76hmn^&|-1w>I", "3|jvrh(8q8pYcBj`Q+u3mHY_#hiUfwg}k4Jd?sf<!eVVmj_SY^GiJq&mNoGHKMTCM^7yZT^q2=HXCE)+3Fj1vX#R4)oA-{JK;m=!n;~Lz5YB>o", "pJ(SlT>l7n!+;ddME)tw=->%PPL<7${Y~ILHuL!We1Q}ZVy;X0=kOsUBboqMr)haM;!^;&0ajDx$;h|Cruggm&h4kXo%y^;789SupUkN~d7r28", "{E{F~_|3%K;C7xO9ew;){lV)%gPh;`i+Wu@Rq7Gv46T0#_&>-JA9-q$C|E)MU%`{J%Nn%w?tm@{EUU%_4*q%kGxXC(m9x|F7!VF9oC`F4zh;9%", "hZ55&!43tIbdK*|Q=H}jr}%z7Bqr>FeRI>jOaVmW%mJ-B2}seIVt<YhA~n~-;<L~4oc=ggo3AtmqgDkb8~GvP_WmVr;2n^111k6L<bWZ+VUaO7", "f9*1F6aHbM@$vsU|Afl%qvlSTw;^})R{k(hUEicMjEq1xHiN={`M-%5PLpFe`hOTF$aT|^^C$vn04O(4Gq?(W0m|e2K)&=Q>TiI#*0x${@9pKs", "`KiUFBtX}B2}a33Sq90TkK^`XAQ9{is2P7Ubcy~sXaYeZ{2IVs{LkR+xbb^M8T>(N$vXCUIg9MyEvylLR?8mrttaNc@8rvlYl;UR$u7GO2;8XT", "Mu05*iFt45e+;K(oiS}9IZ0vQdjvdy+1z47RCoehDkuC>jV1vOsi~VO21?MWk^1`kT2t@TfIDqRXLtx0v!z_8!oP(n9b{Swk|W&TKbxP)3Vr|+", "I)8%jCv3^%{tMxJaGDrKRXUg8T&Mh8NNPj;N9iw?l=pr0&0|&n3Vy4RE`Ng+vJ{#hVlI=DpNVP4xB(~g$d7O%-V5<q65sAHa{nF^nHL}7#sI&T", "{y&+N2J&W#qpOPlFAxH-xAFNHznvm_SX_Wd6eGxoE5daKLJ}n4U(SSpais~ic*l8$8|d>;1=YWSukeLWdtD8<pQt+6Ud~f`r&Enq=FiUZlnBlE", "aFLjcOwlsl>W0iG34rdXLnJ@IKbi%94;nx@Uqlf<*NUnI{2ZnM?gk!n{!S}jE<cmul8C(guOH!a!#{;=a=)5nvmez1^bqiW5RY6DtzSa^fE0E4", "PNe0Ze&%%kJNX0n+;$v`u$}0tZ{uD@k@{HV1u%mtLek%0q)1KgCmf3T?7$J>nE;dz0EPG{e>wPJsG5_ONsoA@_wxpiZvC!dSgBB}I<qK6oN1S-", "4EzbAm`7Hi#>fruVIpmas|1vG;WxLpo(TuzKLF(m9DHVfr26k(Cb;!p@wE1Ua3(g3D5#(EJp^0<4j%oWyUU;EG{;{062FU)2S0!y*AZc#>5x=R", "@V}F|CO|F&&NKKUy<Y1YuORYy{}#PE0IWxG{t%Vq#d(7jhaJ29&i+m+07neT4qNfloPW>Y#!UJL(H4>9eq;fMF*I<H{MbkucpHtKo}Y!n&uae_", "=DYYhqXfKZD&(*6XFGT9$A38d{JdAkiMarU@>c$E-{ugQ_V@TJ7LW-B;NGsITqgm><NkH{bN&2508@&X&pGe+<;6pUEBw9y)5rKhS02BTZgMjG", "<oBw@38G#RUOLa@8WG)L^KL)m7=+dDNIOqgA}G|e=gkQJX8vx?FUIAP4b$?#JBlyi+C={v2@*{aK9~hRlK1fud+~XHfGG+3@Xqs>_Kp4L75+4M", "0p@=%6Z~Nl!^=o=iR4iaOALpivk4N2-{#;ytJfPq#@oF_irG@X^`8O&@V}F={4ncE(gAS`s4B{Gvc{k!yAmx4AFWe6y+Qo2iYu$8cj$Nn0pJM*", "{QbT?75)w@I$o7$^#kXMcN>lrmOg(N1s&|Q!e&`;KvO}`e$9`=1EBSv{+f8d-USA=%xBVZABSf@_?b{U{8Sg!0!xE?{Oi4zR@x1N<1|aI0JkoW", "9dx_K#akh)fOmcBe~=}A+<(i?_}qVuk~s;2;|=ZaAMkEJ0z>#$ef-0U>)*|q>tEtDjdFOK&VQWG{J#GR{1*=`1pRw^2cF}&>FRqQ`gxzHyB{a1", "_r1XSo!52T+kV`4eB8IK_&?3_zHSe}e!GtKd$uolF8jXjyUy--hv&ZT-*?{k@;wjzzRy$mFH6$!bHez&2LnFOAI0u?+vfhg{`<V|_<kP;zVG|t", "uWQEj)7<pF==MBMeIC>!9>=ltr-}S~+2($p{(GM1d!Og|;b+<IexGNzpC`%k4~_ADFY)$%!|47#@_t{pzVCaX=sS+%_<QbyeqI-;UYF(hSC#pC", "squMUbAj&%JQnS{_kZuNqrRJ_`@WmE2lRM-p5?ed^?F~&^1iRfKaVrwtD*IB*!n*Y_CJr~;(Y!nf1YQ_UYDiuCz<Ye=X>6+QQ)_2@4ffFTju|L", "F5|mz!*_D}_T#(P<G*j)cz?Ujr@ww5(c*fa2iy;<LQehPmw;~qz4vk7$n-o9r@(Nd@q8Q*`uu)Z`n+$O(>J}$Tl;-EzPH=|eDAIG?mTAi_C622", "zi+GDuiL@@9l-fKg!6;nxAy+?e*X=>|KEG}+_%laY`$Om+b_0X_Q9=}dJ9JtcEp$E7Q}oI(J#n+tNzP2L!~vWVKq7<{>707KY$zJEA1%wBec>x", "{-@7x_#OrYpix_vPp(=?Uuwp<W&OBq71a<b`Y*jA(uuEe9%)`efUgVc+<_jiuf;N(tG-M&v_-3{G}m3-cmbr<><jJ<MPN}3jiA|q;vMCi{TeFX", "?$><fy1TpGZQ6&Nef_W~MhO!`3KU3`H^A5*0D*n>ZP`Q^q|n{%Hv1FFy9k8YnmDzo9B{BYgo{)9#@s|!B3Rwf5UhL`fKEokJ^(Gki(Adz8#-B!", "TQzU8M@grfcSAkUc!Mqw{Ib**f>RpsJh!yyCQ{m1;toZkTmnklVVe&_V0J+TIdl>eNDzvmUAw*euYva>Y9%lv+GQU#gF<z*-T=9WhFf|*d1Z|z", "6dPYregwO<w%33rfhB!8ZX{C~?UnG=`@r1T^`Hj&jY!P_TglSNJFo~FO8#H4bN%?Ujl<VGJ$~gSS|=H%+TDg+|8BHl#1mg8u_xgkB~ib@d;CLa", "5CEZ|2`hGw6~X6N0)!Zd<nGw$92?QjEGGI!KM}ml-o6t62d&!LC@Q35sG!OCvGy-(Xn!Dl!J*q2$p?eMIk+99@b=YnD%siAZ_#YKB06r1T=*dW", "?2-n}(}D#+5#NPHutRx>0U?Bn8w5dD@z<MQ`~eRqM%d$#wyX&>Bj#wwYbyXuO85n`7&`uRfUT-2<#z)k;KxSf>3L!v(XPvPW}AM8ZZi0M@Y*Wp", "3dNxa{UcGQ$K&DQN*2b)=)%&a3IIqb4F?2(Hw5+-xt)aSGLbdvr7ELQWjQ3n-@#>)@OAC&h~fP8zi&~)F%$4Bhy#B&R4&^j1p>Ed$GO;N*aUxx", "R+g8SK$ezP1nx0{La75>w$A@BcR;0f8jE*(@8ColAF2xp?29y^cjM~NMm|mJgtWC{in*XG`f%Bv;biTt<a4_$&}fe9`5NfyJ*(O?oH-}4djTsQ", "1%g1{1mHsmPz`j4KmibiS>ASmOLQ5bz#YN?e#nfQB3M<Vs}{X{rhZq8wH_V%18ewO`uGCtBhaqhkOX`1fC<Er)<Fk%J4yMfut`0o75*@O<I#Xa", "&d0CEH6TftKobn;!u^>X(5~VV`431Ov8!pCTIcM!-Y$$=7lbM^ohfgNjxU2i+S_TW&*xjZigwP^F>FR3VtfyhzP;Y>p8QA>r|@|fSjNUiguOZN", "(*J=!0^k#g$O`M%09YXoa~nY}k{Wh~_yXy4Q;gU1L92FHtz!qDEg9l$?y0r5?16en;;7+bzrgxEsgK~rPM|YAtcz4H+&uw9hs{;&<{#oe0(SNM", "3IGZkL#a}vwgR}+T;btk?kpqnAP!*y-5USQi@%k&4b{rHd9<4-A_iR@l0Ci+62R*;Ua+Ts>)AMG3iIE?Ka&GXh!Ot;Fiz0^B^|Qr9}n05fcuS-", "@7^kTI#Z{;1?wAb^MD+}SsTW`Ifn*#fe4EQPDeu{+?|cahE3<i!0J!~PEPhRhU5;AXtj^K6ruU}^MDY3;X4~25|2k|p9E-s0Y`y(@-DC6SAY~^", "KjObfU(76nh-vsMiuFE#@B)GDcXo8oE_J?b5vxgjPW}Y-a3c`k8ZDFV`KG=8ee8cDyrZ&5@r~sj+5~z(1u@t40Wcq=DqQV42QYv@V&CRa;_Vsc", "v3Yr1XVbO2&k5rY;gGgEw_v;{@rdc(=)^OspS%e)m?L`t!~i)z9{3!8N8%ebpatCifPUs9fN*d=2wOnAf&h$v$^fswlI&ajZp%M7y1F19BK$1d", "+xa&a+sHiJND+p${0p@oz^r?nr`*$RP!zZGSKx6k{6WxXjz@=w@c4GHBZOUHxYYnkM{0Br0*~MdAFx5NUVE8;E$X7vt9Dt&t?JzP>;l`6I!)u*", "t@tfE1K0qDTkxjH=IhzVG|&XEo0EgkM@XGNnJiyl8X6r;33dEZ1ey3;z;XiMA$x1hK&AKs(Qf|=cAB<BC&Jy@>Zjn>k`Y-%0SuFk=AT(yfmqrz", "G21BBBFnV^>EGuk`28Nq&sYK*J)hD#7B}eT9S<f?MIZRm<s6O$Kk@hvQ|KI&@bf|<@icvxv;ph)yEWH=3{$;ZEiI~Gn)7aIR6rCiwNUwhf^Xp6", "w&N2rMMkSOlM%E6R%%vu@o4w>AAgI(z7CRmfi0hJXrB#717hF^-;P1a{9!wYzZ?L$g3bU(|A)1{Cz7mJoZ{PK0rg?wDW!lpu6<V7L%<ZtHXl1m", "-&mj+%vy#eDp1S;T@Y*VwLU4`!+;^j+&;`14oP>KIUmWAjz5_iBm<L*xSIz+)A+C%)`OLo@d&eaIryAkeh*InYBm3Zi=Pasj{v%|fL-dP#c2vG", "PL7VY#TJLFlM#mn;{Ge$ZS(Hys@4pS92_2gct`vq5W;!hJl;Csd5EL}$>8=MvQW_Eic`(6e~3&I+Jh>KeieTO@GVe``^&cPUZ7mo@8$Cp(C5#^", "X7&TAR1VJ41b%^6zZ!S*b+ikaI5<2WV{7rq4*q2?K>vdJ&=0vE9vL1VnZOQ^`8+}M1iY0s<bF4Q0+se}g4b^Uw{M0!)N{Xs*Xt(VAI42mf$dvI", "e-~SW#>m(Y_8q^^j1P=83<1EVKmaKE!N<W?J%u=b0SDm#9U%x{6IbCtzntxFEAdFSHkST2_^y(>*I$zx2)b36{50G65#gFD5Im(=_z1rL_3Q%O", "{4)@#{zBipPAB{xs6M|OKp_5c6hYwfWNc($45s3M(g23}9m>7|^RK4BSjQvZ8MS(?AU>JV;0L$xZ{w@q*)ZlY?akm3BmE#8jeXj>;0br}_-c%*", "e-nxMVQ2YoTmV!dNIa6RBmw{q)&Sb|q|`e-fOk88aQUojwYP?Sbe+o09y5>uwiTMe{YJa+OYFZ4qDE-6ceL-LmY{S7fAsqR7-^?X1b^heDx|-y", "S3iu;0FRj9tVsam7zZ;*18UG3{s;L~terhQ66(|j(A{4^DVpliTU-3%e<m2YsTlY(KZ8E!Gnri<5vbRdzW#JyRuZrFzt{hR7(kD1?Kx(D{J?)0", "rTqm*6G>@uhB!3<4`+JqvHWD5%N`gHz@L;JfKXm0RzMIQi(7Yq^f|S3$oxFruma`Nh+LA<9f;eoD$%ZTRl^v%9bDhRT%{YswDbAV|C^s@(P|?e", "OC5Y!2(0?{fy~e24>}p9$nbrB_J5}+z!X{Rp}}BM0gKH5i;u!~4gtW2CE5WA_g)x(Ed(WqW`g;0ZbaJs0FNHq|A&cMAD>&f&%eR;&9NVv;pCfN", "-tCoh{>2gCdXs6LK7rTQ28WQO$O4)V090Ki@bGv&p2h`{EeJg|gCMrDs7G%Rqwy^o4+GEuY+?NB;>C*@a=;XETsCU}{&SklVk7}x`XT`34JUQz", "<`F%=J|f@XsvhrhfFU+@y`Rl*k<jpKEH97iXmURsQ6a5RKj#n0v}kZ}3LEIG0_rX-SZD<>G&DRgaU<p=IMa*t^uuFgcYhKgB~Fnn1ZMr?;6^U;", "uvhu~@U)O46#!Db;?52HqEnlznQea>>KyX~Iz!PlDZA0Vu|#|R_4M8d=N|wgA0Lku6KE9H;TEQKCJQ3~12nV#XtcDyji1IeHokz$MypRFa9Kl>", "%?$hibm^1)>F*UPQ$O<5k&P_?ssNP0Dl?Zqw|dO9xg-=?Dc=4ofL%7xo}ObCarhBcJMZTjdH9R_MwKsA{rv#BeSMvs=O|5LymT->K+pU{C|F<U", "&gXB#0RG6Y_}~zmd>QNUtU><+05K#!f)5Ri{BiU*>Hc6Hzd(2lVy))NjD1X+9(D3K%=}HkBtlrU%XmLmR=<jp7qe=AJsGs{a9$qf@&P<+=!buu", "0Wz?|LD&#Ri|8?4+B*8h$3tA%w0Lqrmn*LXBV!B81=+*H#eRR};IoMIfKVq4w!e(ykMIj922l)*a~}pY&5i(Y&Y3^VlST#L>1qJzZ+&jaKND`>", "1GythbD?~wMu0AlMI|-TCf?rmEOLH_C3I@tr?S3!ngPTuBlZ8_rGC&SGytFjCx{(ljCk>rFgMT(;0NIZvc?vdSi(uepUweBvxecj`^K<0j)%+y", "tjs@O8XxgrOf$%VNCXH0BI*2UtW=rz(cP^_-^7q(0Y~Ge>lf=x=>jOAFc?qE4|YO(%ROaP7Gl+oSF*NG0aRGJ07-@R(!~G4fDt9x#J{jcDq0<c", ");UoHk$>mMAYalqwm>9?YP|Mz0!*u`Dgw|t{73R>gr5W@;zB@Q$9Ccm(gscV@ogUQQ-;2j*Tiqs%5+!9m5v1+t2lC$^Sqi3-YBe5Tk^B#zu=fZ", "8=Tfh_wxZ5@9G{8L?7b!OYmp&u>^m}RH{<p972MI08S7i5K2cU0LB)1^FzrU0HzD^K>LI6T1GUf^=bU-Eil;74E`ZxpCU(pXUjq_Mm>F!R<Uj%", "Bc-WXsThz7(Cf9d9@={JnAQ5rZJn*NU<z^MBNI+8_Tv#%h2SXq4!Nc;b=`MeS;edeXoH=d@;)5?hDHGgXAim|2fSIbMh-e{;orK-LjEu@2Pfl}", "&z8v;E|>N(utHK@*@6hPLjdN8y=t^0P*r7|EiM0Uv2?K=PnfNW6^Qh8Ra%{KXdf$CX)#%)P%oy?^~7f|$`y-xD6BY{S^?|pcljcJfE-KOq5MdB", "`~VzRTl5ac9uLuLkcaa^jP+K|uzw+q>4j)c<Vmnu0iW{E3Kwzc@CIy!r8Xd^nNx>`PFdLOz@ao>NMKNkP@#XCA*KER$CzLgj`o)SvACvKPnxX;", "TKfJotJh;<fgv$ICy?|pT81jOUe9fPnlB2UToOS4F5;CuqIy~2QnDxY-07}kgmTxnN9oSJkNgk7)|NXR^F-(c3B>-t)Faji7Hoh(L5+{;u3cIW", "M_7^qhkx%22<((mk8~!*tYy9oPvYXVj89-1!~QS|0e`?_jtJOdhEiw&{sMSys?Zy22_H=P#}>EXZ)zBvND9|&s@usp2QkzwvUD_<^h4p-OW>wS", "i{LV3+5sK|+RcTv%e^{r)A&NB{*VX5sS}g2|FwNiy$&GY#S?HABZnji!Scz+XUZ4O%ggJQ58|TLQ}~|YC{i%D#@Gv#4ChNqU(T2Q{NZr8fJ_Vd", "!BL6Q-i%~_k{2pa=N|WbiC51b-HICj^<S-~$=S1Ax3nPF<lX!$PQ_v+A~iXiV@~5biQfyX621s*U&*6*6vk)^b%Z&u#qI<2kPmw&&?hGV$OO0n", "$Mw+vqo@~0LOhtn7RNjb{aUrkde!xYijcW|1Ld%F>?s2sKOD0*##W@fys1E;#vn#wU=TH*G%yQ{S_{#N@A7Q9-}5s|uwp3Ko42DgvN?#qqBkdc", "dwUV^;!&r2dhOaG<M>HR%(Flc7pO<|GkYv>Z<agxC*Si1CjgW1a^t2?zww#&luCvkM`Voh;8TuAU0t6kad^F5Idy$~XgmB5N730Jv;4{YY&qKH", "^Nm5EXPg=rVf!zp_*rR61~dGT*M8`KGZ+1sbQTWDYgqa1GMfs?RD;c?I>m}TURM7ERa0)xjQwUd?OW!h36TC|RE7a_t!~gKZThr2vQ`MsC(HS_", "#sUA3&<RJs_-J@P@ejg!zfBZp*D6|6#9uB}uU@{kJBXOVZJakiwtj+^ez!hQv+5G@rloFr+ZucLbxJlQSboR|veYU7fC@i?om$W7-{c>~{+{=$", "OKC+bk>BG8oMFUBGT}DPHCot3uu)!p@QZ5Hj6aac{YT1So<WNr>)*7d$GbgT2etm!m<I?CgWv~1sgL3p*;tU^&RUyKjSRY7CPjnzzyO#B=pW4=", "|A=ar7t5u}gRU>v()g?sNNN1%=L($x^9(Lu9evx~R{hu=>+9?51E7Dzdp%Wqs1M=sY<=SUon9>W;OGS%1Ee^6WIj>sU?ixgj47Qwx)03Bnu(DC", "IfB*vGvyw4J036s{vZXw_`;lGQT`(j1!b?cOZoSL0FbU%n2LT7caRQj%>b2S;XfiD=HUj1fpA6Qx$r)7!qb=l|0I+r9VI4mmLsE}>;6Mu+WLPK", "p3xU+CrP5fWWM<Z5Dtzq`SYiX>ktSWzXo!kdq+Z=i4$j=A)&z4WCBos1UUpDI?7v6|B-I@Koz_JU5-b*7GV$ia0EO*b|Y74ylxkrZ<WgNe&~M^", "aZWiQA#~sYmHq(u%0CQq!}tOOC6yEB{4%i$BnlD0tY6@OO4a^x7D3iBo_D2ZAIu%R&;=&W9(0LgP-$+5IX{_0#E#m4T$<W<f5>7x7YFe{d@_Z=", "e7kN_$5ESo-SQN0i6MX;Cr+Q_tK1#plv4-#X=e}12hk%_H^3nL{~-P;$(s0K2cnf2mh;e3CHnsWz+9isA=<u&vH=2Cp?`{_0Wi!~0?D}O5CRY5", "07F*);X%?zJvA?<5yS!wGV=2OgT4R?HgK3bpw2-jzP!F0l|ROU!L~ptlmMgo!8ySNIoN%FI&=!z-^GvvPvn3h{9ppNHhzFXEpdg4ABMFUFZfgW", "tOKrN*dJ5~i2$ZciADO)MSvyW&tv$X<3=_<E??wdu<!wJzrzBlC(B=6WI8$rpTpvwo=)EF&YWCa5fR<sN=7pOe>76`$4E__3$|?(PmO$?IQ|Lf", "U>!6bqZKWPK`5%F`~W70>q#8rhy1xSTeJP2*st(0;m#G0VT=sn{57b-_!E9N2UB)K0YceK3|NxVv|s|~->foNKL>y%KaiId3^M+OFl(0EKXJv>", "ukbsVYwP}UpFs50U%|i<_O}~MoX-|z=gyp2j6VS<WPngp{sZ`op)OS1!|@%=0Jz85g$(O_%$f!NXMhgidLROc=pL$?)59;*Udmkq0NwzX5y~y(", "Zhrp#l$5mp!|@-??sl}09|0x&Tkli(Q@T?xSpN_xoH-zD_!<|*2Q`?l++KbcYB>HQBITch{vnVGzw$DfVUP|?ZC$A$i}*3>J+-CeEcSgq60J}O", ")eSoS`ya?tRNRT<0;VE$aWV7`Zs>Su78qr5|2oV5<$w|~j8M2{1Ts`AKtT2NC8*=tDejh;`~E2iPdI-CHxghx>|h}jxnIvx_+#-R0=4`B6Jdwp", "N&G=z|297i)8$qx;{yMWg2RVjK0?(Bh{yQP==bzL^Z}Is%6Hy0YhLfdPw+4~!*Jd$fIJFW;92bdI;JjP$@E#er&Uf(d3iAsB+x#Qn%;(;It54b", "{sa6dQHA9*S1bVOIBjAZVj;qnR*MUF$F&nUBDM%Seto{p6F&j`vVo2u;7_BySzq%9|B|RhSpIGmIl`-OV=2LAiyi&A8~-|OD<AWtD)s(wEpr6?", "_$ilQ>H#EQ0H6WT_HBKA>2_v50=a%1aA!XVzU>FDA4$hv>V^gQQ*->x6Bpof+)|L38>iy|kZ7k#z_Yi;5q#-04pE=*#Nv7|v5p)Gh1MeRh#l;b", "?Rf_u0$lr@lO6on@Ad}*bGP_6cNkgz5v3`WiDFs&ABYS1FOWfNsAfx&Jj>78z$L$o{5y)u2M_jZuEb)lWD9)K=NkD{F;oH%)&P?F@m78g0_B(F", "FgMfwkHU5Sif3-K9jpi$6K0=?Jq*(35`Ta;{&X^@Rf>KPQD%R@Mgd3h_>4Sps=!2Xf%-IGI>s}8ZW&Kt_JA3mkx%diEggLT_(MO$`{Df2%>^NA", "=0LW;D_a&%^b4He@~kx!U<J@z=rhP6@;}&ewRWz@fI<9*0iVS@vMzs0np)ox@)*+6@OQIs{z!MWgd4^2`QBmx4jcl^e8kNnlNdFX)IG(;E}WiE", "OylVmi;Ii?0Z0ReODTT{G_^W?j%`%s{dThzwkbK;*YES6i8@31y8nUrpOYWKzIFoo>&?np;TTMH)T1TU!EoND6XL(((lm;Hc7y<heIO-UIiJQ!", "R7P6By*m0Phh=d)b2^&Z|B%sx@Q6v`#hw^2fJ`tYN#y!;KcH_o^H!`~e<Xkuzl=W!089YxT;~ts*x97W%aJ?3w{bA#74IyUbd9zA0nz+{_;P)c", "tyl?-Kl=`L{VxEfG-J!uxj?oLDptK=ujH|00ERtEqP*auMgO}u!&_hT%*&OdaQ-j>>H*yT42=}|;CA^amSh4K!~nMIoX;LVD9ffIld1f`n_^C<", "SwF>|SNPHZ0Oh}tRzIAh$(-N>Qhjh|?!`@x`HT6rJ^pZ&@M%AYe+d>Z#zoxy6l*g7Ky2830Y~wf(q5yW;1GQi-;M>s>cxM>Oy~*#8r8UXe*>@a", "DOUa*P!8w!net~$V=&t^Tuzi+l0A(ug+K9kBGl&r3XHmAc5PyuzlK`2DxK5|{#A4S|2i|;zsXV2xs2xwF`vUXi&O9T<FL%)$MGM_)98N%KyXQ8", "ENjI`O$}@OWa6rnu8COwP>9OcbGiSR8~{k?7ydD^5@P;rQa|Hf*RE<{NbmbJz@YvKCTjJ?(CVaLy}!nQLNiUBv;spq_&ZE?PL(;I{2EWCv*Bo~", "2?oE27jN+@BI)D&UM~;h_+SMvCS^;@MhQGXj@5%P<~`QF?9F|m0B|9V)6-gi|1tc5;1n6c2ji~4WsfiO3o=S^rOSZ8fEX}~kdj%GmrH<2DXapR", "2rB0O=kNe2je4GiJjJZWc~qaq9RLbd$we(N0{$$dY#xk%wq2X;ss11YK$PZmzMupuS=LQ}|AI68NCVlT3EH&&26TYBWcp%^On*@7z|X(uS17a}", "RW+ya8gSp>x&MmY|0av|bMXm!UoV&bg>H1Zxr|bDoC4Sb11Hg6&<p+yp?K7P{v%eW;g%!F)&VjPWh%vrZ2lgm!K+0a4yyZFGN+6F{OM08`~pdr", "R;@k@pgv&6zwoE=_`tBRDfpR>X4RoDo|%JG>Kx9V?Q8GvqfK)(e~}#KF^v=kU&2-XeEv(TmNu*2XmmauU4aC6{rQZ%Y(NMK1dVBd!GK+mCH*ts", "7x{zv5PvvU8x=;NXW&09s@4HW=%^OBihzH^E`E^A?P>g5Mf!#>hBQBuVhk+*cYlhqPk!$=Ii-N{xjst(q}Z4Jfm+rnTWe2$0Jo~Z{9XJ0xYzz6", "m-aLL^g<=M!-M<>{M-v89(vI)6VcQW@LU6=1;XGFRLTL}zn?7k@IV}-hp5-jYwP^s{MjRrtbPSstpI`8^J@f2<un6708MxrR<?h_{Fsa`_zaL?", "U|SuJ7{|6t4!%+Qkt!Dlfc^^G|ButZS^S9JFARbB5`~V|KZ<~eIr_{q*p+S^eimgiNXvk58ht*VOv<z80zvbDpHDxq-CzP%9WP!P(f25TU-OIb", "f@}UKG90|Wf2w~sWI1rBp1B%pB17=CPvYpmFxRXv9sVeg<{aFKJFdq^z&ng~1z#xG02lm4b3ewt18ew*SCq#9{O9`wkyLO8sh+UNl`q{69n9<d", "zP@E@fxcTgiumLBv5i0T$2bIpE(_3;D_{5liqhApbN&zDjYfolf9h3hLFfG;z;&H(BQqb!JfvU77)kzUsL5eSR)aOYFl^?1z5pqI7az<3{{+SE", "#tM2^rcS5Hb~+so*B`~oenrrM>FIz$e}9@RyK7r#BVy-w+N$~dyRWiTfl)WRKf=pcdJAXarW)xm*znJCUM?G%=MbvIT=s;&vmvo6;OX~V9-{v*", "WEW!qd@<P{59E^O8vy6|0aRUnWhe27sF?RSCsW2_I>!t#U;QCkb!WZ?MgJE3rip)>S~~iCPN)7fhb9D_BmnV_rLh8+;sB^1KAxCg{2lm7J(_0a", "Pw<VMH=|i&S^Srg^W|PvVYDNItaxyG!~+8k3521KgoQ+~+uzQTPQS|q7%Tn@ob*e6@gjh7NBc4_!K7#fe>9Kd1A=ch?DWjFT|eV2`4PY+Ko^Cd", "ZAnc+=1=0cf79RJHdDIj%`TjO{}{(+!Ab0~b+xa*F5`EPkL3^HO|J*hs&V{C_{le-j#5R}a>PgYgM)#{jbi=OD6UWwu!gk$s@(2&_xu2#pZYA*", "<b9c-!X1RabpYXcm)GCq{0gorU-1AaMLL;d88TR%sj^dJ;6;V$FT;o5t2ww<-u_47)&GP5ZVu0Jqwv65@AF6VjsXGb@oEx5vyW!aV`FHw@Q>uU", "c6N97>)GzK@dIqV@qiK!{FEFY!`4{S%N1Y(icox;lGI%@hUtHt+^(04@Q3rL=rEVV_L(pI=F|BvkR?b+E1%>)&!<J`Z2|mi_^!I9>((QK+&=$0", "f~1$2)aqY!kvP^O+$${qzoIpqz$E`^uqEsn%@TOwPe12h0s-IV!wh#^C*na&a4xw1)zj$=0Ga!(d!4PVAPv{O+5F-BSTi}bsKiNNmsTzR$2$K7", "`BF-sWe@lZ`H(kjiKqT6U-O=SmlplSIJdQo|IDBhmgcJj&jn>LaX<4yw8*sLjhCR-GRkBPa(@&2@Jd2}UudRJ$M4`6-{fBzUSGos;A=ZLQ$O){", "AI!@?U<@sH&bMXVd@l#T0{{*He;QM_U)RHIq;dU!|0D3PFI96k5-mJk+WZ6mB&->zySsWN`3wO0`Z3n81ftkv(BS`$6`UE^^B4KEfE1j0{uO`x", "CF1^f>G)GmN5@S1{AR<ku{|75>6h_j)O;Af2U|ap!#hFMXG{TT=CDcss~_T7I9bZ__bjvjE(&tTyZ%CBq)+`ZPEMzDyx{lr#{l#?hy2-&Bbqwt", "9Hv_AUid$Mr1e&t_D-RBYv;4GypnqXd%Ju5xB%IEuBBgI{Ac1<U7!3Rz+6*h{t1Ggi{>s@BLBuk;OM{57x9UImBPoDk3^84qyG_%QUF9JE!Wrl", "j8w(`8p43Bhy)Qy2|t&^6E=LYjcsV}b!Yxd@cs_`H}iD${J`h=;1fTQ;A=KmC3(a@c>eqa!9xZ->TNyFa-FwoC{JYDldkLkScx<I05&u)3iRWy", "`$Ldl5BZtXdpKVn(QwU)8#L-jMT?bv&(*aY(|+=;4Hdv4xWnQ9%nWYr^x<^BPBLB+ui_vCe~LfK(#WlSczMhp=b{KXre#PeDL=^5J^-WmAMMZP", "%uAQ~4e?q0{}Xc8{7yPt0GI*M8)1=|hQEJ*duJX$rS#f9UBc{0`)mJz<>UB63IbUO$KWsh|0*~c89;jADd%W;ymUX{HYLM!hvAFED*q$!{K2gj", "`2E*c0sLWK53OD`XtPqM=od>{04$@i7yEOqTV$_`6tS7b{t*AAhFe7;I+ZkZ_`tk0rna}Yta75Ne-9s0MOi>8pSE`YmGk(FKmo#-MS}nUzrTe?", "Zy&<n^JO>F6|`r)Er0n91A+gD94sx@vHTVrFa@Rqm5jg0zZik3|5*k+$0NbP8S~DUe;V`lGU!zZPK*B<hyG~(W+DF>!RhByp*<XL!_t4-89Qem", "0wP?0s@IqJAO0A55t77P`8!YX<M}!-f18qcO+UfA9LeA2KDY#cGIe)D8so?Cjl4wuEKQ4F6Z4Y=0N($MEo6}X`%hdh)1@Iw5Ba0{W-9{F>;K69", "&K5_52jOR)m#06ghavoU>#O`hy<h@98~@CL{|J8;jq$!G{8b!pyMGu57#Ao5Oo6`t<@fRt;!Yy9GjGB!$PgIm+-LqsQ>o{<FWA3=esf};=P!SP", "H)F%!5Bb0e97$WV`7bsSHvbeSE>-Qm`~D)&on!d}GuHucJXj3l;CllGP_?CBFXW_|KOPV8FM)EgH`QXW>I>6;EWZdaTmqZgAIy=t!~P3M;%Wba", "ABB;B&7%Lw@tS#mv@)fSI;~<<EadWi{v${3uYV>T^g6TUL)%;#w6n$gALmo7andA9fqXv*0SEF0UHIt^@_iHhYHhc&Y9<UpzOAjTe-iinrpxA5", "t|Wj+4&=t%FsXni{Of;?I#{0%GV}S*UD2B|^?<FZ%pdY&zw#*mq95^=0{(ia`NF^Fto|t%0~hm3%^%5e4a0uFIH*>*1Ng|hwS10&FBrsXPk<7B", "UeS!8MYXnj>G%)h0n%rZ&*qu1eig^~uG-(^*VTOOU+{+bix!o@$!LcQ4v*luR{6$I$KXGmFQ@Tc66O9#a@BwnUVj8uU->b!4@dBE`2Hgpjb+mC", "5@l{bWcb(o!}{$%y1r+E(YaR4=w;73pMQ~<pM~GWMfhj)A^aEgmHeCh{B(x^if=!h+MruMpb>4Z9e%wPa6j@e;_RIr|BChE0e{#4SMeFX{zM!C", "oi2}uMyKJHM3$2~jfHJ3b^jTC;NSiqN?Q5+U(Y{CQ~1v~px;~vkXe)X%iwYRpUF@Ye*tpM6BE$3qW^;<$FM(_fJ~l^eEwktALk2Op0WNz3&OP?", "qzVuP^P}kW*u+mCj=tT}(J4Mw{O+pWg`dJ0pW+3|y&?P(DBXxI|0DUD*#C<2o9?)%@Lhkwzu;)UZ~upp{zvmjwk0@A0N?SX@|gqviDmlgV;|(-", "sBc&NAH@1Ix@>JCjyWZ&FZeIu7xM@%{}hV5N3X1St4Cp9uhMvPQlSr`KZ(cum1xcGfKX&R$Nq5Ex;gO9<N$LF7%^iHCfF5CWBDv2U(Ct+R+m2u", "BO_yKivJ3uzmoq7Kl6Z;@Q3nh!v1o<;?L)eZ2*)LsVDuQq4LB0^MrUc!qd)Qmp;gJ7)kK!C#7hBub&_1hBo>x{15~mfd0dA;tRjQ?OARQ_xaK2", "@s@tDdd27OhFo5@;JERhs}pZ8ugGLwdHi4lV0z4^jLAR>0%K3)=HPr*(qG~4uk6$L<h`|;yjuUmkLMNi_{y~Iar|Uowx(rs$1?GH_AadtB>y16", "vLk2m@s)jg@`tuh81i{PRt11}Pv&M+75I@`H)*@&-|{O)E+7Z1_%DY5WBk0Qzl8!^N`ERPBUfob|0B=xxi<!EnFI>3_<FVf;3fVCLZ|X)+5Zu<", "|2S8_gZ?OQ{Pcf>tuGsu{zP4#Du05jdb2s1hWhgPssYSsjBPmidf61oOJ-a-4C?D8g->Vzt^o(}E{b_OofVh_=`iarzsN$0b`;;60oz{heii%r", "pT$3&V;|!L2Xqv>?(J!4$iLzaf{==bNxXPwcXilj{t#bi4Gd2Ue*^iV&*%PSIurjB$NFA>|IMY!@c+q1OQ&D8=k)Put}h$LSYQ{{;uVednLqIl", "HCL9(SU-~dug|V0Rd#J+{s*7qn&EOCe<1uj0FuoZg7AG9xW9_`g$H|ENusPDsQ|kE+CUPt5#QjyIa$ez{MY}3{s15NIxv-NMIaLZ1zM-!1uMAz", "**H-Xt$)NppU!?B06{5VNAmL;SN==^{Db~Xn8U-80=ZoN{CK621wc<Qe<yYS@NAC!tNtfdiQt74{LKDP#GgyAe+Dv&3I}0%tAC3BfOYTWDmU^J", "yZoU)`2%~qi+WXyrdiXAtv{LofEB~hrEOaE{Ej`8+5F|NU*rs4=mfDYz_F6_ONG+#@Jsmm;s4neKSlX#?M<I?)>n=E{JE;v0W8Dewx{vpYeRW{", "jwXMMtTMJ+U-Ko`xnOR^ef|NO8ntSf&H(?$ZTtwSpu0bkl)2p*bl^Ype*H86{6GkEk^E)H@uC9DzvE87GU=;;VE%4tLF?4_8ya6w=ooT6;@Ep%", "O|Hbhogh_!TnmN&;@^P)nz}A8{sJBxtJf}9$ZkrN{8gXek$;k_e>o@k_#)%lMoaAD<@D?<q!0KH_~f2XQU2unIX8dC|D-EG;ma?y9R6qke~b@*", "Q+)nS$pCPZQ{gwi$NocspcH>3y)#QNwQK%p{ZEZrJsF%qM$`DJ7C(bLxcoHX&Vuq~;1G8oKb<BP!!uNsu9tI#K&xC_1n~^ZRL}Ah$h%Og$373k", "MdL5{sbV^ZO26W~WB3R0FT;=e_E-TQz~FH+=UjfF`J?c}@OEpn|04Js0RPEW1u^gNLr=!wEV!QJ4*vi@;dXxyf5sM-kp3ipBW%%_@ADV&=K?Pm", "(*J@J0v&c~@ri%VTBsVQzw@qw2(SEtCitxWN=B#oSNtI7;o$#>19JSMP^M&=o}c08v;@T4U(-y!`Fj1($Ne#<{QfI_>DxaEef%Pm{I?$Rid~|T", "^~-HP-@^bpf|DD=Y5ZI8{3B~aIHJhUv&{f*lDrS~{}rGHe--D`zBeg$Y4q*>)}08s^736?3@_bhgZA*ghM|9qd}VLl9S<NJnR2>50H%N2&HDns", "M!)9@QeScWif@YyFY+q?|B+j!fgROs`~&W=l>Yu1#@^q=!YZ(C$=~Nc2MhQ4GXOmh7}XyCeg9>D<ez_x^m~Kf{C>R>E-VlG8OlPk@R2~N{}tCS", "H~*4L{Ac(?)05iyO3MF=4syJ?e-(PC@JWNVukvg^yt!YmfI<8Q0-9me%$fc}W<|=v0AZ~9eaABbss2s@_t^eWk_LYQi?K0wRo&2C;_3KB6<?p>", "Bj4jdXve?J|MWkCpMQeg_k-W$=k@CuAH%?ZT#3LGZgPHHZ~wO4)A-dK|Aw#JjW6Le2v?PjvtQ1<{&j2rUM^-32Sr@D2c)ka@nD}1rF_N*{vPXd", "*c8QU^<O+#w6;(3{{*CVXZb6tveCKx;aR=A#tZKU=RZ%vP3hm?`FwhT;eq{AzwzVm)w-_-?(5z=W&ag`T&;hNXo)jq{$8v8m;N$0<k9YErJvRh", "073!HLnHq;^CJ2%m+O?z{OJ5B*@t@ZPCw$ZJ^E?<FJHRFPw+VZWk2!z>FMwC2>6>5sJ|<Jt-p3XC*WVm9n|OtXTO8MqW@{X;XVE_WBw`p3Q>I>", "vo2h)j=U_X__yI0K^NikJmdJ+6s{P|((<h+M1RW<1Nkxd%kqePivJYn2O)sy71xv~z+LhGr}+(k<5%vj8-dc_aBm<d;f6o+GPn63e~KOc4=cY5", "GNCcQdI8ga{&o0V?*9fI+dLTV)zaPFP!cXX4_PJ8>HLRWN{baD1@tq3ZhV%h=AZc${A&;V_?PZ+D@*(fbvLw2vaqCNrJhx;`gq^@f51`n9RFS|", "@npN#SF1Iu{xPhsg@4H7D}r{eIoH;?u+UxpNj8Q9{tk=$SeBNtukjLknLr$Q{r-XfPmP!e+X|ieHN5rN{x$pl;vxiQc>W%(KZ6PK7A$|7yZjH|", "d;R|z7-5^eRSw#Je-#(Z{EL$|g^NOQhCh=ZnexpaNV;VZ$(uGs(zRCB=Kt_N{8Vo@w;J&Wi;Z~0<a_P{zvnOAYv=jI6zKkF1EHw9)8(zKkIXN)", "?ym-aO10yFlJlC?Q1|!zSBlb}nfzi<!}#<0pM_7d9+B_y0_*s|Z}u1LH(rPH6g&J5{6W3{g^L^E@c<}!SNI1%|4Icwh*$nK{v-<jM!bIpsIDl;", "Glk;H`8%#I5O%#ELk|!6QmG3MWzWJ5C0Bor1oU`001Sum1}KyHx1VJH`Tj-w&4125SK+VZmX+E36}LP(KV^oy4(s`vTk$5)zk<{JKbin0)z#nU", "&Hx6>cU_OGZFN-a&zP-wf&h8sLT(tLJayBoyme|<pN1rqD7cuzOqb{W7XG;YfUrz2KWX!uOaONy0!hA=!?!ZvOdb!1ie=#qIy^Nqe<gm7an}Lf", "f19JPG?p*C{&TPRajh*K$x^?;KZ*ERtAT{#2U%~pyFyA`f0Y=kd;DB__-6i0sCW1=fRQ)OyS#Dn_mBA(i>LGY>2u_QfOM?Px;K3qS9~gt;qd>-", "`mCcPUT@9+XkEctBHDjCT2?YJTcMSz^!{_L{&H{PAC8t6dx$(4ulg{}c3D`^Jb%EyokaL~!4<$3asL>DL$4pn@WbmFS6}n5)pK+Fpnw=%_*$sX", "sa$_KOh+!s*4f&&{Oj<?0UrDfqe)siza0IZ0<nJ_eh_SsB2gu9V}bvSkzE|QmY$I!|AOoMbx5^J$x)?<NVf(buMJ}K06C@{9vS0qFDn@y`3lsn", ";1e3^%Ky%aq4CoBf4Tv|NPmO_ozK>*&bf5IKja_N^;b$XwgN$@Mc?pYbYUm_)nylh3p5X^ZE2jgisz2$zJOiTQlImpqz)(iSh3^#70kOg2J6T2", "{4M<1K#ISN!R)InKhQR-&bNPx@9<l{fj{F7R;uLJ{ORKoApVh}s3h9|k489y<EfI<bCv&s&VsS!pCM^~Muw$Mm6f$h#8WX^c2-*%fI<A`xJu_M", "LEnMbT^%<A@vRraF4uS76{BC|+S;{n#S3tT5KLOX{LMB0bdLWei@P|k!c$D=;HIbidsI{Z+WEkn&*wKp%GbQF#>FV_j$ephKl%E-L1+QY>dy~)", "{r(I0c2@reKh8?S(3qZ`<M;3Qb5+S-RWiUBDleab;bn(7rF3QrUwGruPqAEge7U4op}Q{$AyU9QxBI}8R}%H$0Oonh;G~aieNyFrpxjt&E25bp", "{8U|LnI&`q6^W@FD6AU~uK(k~Jr24}{MgU%O+H?6y!`*^<`bXb!A;AbUjG_@UN@a__xLs>kMHv;_SgY47mb7>0;;3hZ2kYU{+k@@0EPVJF*m<}", "L;1lm%e&M9C3ydzku_h3or^B6T7X<p!U;_gKkx$6R@eB#GWCE_?7YOkMCtQ=f;k{;)u`<k8r=DcmS34oUKgSGsaM<Q$#}|Tt|y!(%ZL2x!+*wg", "{DQy5Px}t5@mKKE{34vMKY-pj08&Tbjptp2$%|@R<Db4iE+USH{pEli6|<<gCC2u^=E#tL-z;v=_)qa-$uFn#w)xli9rS2$aFofHtBgO}GC3TM", "M67&ruUiDy(X()uBRwdXzrk_;8>{?ADVG7{7ycysblsxyU*ZglAV#ajj64iK6;JRqFW{?@1FT=ivuE)3siJUS;69d?Q~4!70m`4;B>%<&-Zr4H", "X&N`nX>Kp(52yJp;*;PcS^5FeYTb+1`5*}|wcq;-A#d@E?dCB4g(c%n{rmoPH^Yzku9X;t;ho5C?5fmjCZ|-Ze!R0G<NEk`1sPJ=-h)>-n?MLw", "7-<WCG6u(jQoqhswvCFVwS9CHQ~ZNAP9P9z&Q=UNuVVw9{1+PRqy)(m<i89~^uR~YfWc4*ukmKMV_I7#CA?q6{s01p_*aB9;)LYq9Jfv1-O)&=", "XYcc3bxtw#{r?ol<12rRw4cSVy<Pt>@(tRprTd_|$Nc1v%geUEKj5!_#WDO&Ef|r8i}+*da^$P*fm(T!?7uyI?7KSKEs(xg0VG?AxLjWU_n}k;", "Y{gP6)u}*@8hq8u0lMSZ16^O@@iqVf@&6M~q|YKmZg2S40tHxB$90JwN^5H>s{B3xko>X6EBsZT{C_ezC9D%_#9jV0%iFuZ7K&Y;z+M#N{RDJd", "3;>z?g<r<M-Mw9(h9FmTJ0HW}$$+K+SFp|>0R-RjT(C57bN!oTT>v2!BzScc*%T?0cr!Ycc6_?=u%F+I1_;NHTrUU#VB3VlE>@@lOx0-Sm18ds", "7TM&?IO?_I{}WH}Q$N66{3-n9e~33%!f*Knzk<C(ALjw4cjx5K)_DFY=S6>v_!@za;aR0)&L9P6>Txn3@M+*C&bEGr%C0|o0f+GQ{u3Q8f>&$5", "#LeIF@!cit{?ffTdwcxdhwwiM#<93>e~7p%Fiaw{1&g6qap%pV{7krJKqdj<55o*;WW<LCA`%R-&*Lip-piz=rMuu&&~<w8z<LjW`2||q&N<R2", "8mpZ@KM^<l;7x#YRH&QZ0Au_e(x06xe+XCkfOju%7LVkFEmK9=3h1b4{09KM!T8J*hcS9fe~$oxPjiW-1TV)o;NMGN>>tFn>lEBySHH;`K(+tp", "1@OK8qN+DHDyLPgS(qLb{l=XKP73KU;`0;^?(B{F(Eel$xe_D+4oxFGqVD%VwHI_Bc*b%Hyi-e@=wJasC&&DOL9?MIRC)0Je-fxg<M=PcNSUBn", "yclBs(TrTYU(Pwk`V|}Yd_SCCtG~&(L->okpb9Bp3ME{<6PrLA#FLrkMaTHhyZjSCKgNC)@89!b;_Kh!G*+!&Oc#Xy;(rYz2|*hL06heH_{ra|", "N`O5h)Z>Zx!<$ZIo^j_IZcwRD^zf`zIt?QSKf^r&=HXJj@JInqk8o_SIjj7VcO7J$Oi0J^{JqEgMj>li8vcJe*7f1c@A0eK{K@zcE|&ip7kF!R", "{x1FhpTwZ*&%nICKRg2q4IO76{t7M-1PlNql{ND6qN;venztA;m7|}*^Z~*AckE&}A_f=m)yqKYc;?y)-{Rt~CmK721phh404bW<_xQwP%h@mT", "o#E#nfB4h>;zy^g8GHPf{{(CQYqJFLh28)*+7(a&__uzTtLrjvd-<eRan2wcDb(Zq4SDnA7}qXu{+@CFB{FPpPMiL8Xo?m7mzDw2J{N$ez6ePJ", "gu#xT3FD4H0Oh}vNAg(!)A=<^X~3+XS@;+5AS6lnc6-7=HTFXDw2O?_Mc?s~^Jc&Nmtb%|FcH6lDpUeoT|4n<@n0|lIltxb$m&er^*P2r8OQu+", "Mz%@+eqmjM&*I{(F&BTnjH~_?K%e7V0DN7v3itTTY`y&cpc6}mEavuC{Qh(NAaKOKzrcSN|DWH#q5Ly=aAeI#EC$ww{w~#q{!ZV<Ms+#-B+CB=", "0^(6F!lhuq$u8`J&)}DTKj48w5YOT6f0A}{xc`Hf<|1FkjCMj*EA@V_e-=pSU^<8t#)SWi|2j9nT@T{4%d!3de;`48oLzzQ>;QB+j1vAgc!cWZ", "z01@B4ws)Jzu}Cq_aE^~EiOOhmw$)W{%IBP{2>5_Ul{PaamD;)yZ#AwqyP4t8hM@<JkK-Q&$I0F)9m*?^?W~%JdeZbKa2GCPyOS5|L^Ai^#1Su", "_5Z)u>wG>hhn|<!{CJ;dxgSTd4+G%(L(up<?|<A6@ICjv53AMCJrCc(Pm{#@6U6yG>i<1Y`@Zj6yze{iZ`=0$m*e@pnf800`naE`?$G_f+m8Fa", "4*kDx&hzkS3%c(+p8LE0?F-%?dL9S<538Z*6ZrZ+^z}YZ_`EN(zOO6Nuj|JCTl)6B?)Sd$^}laB|L;52`9G)R-VcM|e*PbSKlh#IpC`ro$J+w@", "|4e@$r^)hupX2?%|9|fPZ}@-v|Bv|p{Qpn%zsLXI{lDw{=l*~DzuWwO_5aKK|HuD-=l=imzw7_M{(txU_xAtCzvuUV{=b|3@%%rl+x~w~kMaFK", "zlZ&Qe((MI{NLO6e~**upwH3vkJI#hN7?#5L*)G*-qk4hpTqxu|3A~fU$px<U(51*U(@pbzt{Txe{aqH{NKCxz8~lEZ=3e_d+z<d_WQl>|Gw|r", "`ae(Me@~P6e=o`T|KHp7>HUr#qkz9B`HmF-J};}*eV-f;@V{^tc;DBfFR}IGjkFirjjy+6o{ri&&}YK@{bcR7ZcC}Tb;fN)F1ALZFG2R%fbF$y", "ZaGm1h(c>?wwKW6@DFXLTvts-UzlrX+vjC?2#7Qm$HHfR*aw(a#^iAMD#N~B%n%6#?X>HDI(uub!wMk9p*w3^z5u_0`WPedJ1qlf@zc^8*EM;o", "?X$Or@%STvLLZ^`w&ApXAY(l<)S;opCg;%5{v=4i@c#U64QiW5BnXeOXx|}}eM%ai8a?n1F%R*CG%eBnJHz;Y_4dHlH^8~}ALa-Z%XEK89S<Ay", "K7wmn$`;O}PQfBJ;iIM|z8$yx_Hh0W>2q%>DNG+A#k<6*BnH7c!J*mMzwUTw$yWAtVc!eHr^$xrs(3Vp!lV+}aMtyj$68Dc1iNjaDtHPZneq`>", "zjV@ur_dt^Al>Mk>BDQ;1i({AY9qhJt-CyM0(1llho`~Li2NXUo5qc4hrdzL=E7ezg~CD8?Jc*`&LuYZ+y!9S#t8o-X-+`iGxB=akLgis0h?C%", "53TXR8Vlvk(FD7wWRPHQXXKhiJMe<q%&QdgB;91+rLZ`7{$y9G=@Z@vP#X}Vhxr?A0*8Htu!yPQ%}TFP3gxgU>eo-09wA=GU`=iajq>kT!E)|B", "ax+D7jizWa1p<uzr+XUM{h0@~VXcEeem&y+gCOtrZD$?7O^p*v>8#KQ+mxjT0YSe9MEN(&^%*Z9APNrGzYb_r3K_LC-$L7N5l|o!E6=ieT}moI", "2o-y8z?y}~Y}%S1(Vu@Aln6C^6UZJ%HNjGYEn(vaf+;l$|26=>MGxra@8FGU9mclvdXzszSPOzQ0F!J_F6;>|@!HG4@1_%I`Uu~p53n?*c>qBd", "Axso|0dyzynjn&z9{O$oc^<ZHE&Q_@@8#fWm1qs$J>sov=An|JgU<*x81yY%lppvJAbx-?OoIJ!zF-QCQ~;tcj0#m`#?i8PfN=;l$3FOQ89&O1", "KA1nq;0aA@FnBHzxHHeJvv}Y=78?)i9zR+j(A4QAphx+;dEh8-7GT70RXKnnh`>8$D{vpD(vvgbj@*AJfKV+)$-hZx4*ohn2o<w$*LMl@EWi=r", "z5MHD3#d`a^sO%V@i+z@dh=8l-|>S{e;FU-MfJOfBKx85nqd$LAQZ%HU+^EGe-PT+QTF^F2YQSmH@=Mrbo4nHKrJ+M!XU_BD^u+v0Vnfyr+@IW", "i;F=39Ya(jfja~I-4BxR2~cC8QTk=DCR7LoZ`!R=z&*@x|G9x@GO+IYWBfEk2?z%c%YZ0ByLKb|A~mAjGH_Tx{AU6a9S*PY>+3BSo7JuX&G++-", "PvRP+@b!t8zlMwN0Jdt|Ya$B`RW(5rOby?K-^1W4$u2Ek#_!@qAQ0fc=7S}8SpF6O-TWk9ZxCj#R3anBzkemQO5?pbzhQF$-lrL7;g$pm5#{_m", "{%vvP2UGA-M1PuKD*SHx4X^1Al)oN0uvq!J{!pm^4aWeQLRs(+3x5dS(Hu#CsNs}*KaQ{+Dm??{`o`}5Da=^q07xuAux$Sicmmi9&NNSVKTaQ?", "hxw0+0EFL`;NO8hU*C=w{OFE=0bg<H+&=zn`6vZ^zljhCh&<npe}^I^G5#^Ajnh2;{7YrOpSiqaY(M1*API5t{s7SO{OEvOJ!kQKm@{Sg_=|t*", "pYP@4TexfF2W%3&5I1js-p{{*77MFX4`s^8m=Vzb=r8%d=b_+7hKAXYZ9lArgJ`k-T{ayo{z<WC0FYR*hd2Y40wsQ512a+c08#jr{9{5U5li?T", "AX<Cy+wcbeKfyEt?f~i*OF6I6UMpS|nV0!6!U56<{$`KjcK#j<LMVIB3@iCFkKqj+{t!SWz*y*5GH3mhntOlnsQTNSlI9}+pb4Li<3|tp3L$lG", "_ychN)EXTRBUs<Nwz%Jce>h8GgU9)|KS}Te$u&L+1EuOGW&93GXyLvU@RVwxznF4UAxHI@y8q>`-{nX7pcdlN$B**?ef)mo6sf<46&{3M0+t>a", "-T`ZP*4PD0KnrBQ>W?fIJQn-k@x-Umuck*2F$^E!H>iz&;0kx!<7Pk4qmGY<`~b1?p@;QWSs)WP1E`P;wote)wcp8_Z{phG{LJC>9z6{k$M7HX", ";RdPC0RVFkq@U#71iN9I(x1if*bb}k1simC#sG4^7zvX<m-8z7ozX4t#Emn?830Xvr?K3AMER&YG5!FccvJkt>$7H|!Y{@T2>&0CWVW@iKg7Xy", "RbR{FvjdGjAMnHQ{8^-GNN>QK?_bIg@o(8`G$-9O0zD0Beg@BLwlRPyT3(TI|Iq$2{s;n;sqhD~`B*PJ(=)y+fT?{br5b(_g}@f?$!O+31;ZwE", "U*Haq!SiN#Us?Wc$$E(XU@q+0ARQpAV+;Jq{}5;9<9-(r%tx(6{3~<xfH<SOV;p~zAV-FIx}bpaSl@=fZ{gyf^KZHtmAOyhZI9|tF20k&rBCy4", "_PgkO0SOON(ckd&2=4z3|1{tZT<%>sJ0Ssd@gh<Q@nTokf5Yc5C4fXJV4-4@6^;OR2Ke3&e?_0+yKD8ARsz%(DTOw<-LMIuq$Jh+pM*aP5DA`q", "B_ol(YQtRyKoEpc#AsjgQT)CBumimS@zfXLH5?x4fkNkc--W-M`+i@Fe5DUfH+OgWzs7(h^Y2kxKL~!abW@FZBm=Jj!!I2jVwWsGfFvlPW~KiR", "U=Hi}*Xt+I76CKpc}e(KC>5LVb#*%LU=j=^4n6$qSe^19XZ+91PXI_}pT+V7*Ecp9m0A7^&-`2emOH~j_&?yUk^ql~*Z~~BeKrg959W{LM-k!g", "oa#J_bFl2#TU>^tqzt5)Zr%P#67FvPnVl+sfJqi9!ur0n$<;T#BLQ`vD}Op8*cF`opc3Y_pY~Ez_Fv)gFY^cDD_31)x(YLaRX&Gsi#PcrEPsdJ", "y^KGQ&v-NPr63dv;DiAdZ>#1X)_oS)um^Aj`GuGH5nuZ=5GkNu_}c;4x_%TF592*5Vsf%?emW9n|ANrIGW^!GV73MU0D0d2+_L^3k3Y=DLzxWs", ";HlC9{|eciaQ3#a&;-RO|ILsB#edDL0A~U4rvM}3g7ypf590#=cFMP}tc{C4fT(vR?(Y8|pFlaSGhBZQUtSFV)R+Vu{93>r{0q>j3@>9T09rvM", "F<<g>4cS@S06Kk?n01-t%Kn)@S2x`X^E1csi+KA?I{=nZ{%POJ02H|Kee7R4ImYaZ*S-MY{MgB(^fH^hf5&71fF*wyEloe0fQQ_O_=D()`Nr|j", "7JrBry3A_d0;s9MG(ahx?(XmVIRHLxW7!|fj{TXrk$i`x3x#CekY>E#>-isz9*sM@YJbYuWLNk;QO7a_`71xf#2+zh{!RE1vVImNRWTE&ZF)V^", "PTsT0h{%G=_fJWZ0TsR5b;tRX?EXjFg8qyb$&d;^l+rIaqykvUByVMmm_e$5)8vi(Z14c<fgbFwGSNIyz^Ex6XRWu7fF1Gt+OV<T;9$SthyjMT", "@AGay1ESvUQ=b7Ck^=ju5dLTm(|!1U*baG$x`cj9JpW}k_yGvm0O=S;AI*P?oBlJu@LMPWd$F(bJMypA_<7gD>)2+=IhXK!+x#DQ;@iK)`0KE*", "c_iu6aepv@fGIlXj{ZSVAMk0XO<QWo)t3siK5Enf@54vI0Lj5As?T%8Sni+6pW*7foX?akDl8YleHM%S@SF54+aLOQ^LO}KTy7l~8j{cB`I-I5", "7NEQH%TxhP1;CK1y|Ymm1Y+Y^)d+tE{37;l%AjhyV*VHbtNv@%9zy>%>U+XuiLwBqFk{&_<|Q6Z9@>=lVwSh_#82}{oPIjv?oml_S{HYTw9t3s", "ecC`B28s2S=@e~$-^l=Qgi*eat^hf3jr`z(+)Z0T=kt{fjJ^-)tqf`I{Wp=UBRvm6)=f5g{8^75KZCcsC8ST%Xx_B{N&H3Zkg;lk=_!NH3M`Ly", "2dy9MLEE7i@fZh6{xL7|y3hE54@3bcnh(OvsBBih`bGGePv&4>N9fP|)bw0iEq(+Z{0dHa@8OMoPvAv}_$2!GF2e+gr|Dzx(AeEtFP5MLjBP?t", "lmN7Si&ygjSOL&J9oWqf-+u@|0OlA;4K@5u#$VvS-I+__z!KU}9>iaZm5Byz{~BUk0S?xv#egB+^lMn3eucVe1fR^&l`r>TCy~v>^ApeG&DCu&", "ui(~L@Zg{YpU4!m9bjIDSNz*${%zM+<CSXV0+sw{;n;SIrp9i4G=Epmeq?tR!q4XK;GUyDg3QzO(SA+&rv7#OS@1XjSAZPQFf6eo(t9jskrc=-", "O@2SW9{mac+4mRo@t6Eo0EWv|30wKLQ*r30#G%=0SFk|e0A~f|i(kyr-8LEd((uWWA;08<Ld5~b7aG-3GsFOl-D@%abN?7w1^hhcG5;rdW(z1v", "3EoqsY`^5*I0M}^EMY?bEw94s8~hczbyaNYx&Y<JZe45n@psRjH&!cKIDGzWr{>^XR}qj2Epr=XAnO%-&afodGz(N;3_8vgW5D%a>3RArCtvd`", "&;0)U@gx#JQ}`Sg@Mirc2DQ~|&Bn9&E=TVlxC&r;?5K=Ya9y5P2N#eBl>W<BpZE~~F8la1@GUCI{}-=u*?-Nd<0Ai`86VMa#NW-<ei+f;Y-zf^", "$Kg?jei(Sn<`Hh10G0et{TL1S2)!DzSQ8Nbxm?SAXWOiA!{n#|KgOK@6C6!oH?eG>wS9lgk$=b@UyRrD^Gmu-znX`SgTHZee}F81SwH7S)QkM&", "^Y}XZW9D8~E&E;`^0fYNG5T2B;UJPGh5Y^iS@?kfdnjAbhwCfw9LjITVPSv7YZu~Hhx0Y%e+V$7a@yaE7oT-c=k<En9R3bt<WLGf=r-5*zk<i+", "FXsUv+N^;4O>hbGwfr0bEu8o69rqH!C|CzyudncU1bgs%|CwVr)nAUZnExfuxU~8!oriOpNGIzme;RB6UqW@3Cz;`!)<rrG4r}?OFT)xjvIQUo", "m*8GVfE;<xnE3{FCZG_%0Y4A=GX7{v_t5vvU*d1!Z8bPtvG^C!ch?i#N*fsd#?Ry%0!YxdErx%ajL6Ec%)kg=wBPZc*DbI4N4)+tv5$F_0O7{?", "{}4bV+kM$3mS^SUAAdUQ?!UnNe<l1E!ovD{qx?zl_ZHXil7A({=kiyej(>spwrc!mn7(z3IQnn=fFsR7^^H496Xx0<&n^HiW8e-~dTna|O0UGp", "hM$CO{C?}Z%&->?^wjZx^wwxe?fS!!0D>pXYJ~q5nnHh)Is7F*O0H-4uaZU7U<&u~lmSQbtN1(lX|V3=04S2Mf3fqOHnNMF#ct>b&3+APHrap4", "k3Nlm5az7FWIwFe_TW)Z_uy4J=lLKA$;sO&*YRJBQL1n8j=HrN3yAfC9M|(sc|Z$*0S|#vEnm!n=kV}P_$bbmW{dtc;7WBnq@Vd0FW;=M-@=dS", "{Jee}F{Jzv0ux%|0WJI(f0K3U&adBD0o!vj_<t0}U_79s$$yk3F};7yFYveXJ`;ZcKr2`A{%xy5C&?HBHZ?#A@TdjW*AbwfQE(q5{F7Pu{uF-+", "l#xwT#fbbUrTu(QgJ2Duf%$D@U%&uE#K-vK|1UjGcYhFiAFZ+U{S9Buft2y%l{t~W68?WKSD+HVy@)>#U(G2v{M>O*6@NH4OEp-5b!t^lgq3;y", "FQh2)0rc?yE-b%<s8_@KDc$^8f96AHG-vq={W#eAh4ce>t}R^%J&cdq$Hrs){F#3lt~&_loSd95IB(<(f8^aj1exrnz*aL~zvdg35$~X|>--rm", "d9U~p!Ro)voyC%Wv0~M@sMGj{#l@?tv_9EiQl)f>u>gZf`5%d1z#{eobDNu=SMYb>{yEeFe-AaYW<-sAP;CG^%&+0}UliEi&8vGZ9M|}P@U>s&", "Z?g2CZ!dn7=GI-^iT*Dx8gaD>dHxB9^a#JkZOe$|%>G{ft$z>+PN(r^gz43U82^d@C&)Bk{w`}FdT?6W4`1S~@y}1=AIvl}XTnC#_9oN#q`xCZ", "7XWeZ365O<Ohx>Fq|b`NQ(fROe;=kfXS0A^{wVq({O2<)lmg>fxVHS{f3UMK`Gf(}f~Coi6mqLdzYOdAQ?);r=473s!roo4=k_UEh@M`q0<Z^h", "f`5*XAMjty3b5Vhr=Q3_i>hlp+mFJv0D{f|@s$lK{Ab}=$p9*AG#6tF`I;;K6&5M8TUL~+XTWdaxal+azmMI4%h0;F>PuKHYhVX$1oH?RIZj-)", "vVX>a@v5v?%mAA1`fhJY{$xNoC<rxG8cY0{`KJ~C3+45z@T&USBls`qq~FDNAm7c;G#>q~AK>!303Ej<55SNE4}KZoD;$acUIXj%@cM1NpZU<=", "!5Jl0#91z10W8;}<RzOte>WGb3sYP*iU39Yf1Lhoe>Lj0LV_PgXmJ)i@t_H1a*T%`4`6>Bx%bs<(DXBn1em6#JU@ct2;cH!;OW2QMfm4m=IgKE", "vXy$zYv8}e^GTxrvnZG6Ohpzp%K(^usj2@af`5rA$d3M!3;_-J0a?8K#Xp;fejWxG{wPV(<5GW!rv73dtN1tr;zt1B4iucnP!5(*EZ6zaMf}qK", "kK;nE{B%iu{gr=`!k?X2AH!01gTDZ4MQ|8Dk^oOMQ*tN#Qz9|EIi&zRGBs-de+Nzf@u3i{5#U#c#j3>NQyD(0qc7$NmMcMjE0dS<&{cu)&!kJx", "@bsB=Px&q{{{H>|6Zwz0VQen#{xm22(g0@Te>zx3<}ZT8#dze;arjy@S-PMH;rx-4Xw2xNKqi`zH9ro)nN5Eka+a2VUswSt1K0e5qMuz_`J?&M", "_!c+Au(#DQ#oxB;kInlVoV|QMV=jPlV(g)9ocOq>(I7=I{who_{NZbB<=_sTCq#}fh$245R-jbBCV!$cv47cPqx_7zn)6@bpkYQoUB<yb8T{Qb", "CEvnj6)AV&235YSs<mA3br(<qcz*`YU=@_fFlWN5tH<#C!Vlvr#-K^B>;4`9;T1sQT7;AU#(GQqL4TWM^6*Hmh#(XXh#@6EJ9CYnvy%37#+1Gn", "4GHavHUM`n&%)Lu--d+5`7b}izvo4-)IzA~UcN<DS&OY-dY{f?m;;Y^{LN(r5&sy+8@7K3n16^Q9sCRV1o~dxe*!DIXcOIGAdPJPkyZe6s{b?a", "`Ir_S`|tx7HUS6mz=#5!5i|KLDy528Z}Mi*{s`4fmb*P_U*SapE?3Ied-&(`ee~Qqtv`pG7UL%uJdwvtV#H74z7Qobu&B;N{Bcg#^FYbDt*_<x", "AhXbi#nhIOzs@0|<k$G3zQIjIuT4Nq1nsHQl&XIk1TWx6e-rR9Uf=^PgLhbmBltu3sDR856BBYl;6+3o;RFRI_|L~GXy)}>Sv@!S;R??v|C2SL", "X1~s+d8s9@2-wP|-!Cg6IsEI2O@GdQ@Yvqak$oS8IsC_fZQHAUTQ`3kukvM5>yP<(YT*_9B^TgM&Hooqtk?V~H?Du>s&nX9(pLUn*a_w;x3xN2", "9QMGqI~@$rPr$m}{XScbxCocf0Oudft?$MgLyhsjb9X<Sj8p*T;A3MDJ5^OY5*Zk{DK$4BcduWqbnl}^$-fN%%PBIyHUNfjSbiRU3;dC^OCtX|", "*!~TZ)=cc`^{e>8yZKQ!@fz1xP^j^T@LXaMzldL_qhodrb&~1o@y(n3n|EDb_(5eqh?!bRa*QjNB0mo@q6?BejnjMz!oz>g{s%U1Q%~V4{t>vL", "GQIi^llV0Q3MPmH>c7B4;NidE{~Xc3;~=9ozs4T+^4cw`{JoeAB(wm9<e&0Y{G(W%p?Untck?m60D*Z<Ckd!<2L?@lzs`n#v0usJ1E|@#T{c7*", "_zFM{D~qq<M{J3O2@<E^4uN0eru_v#|2IeY6h{f*3jemi__1C?Nz&<iY~S$)-~>OA&Hq2T7>4G`=i>SR{iX~2oFHwBFXKgje=0RRH+T83H@Cl!", "#Y@u0zsb{o!+*!($4By+umKEjoBl)xTB!%VZ1+$O%lR;#Lab;_-@U|G{~AZ+e*PfM&<U^RSHFlGb??@$NKNnH6Pud;#Xu!-VY$EJGTG!W831yB", "uA}%7>--xRAH-&^F3&%SGt5%J<5iRXpYfwq&3pV3H^0OdPvAwQ$T?5H&A0e&KpjTSmssEMtX{h6<%_TJ0bXlS=lP@-DoOu2mHrEw9hJkXe>SW9", "_>ul;{1@VfIe!K#Uj3jOgg-3Rje}<YnGvuHR9A?<3Nu<cv2}GwIDQclT^D?Q{sF6hkNK}v{5{4egy1CoSSRs=4D&I3PX?=RKLKteFXWCpU$|<w", "<5%&j1CKTF{~C)_Q=}M4s0T#=tp95?X(qt-zZcCt=N*ndkcUIQgzUd_O$YhH|0istH~a|A9*y;^hg_fspOc64Y_h7H#kcTHtO4MTzr*A7xc`UO", "Ka3@(;9KJo`M900C=pX@12x;AHx5dWYeuECRRFphv&z^tU&VuAC~#_g3CIQ2rjH-<x4#>KjNkG3V^e>^H~bC018(0#6O#TiYT|2`CBLkf)M7OL", "%jrk?>a+lqk3+&{3a=RljLQl9+!yd800>V_vr$=NHoqhMSz_}b7S6vEozDOl0nl%a_s<pbgyqQ%3HiJEa0Rz3P>FZr{Q!0GB4CY=k@RB?35PMT", "0Z1Jx`0^Vn{7wMqM~nd;eyV%W8Aq$;z4Twj@m^r=zvK7fDZkDcu+#Q4aFhW75lgxL{CR&9k8Ajb{&Y809>johXpd#+-{ANfJ)ntn+CUBMBMe)g", "x3@OCRq8MKR@smmQHaK?;Ry4roQ{5PRfx9j2Mn=P?9X;fpq1^7vwzFxpPT*>oe2LGs;EXYR<B|;<wX1GcNsEo;kfje;sCk~#?8%{@=h=XT0h7O", "3t_Z&NwCkw^ZBO!O_A}(zl#7v{!qqO-_Di%_59Gk`CIVw&HPQcK)7t+H9vnCCfrZ#Yd*XF*k_^sPYwS#gJQAx%Jd=LoCBAk^x8as;BA0)!i(#_", "1m#bk{%()*A<>PJlr)^n&Hn&f4ijd|>%ZpUvcJZQN_qTacE1f8w@dE?-=aT>KnaEQAM;I{>A&O;gGF2zjHjg*$C3ZUx$b(Nciyfi-?v@QzxVTc", "eeeDMeK))B`QJO|bG~=>_rG`3xb9nnpC^&;7y0&ineKRA?tPwTeqI;3UpMXjAGY9l9qWAD^>94*K96c)&(q}oPx|=2zlZ&QFFWP>lf?Br%Jja^", "^FPmv?^k2wd*1iI;qZI!>3yCjf8KYsAE%Y)$Fb~xk?emT_rLCkzV3UTAA6qrW61ir^?E&zzV3Ve?mLe2AFlJbgTVLRd_J#N{yZx6K2MXxk7M}p", "1JL|F|9{{2XOM6M<>`1{<$hk5ecrdVpXb%<NAco%!1}o#{k-oFyIEVd+#lxUx2?;3?b~+V_i^91fge|W;P5^-_&pCpJP!lFS0nKBzW=-*?riY;", "N5TKQ@#=h^eckt~-#0D$w=MI0eg}Tt3UJ-@pdrDx?aO@K>hOF&b=~(vd%yR~#otZSH%-%aevXfQ-nT95&x7Z7Th9Ky;re<%@PF<H;`g9o`F&oG", "d*LV9v&8;A=JC9*{XH*h0(ZU0x7&D2Z>{ye-`o3rxBKb2gW&t!>vi4tfB=3E|6lrVr~e!0cYEdk_veS*+D4x6e$#o^=eEAxuWgtA&13DiurO%F", "*gQTR&=@;>lc|@Q;{V70v;GaO4^-+N2R{d~58$ElgmODWzh)mWwkYju-i^T{x5#*P)M#Y6b8nDIT3d6if9MKhUJvQJBdulYwgl}LE}K!KF|%RW", "`SiRg=P4ptxIl^5vHuz!zbr)+>IjP2_CNl!(LMCumFzn$5~WFt5{y8D0tBeMNHY*#<DPX_AV@JlR1yq8=jxp!ebe_oi91K`?(L5q-8_4?yKd3$", "cDdN&<m0y|Yg)`t8Gi2%=N(m4eUt7(0%=uFy{&J--uAtw#-3*D=LyNl0bGu<?c1Y|{$Z3>-%aa@5Q>*rU`*P=##7^lPmag_CfgmG2HyOgpm=OS", "sL{mn1ejO(q{fy&?lqO~*BHJ6h-nCHtf=MBVgywVq1mho(yzf!pBij+WImg0SwC0Bc)<^u6<iiPSDqh|gy|B~>8ZPMPsyVl0;l>guBion$JA%A", "GIZ&ajzCE^FZ=uZ=Jn6uCJ7?3zMS8Hls278-@_07Ww@yQ7<dqEyzY4M*%oZsnlZQaLv~Thd|O7cotk=zuHP;BGs%ebzW$gFX3d_yKN{=T^QVs<", "9yyE!5SNFc4F~Ye%iL`ENCri*{Gzcx1o>tn>DJ2l*|?P7<YavEgkX$l^NcKyayX{*rB}BdI%>4RY+E)zic7@}WRb$xW7Yt&r~8a%mYy%CjmJ#a", "Fz_>@xnjl61cE+X7)QhKLOv<*{l{0rRLCT%e1%GtQDeb6e*GUdzG^4eSMbB*ADaGb>~SZcGQ#z50FeEpdH#&DMmN=~Qm3J(A#{Fu&&Gq^WCv&4", "=HOtIg*r5U2fxx1IRJd<yE$k4mN=6hmNA9Pf?&au4K#RPat+Y_$X~-);c=5C^jlqcX^$EH7W;hGci-Q|4r`q{K8p*27A;$~imlbF9~XCE((y#Z", "a^P@v6nbwxp63_cYW(~4eds>j5Ilc}#W=(k%TCLu^aArB<;zc(v+y#L!)Kx;=O{nmlJVv9`;jl8;5K{X+#oYS2neB_uz(c0V;{smk&2m8@C2Lk", "ti`y2^T?a~f!R4n1Oz07t-E&bIaVw%Bk(jVyKLUm6Tbu9jsekLXdnm=fF%G3LRz#RagLn;g1b}6<uYz+xxJV)?*)h#Gcsh^utgz6Xi9XP$%9I<", "7)}Okw!|(UzJZTK@PS<$Rrf*&1XP>PAAuo2ABGo(HM7sP=@8s@aE6I&Se>u$_JXJj4K-n=vpxiTW8mQ9fy|%;NPU)U0cQbIYn4I%wk*4M_|3H`", "jQ)~mqavn`hJB_E$#~8IFt<zT`Py_I`9_8W5}iyEHPa-p`T!@xQIV)D*L32O7`U=h%XzvfGJb9^8b5|C^^e;yY?@OT#l$Z$vv39z1cZOCf&ZM`", "(D=w40E=+=5$(a0-wt5A@(kf_qob3ZZS}NM?1BbWCJ!Bi?YoabB(i6A2HfKM<py7X+1cQ)lBxWa5wp>DPB7Q~2QpVrRLuR3kOVNf0OCT@`iw$&", "8l(*CbsmnL7P5qzCj3fX*|TJ;>K6Ej?l5RC+RZ2O0w2lG{9aCW#K*XE5^ethNF6$X9K2@$_ND}Lyp;I(xgCjZxPc}tQ!-={iSw86f<kw4c02Ov", "5GP^4Zk^gcq^~FmfLriX;0hW3)l~HKTJrdKAYKDa0Sq6<e(i&Ndg)6*zrHi0c#3x)g%o-vI1e_nB0MsFfyuB14WIEWVtj6j@pjY$7@@+WPZ)oS", "#sX2sVB*Oz!l)K~06`|m<&0#NF*5kK&;df#n;0n|LKMez(fDA(blS(r#JfvNvq$vK##Jw$Wrc3bAr7o(A4XYo;FE$y_H@%V+4v^$C71jhuJ2y{", "RQ}bWA@^?@LqC2m8Vwlj$Rp+{nJyVhm-#E$d<P%O>w*cL_&7<ocRhWnC-G1_L&>KS2`2Zho{z8`WRVE<#!A($acpGvN~C;z63`<6@CC}h_%T1<", "<=d9<u>|G<%jkzf_x%Ah2&*}4epX|Xzc!A72K2UKbHn9wf(0}jzo6fMX!6(Zi1pzg<E<6gCufnM@Lc2fimsfSaUV|KXGnI)ob7jaNVq9B!?wAW", "ljqtTuX4MGm^z3UObQoB@EPy`O%6uPm;k$DWQCFxb;M6{wM36ENARH`0ws_M(O%^IHHoIJSyG)$ndi^YP<I8RigMEdlW?d4tA+LhGVjtnI)tlt", "=JT9LVENDZp)P~`e!IKH_!IpNJuY)44gguh=3vpNPrt!PcY!?7uyG=&(JsPbD;?RkE|S|4j1D@>Zw(??K^ZjrG>A#|CZA_2MDq*)baZ`OV;XvL", "38oYLQX%+&#o7&=ON~stO8fiWdWA+TtZVz!G(2EPMI(~yttNlte+6sKX1(3BTDM+Tft-RU>AdTk5hqp?SAHJvTP5AO;L2q9?m!Y?*b)*wm8>q9", "0&nPYI-(N3O|}k1LVpYZCCWF?kt~r`Q{z3&egDEBWRU<~E5*-zEJP>GLchwfcl6Qp9dQZrF8P=ue_U(6OOFOQ{A0)}A9V$B^YWwE&!;IOO>;N!", "Kj6CzZ=Mj5gyvZt7Xl<>AYVF2z5bH?{J_Fd0-+9L0U-6HztCFO-P=Z9nf64bkjoCdB|s#bc=en~vWqy1OqYyB_l0YsI0EIJ07iT~k$L=J=9!H7", "H=Y7~ZAI*l-T9jB^WaW_5DWNuB(J;BU8h(;&+vl=@5%j8312v}&|~TD*CBTP;)S_f7(D(t><nb3VINp6wP3&cDJ)}D5E-B{>aT5dfK-TZG5ufI", "UD1MY9?bLcAHWH(JV}M+ZqcL|?2u}kP?zG}d8-EiSq;tsFF(Z=5J7BXN+w|VNkXs1QOu(}+`Y)hBfwxDR1EKJG?5G(*Y{5YdVEk_)6PRA;cJmw", "T>XYO0&Ll?8S`e{xy$VQDl93S@G<qEc072`&l#~#fN07}O`_#YV`YcdKd3p724aum3N<{Gzy+J{O$qbLD!kX1x1j@dO+-qSlYS%*J+52;paP)2", "m4+o*J%W{(;4Zbku~&u{W{dE=#SJ-1$gG-o&MU!}^n<*zD`A6&%n8ev8deA-=O@!KqM6H(pIQQ>;dtq5mUB4iMle9B)~N=EA;Onu@YYzrd!D)b", "{gB{1ztmW<9`Eqau|6fUdQhD_OgDA`rm^UOa`KC%Ao}i_U<5307b44YoL(Bk6)IE~8siUMrhS4XX>5@D_yf6Gmnv4DAAtHMol8D#%wUaa@~nky", "MuUfp7Hl)RLZNsHVs7F=K$S!_W+Jr9#YKOp0NKW02}T&<@|BkqQEGw|c_qz5)Jy;&PM-<*kV&U72;Rj29G~zX#qyk;L`+!E)zQa<)e=L=pmOpO", "5mBb@yKwkU+5JEOBE8_sf`DZJMX!Wm`Zb;N3}jWSLH$YWgxAN>iNazZht&X(=>7ik0DlVrAC<$r7fs*jA)&j|P@P!-i!=oj?)za~^0M&9Cv%o1", "iKVUB`QNPsAk{rpGFDJ(XWb~YX!>VFGD5j1A5_eCJ!)GArZf#@bZEDAQ^B6ancI{XM6dBSu#B9H_<#tnFeboPD(%`s!Cy++qx4O=U%Rjg>HiRX", "Y>e`0!~_}_+cfAslgOEa=N$vaH4BcvXAvcfl_|iL079o#R(EDO^jb8s%lMYOrd+84rl+f8pqeZ6=VV;G&(v@D=k~`>0HSrlteoP=tsL1l5eqym", "|DgUb2tS2o0`_8{C308rLDS$Lv=GPg-bZ(JDqFhi@G92}qD9Jge|Uu-26}wF>W@f1;dhw!o>yavb}m|_Jo>B_ef|*ci$Z6A#fy)WBM}I6dU}7+", "F=zsh!KFF;<1y@l7sz>!mgsd<e^Uw5#<B6rgx|a^Vkr#2id<yAKoshZ;|NjufFUK?n{L(9a$o(8r~Z%<<8i%_g9%$)35E}tX}qYQWB~{+-QmNt", "30S;@GG<MeRzhBypt3IC^#V~pzwd}g3ct9Dg#V#Kl&#&W!ZAMxP;SJzixdF{-98D;{6?Ly*1qR{WYUVpOW+cY-0+VIJByd^hmJs!B@?ne0+xk=", "ntT6OBC{ry`pqd;`D^#@vP8JD529C$moI}bqK#>b1sL#X`x<}Z0x5ei2q55QP5Tfn;|mZ1vLr&47YG7*&;vz~V7hefeCg9ju-TSd59&;=(866K", "z^N&R<UXGNE4uhz|J5I~xKTxkyX8Zs#@Mk&@d`lN{tb0UZlU8!&|JBr5HcmfdUDginze7&WbP$7m5@L!(IxkwTA-$)z@L*a0WqkTRDT9&jG}1J", "_zvoaLs+(DEeaZ>D8YiRfpE|zbX#L|n*$a<_y$?Ff2?ifLfiZ)wGnaclTX1?@L&YnTdq;hx3%CX-d&b?c-IQk+puoXoboApz>k*9-ZZP}hG12*", "+<qsYvWlaXX4Ah=1<+Pk!G^lW>M_5caDG4F0-SkY{7|+F2p49an(Q`U7GZ<<2~w$L2MR%w%cfFjJo(h1)XP*Y`#%SqGqHaRFOZzUFu&2)OMvlH", "mSxy9W90+wL~Om4AmYW1M9XbqZJXtYmEE0i3J1UmWiLM%PCyAaMYe2!0gzs$E}gpF*(K@{s{j;halK-Hn$TG=kN5lTebrhE0(b&s#O4+JW>fl@", "h1>i@!~h8r=P_kSET3P#h?Y9$dTRi|@E`<-5=uq$s$YVDQ{Mt(Yv{zK3>fx_m^=$4jA;@~zXGE_X?fFzb@GoauUi?@8xp^O{HaTN7NaDa?F+|`", "KCwAYPZTr(@XyQ|ZrE<_Kn2&g^!hWUH56RT3cgVSq=Wb)KoBWYiQo!J4e4+eAe}Rk8WlOH`NxY#4$8n_q@_dfpVXg$4ZBb5GP@G_>cm;3soul|", "$NS^K`b6e|0Ya9VqtqA7wjc1Kduaul@r+|sJ&hh_mya*<rI^XfagN}GjT;my_)0o_uw5XX6{pL3AHg&J=7!x~a<pUKk`|R1oeKvrTwk#91hGK3", "1<VRqw{&3d=ismMnpIN;1Hz&Q=Lr5F6DY=?xD}V4#bCP7T1vASCJgHQDkJ@<7~z8QS0(l2mM#+i0gvh{$UztiAz(_fk<yA`qJL;gpUefl>7^q@", "k2`jam?K!L%B9N!H|#clxg`U!;w=T<1D|vqT;dy$GF`!bPny~tnkx{o@*p?L;(pg%iSvMur`5d;(Lv?~oywN4*ly&>8|f=aU!;Fm6PNWS&UyQQ", "vQq;eib<$IkLnTyL-<f~reQ(Eu>b_d*qa7BE$c(9pgq5c2T`7W!HsG_clY6-t~3Uyl0vUg26(i3lxTx7yC6vFE{J%^{YRmoEF8ws3CH`*ox~eF", "Z$oyYH)FUAz$PhLP%c@&^3k$bZ<FL=3xilsX!k>NNIwzP#fHV1*34&iG5k%Zdjl)b;7Ybtc#zo-%mpCF0&wnAx!MMpcm4$;Vg2xTeQzVTh(q{Q", "9HgLD|59KD5`_^xks029_yoUZ@atQHfJy<niu?^;bH95IZ|Z}rGl)HVm)7voyn$}xQ_~z({vd8qDZ&syVi=n2>MC7dhSW#b+Y$ct#mkl`26NX0", "=ytLb<Q56^4<C>Ovt}Wvi}^qR*3p6GfMC?cqSr*f#K9Ysj=DL5l)DulWo^k{!zuTNa1I*JGk=jxEI<}*{u3-+J+BbX`g8$DuK|92Ytj$EHOK&x", "hscyh{{-PxlRw6DvW`#Uvqooy)r%C${ao904G-rZr??J0U*UK|^+ENb2mMArp^xYFLYxe2$==Lq{07)y<DU%y;AiqZr?J;i=fC5E$<st#j9N9A", "4b!D7x){&>mw$M7izWaRB9aE}c+SoIX!}o!v0dNh`&BVJ{$73=nE6ebGmx7M_>bzV?+n(-6veZqd3uG_#YEKlz!$^uoPQwp0>g0t0q8P`dF+5X", ";z#)w+2Wj_u<S`OFQ=2%%+kVW`Tr9d+k4b#@E(bSKOH}V0`12w=ZiF3!9t=c6$%&m88i3R_&S?3pB&E2cmhFU@osc)-h0HZ!6`>e?RlFM^bUs7", "G7Nb{8ylKicHQ@9lY{XQf)vDo*Hx#5%Z^;TixQV+KkZb<rP~!_(scicKqi=JL@p@2=jl!#8#8$B03@RY04NOfOhp34g+ZzOb^Jf<LkEc-0%^MR", "GVK0HSHA(e`r+6a(+wUToYcIyWl?x3_D#^3RvI9V3H(FwfN633O{lZF6fN=uqJ7{YV!lLXtfcKjGc;;Cxqy*!xny9dQpSIZS??NV%7ib66^cKE", "G+@TJaqf(#)0g<gS0*r~?NrA|@D=N4l>QQfqjmPyZwfyz-rXORcc=X2AwvRONQ?*oP=OF4M9~a}u0TjcKm_2!f`VZF$eS!d4*f;x$T(%jh^8~Y", "-Z#h-I*H4|LHauVG14W70`eIa{)-dE$;s4b_aSy#(i%*`PJf17U8t6c^{3@<FT|OF2}U@?>1+6y@~L9+xnz8YR(>OxfH#EwhWiC+=A2M6n>R|Q", "z!12Fm%_410791fKRwoSqVi&Fo;By-1XuAPf{vbmeUR>_1)yD_FwF=%{HTozG)`f$>VE;l*+z++FBxv)@V90}VfwR*dyp?aIKUsk1wVg&@8+Rt", "MEcQm@I@1k8Z)A_fUI%CmcZgdg!wUr)?zeipD*|a3;E=XnSeIag;{=3%G}1iLOc9qBtMc$Rt}Sd2YfX+RsS;SfpB7MXE1*PH;?ruE>^?)_fM@R", "#z|P(KMC}MqMiNb;B0^3w0FD*C;Ue8HH7~R@_r)IaysA%3I#SLLVEyAAppz*G#|i!Rdhq}1IP^Q^I!>b1QaM0MBCIp9RX&Yv43GhWc)`I)g+#L", "B~80o<fxhGPN%>v%=+9H<7@(OD<A|fWWUJZqC}urqebB{690uq9rok-d|+R6LjIB#MZ5h8i^urYW?!g4&#eFxgv47lz1mAZR|nRBW`k#2wNRR#", "OYj<akLm+kAs-+Q-(_y^G6AfCClLP6CV@;PE>h%pXTRcW`h<Yg0xWzJ0xUa~C#A(fM)Up#%X`WyP=1~E{T4_FpgyoM$5M$E?l1pPVW?EQIkY-U", "JgO;RiS_~TZGYu#uHn2ai)1PppQ1*-R&)FYTzr18VT1b!!>>7UZnTF><bK}(khyJBj&DE$kHdr$A0?TC<lr8OSdXm)k^JUN@R6h|GMy$)K)4qO", "C*Y&tDFDp=(cgD>`ExcH06Yg`%!qQn1(DLhut~$(<<S4ae?k0`Du&*u?55z4kKkTDb(DW`Q3E<za&mvbEo1c@P*ynbEf5c^E@4h5OzQ~G!6ASO", "r;F#$FT0JW{U8YpVaQuC(yXP8rVngcbH;|?@NBQb4LgijL#!scN5{Q2cL+aqf@0mi%yF>iq+~ju00HPb{{oVKOmN<7qn|(e0F1}~Os^TVF^TYJ", "KjgV7q{s0w2_v7mm~uh)6NzK9aA44asG$xojgbJD30ATE%e)vVmrio&qXrKl;?ESxRvHqg;7#DpNrs(bxqqkt`fO7>g=KyW6t(|pC5xE=4<$e2", "+dqY{C40o>&7diGd8Ps{eSqpY2I~ALjiAY!rVZ)0R_9@JU)F#GZ5j>}&5`#57n2-Zy+>-kU7x`6UEwn>(m<F56L%&<$xO`h{6MaGi9Qmi8czwQ", ")TBd?<HP|((6$`OT*sk+&LA30R~pOTeda-<8aB=8o2vos8Z<OxDB5(50)Re-$;sHI9}N@hQ$Om4pvKX=U&Lpt2jevG<Pi)0^l#v7bo@w4!kbkg", "NEpeoONO{i$ARGb<Qj?tz!h6W0JaQlhAn1-KMaTX7W9IU;wlvIR1;n|vmHOeNU9#zbyFt{$f^DSWB@?bMhlpOH1vJ^1sZs<XeZ227K~%JhY&$F", "9vlH?oH71L{c%MA>2r${sKL6HWE-=gkZL*`c|ACm807l>y^M7qr~V3vQ?QseAZO8B<x@s+PY|pc#}jES{v7#o03`kuhIR}D7A)JZJ_ZU#u^v8P", "{Ao>9(--_rnGZW*OY;$H-T$6OZ2U7R!gmwz6Q%<=yETr!KNQWMY6j$H2Ud)#_|X!VVCnl0aK>;HWquxkV<;_x;Rh*w0?**4MDOHK2S`Ew5l&rc", "z6v`4#pviW8`irK0N#N7_5Z-YSf5%kjB07JIyY)~=VepvGbVWN02G<ql6;eHzs}eK`$zDtQ#<$q7>&;6E<gDQBtVMhTxu?V-XjKStiXE&u#d+$", "pN?gk|2dczcO3v3_3)orVI5JuW~ZF42Q2<(XBkgmP`ql<>2nq+>QAFM#sE04>%iduf&ij)EgW?5RsxYwE;Qfb>&O{mTGX)pW7@8wlgEuLv}Xa>", "Ga)V@{tTAvrfdbYX#OYSPqv<e{hIE8=CPM4z-6xm|HRz2Zu5KnKb1$zvKZ}Y&~U-X3;`SIkcL$Y_^$A&8zy&3WcDzifW(#jX)HMsDM)@1-#?Nj", "#e#*-^TsKXmpWLn{1wH{P<Xj#|AIh9NBIMRTwJ+h0wEw+!^<b?!E&OXGvL@CKrnw)aG+hdvW5SBfHHC~&NkC`6i%QX&$ln)6;kZ5PwWT4m6{Kk", "HD8HS;3BI)Cd{Y!jF1Q|ApTX)6}|ESX1Ksye>n|1ZePE#4m89R&7m{JX8*WA;SS%-wCM3~3_hlne8)hrpT{8^2f*a4Ua$T$O2_??`a(7+D?;(3", "h#03A;!R8{>mWBzJJb4xEG_dNELz7W)Xc1&e~hVZwkaaF@Gu1Ve9H3knf$5o?N&4~U%&ZR{83Nk6WTD`e<h`6<q3f%AHZiBnHpU+=-<g}nBC(~", "{pVk7@a|o#zea!wLb7aG$8VEp%nkC129$KWRmN}Pzl;a|0S9iw3@zgXFj;V$jrSLw@T3*ef8e91&MQvD_bOzcQ9eIq&rL)s+__^CDPyUfz$d^3", "&Hy+^7)Z{auuYB3zjy*`S__}T?!-V!DShEX6tkp`nTdC(Km#^(<rQZnzsV5nVMZHE`Adwd>W||lAnGdL3{4mSe~EY0axQF87x0d`pTvR`5Db6`", "hTXrYxq~vhCdhEsNfHV`fR-AaPIQreK0aUaaj*VKE3D<&lMplbdmqZN6=T~+U|;mVtN=km`==a<J=6IIf{D%KPx#~im;olI`k4>-vT7pZbuN|E", "d%x5sM0uMnH8t`#x<H_p3=w$gJ%3P<om&^B!kDvG@$4-=yF0C*3~VE8(Q-q(08UG&vu5AHIsbvVg5)D+Ba=Ke!=EnAVKj1-8M83)P!s<Od+W3R", "`{VwDuUkqd4<G%7cYNs@@hSfcS??Z~Fg8X0?pu-i3P81=3FhhkDWGB?N9&K{d$xZDb{*2K1d}BzZE&|h<Hz`&e}f--2P<k6n$Psm`-7|v^mc7`", "c>fBixWQ7cvI^zMe+B^kiR#we$8*THihrEr{E2;Ej}SR|24q0jTdY(6jX&_2zrj5@36v+N{x||4M9<`W;0U3>%)km>X@7zr$Ajto&@pYtZ*%&p", "p~M2f{~!XA#E_+NVBZy@yu_=BQI{K+q}Tw2JMfgQvCEX`<vF}yN>$e>SjOTDE_G`iO-j|f4Ry3mvjy@uh{Ow+^p@K{bTAVN1&cPns9R_FI%3Tb", "*r)l$^^mXCDgFeEy10#npZF$n)+_gMj@*`_&g1?F<y=;c8O@l#023LFz!5`zVj$?fHtd`Dg3rWqAN)=K70?6M{7sAgK$>SUv?x`kMD8-Xzf-jO", "0t3g}E<{Gyc8N-Wa8^Sveq#rnmflmv*w2EVeqcUflx?R#eC_d7k`7?r02Umv{7tT1j-FY49}pj713Uj*0&)FApI`hKD62lc*iMJ$yPY<;MBE-U", "eiLo;RR>scgkfpefC@u>==uIv5wPosxU<o}H=)-skL)+#e*rc)lAYb-Adj(o3KuHVRkD_Ruy?jxGPB3h0Fr+=kKzM(0Gp@w`60RD@ezKMfz*Qs", "DS`Zl-Lv=cu2i9XF~lxdkPI?mK5#$EDzm9%KsOYCasNY84oT1gcOz3`{~7PU{x$pi^3kJjCVvxn40ZkhWB|G7<nN#9{l%2%RMDO9(v%cbpY>MS", "`I`kRi}@~M0cKygUSk`O`5D2Cy5ADp`0k-u01-)cAJl^gse;G(E>FB*`3I@J<=4!>VR*f;e<eGygOey{ztxyTQUW|(q1;>eD&OZ8x&Tq9Z{h$U", "4CS)8RT<EIwf}%1DZHP-{uELbKd6VJFu&qq02crzf4=rMn0W^jlV^|kAj}?4SPn8at#atY`MmtNX@GN)+J8FHQXbL@cq%rRKiKby@^@nE1Xf$H", "SNJkeFie?ZpVd*=Y`PEep9F|_tvpTuAtVGMfAc}M@JI#(U;Jc0)|uQ`f`AB6_K{-#XYsF-I|d+t&*EizIWY*DwH-FO+&>#P0K%g<!xU8+DEx9G", "N`Er|J0(G$tsZpwWMRf2hSQbvu3zxB!4$u$cJ2NaDxkQ3LSk~Y42QOb13(FtJxSB>lO|xL*oQU>AJrx>Tlv5RgiPW*VNdV?a^C}F*ts1YJ*(I%", "^<v+_Nrm^E3+6-Y%N#-f2WHR$V_qNQ-TrW$;!D`G_!}8tnyWvN`d|2%PJShw1^)`xSe_}*e=;cSjBH)G2BSLb-~&OZ(&qZJDBRv$6XNB7>)Vs~", "s5niqSaB8pZ-rUNO_yoUr>FD$@>YNt4g){HO0rJ?+ToQ2Tl4b;8G`k{2p^yzz{X>NJiqx8sg>vA{SZU^eoEL+$xhF|r|Qe<9$63IU*bs`1Cs4X", "DQEDeYRS6RD#sn1pvrQ}6!LXf3-@P$Ll6bU(Y^o1$lM^R+G+mmgxG1pD{Da)DzF1fr~FNVFaizJay9e#YEp<9BG?>aG6946uknBjKR^;xfB+5y", "9sJD|TmQgT0tEoVh8<~qIC>8YhVSEA7w}|hb;<Vwk$#l=&4-WfY08sw@xqnYYV8UBr15>9*5KH-Gu{2`;p;hdsPCL6%PW`s|C~=F+@Had+iVwL", "qeq}}bo(7C`t^(FXeh?=Px?{$hDg-!tU|KMNuT*CfQUo>;57Ud<UK@#P)*te|AgIC_`<`b{41P$Tst$t@%+rMWH%fTPbuSH9DF&X!Q1_}u9uGJ", "GET$BcvCBxjA$uS3;y?i@yw>fvC6DiZF+vqj~W1)fAcp$#b5j+`&i-we3>N!fwcDjeqaZki@jo|GsUd($39pB@l`&5j3Pz%wllP?Rvt?U%nl}W", "&D-`Hr?~tTdiPc=5n!3UeF_dMkK{|&sCcjfN{An@yIsNltJU{?1P?}6v%0tOU+^*A>wps|$8>1L{XviUl31~mpC~%cfZ+Tl6#Owymjd{)zW;!X", "@}hFZtmr=<k-u~XLj7((979H^7VyXLs2RI+>JQ()<)5`L0*%YLJ7|_*cJXC@jHlnoSj_Q3#}1fw{z$B!xpsgcPoL&&Kg2S`)lk)a^7pmhfAO8A", "@~rmZj%?U>04V+y#XAmPzEuB#p5eZ*KTi6@VmUmQ)5-pgz#J4rSHJKH*la2C^XCINKr(Bx%l;LOKMejAqwN3}kNC}hWE7nz{M$P5*ZNkWFe!Lf", "$k=icAMk2_m(%!~9NHbmDa0kI!aR7_Ko=F&dUnmH@TQ~l_zHNhobiJP9zUwC|Iv&)qJU`&Teta&DLsze?cc!wB>pg~{x<%AI|<~i?Ckr6*_kxt", "4A(?QaBoXLYJ0B9-(vB78Qven0v-?N9|Eu4g-5otKN1)J$Bx7{*YC{@^-|P|kB=DMT*#9v|DxRznD0Llt&?w+O_zYe0)Kx~{}KH6iv4=4zKB&F", "$ij7yA>yX<TtE{q@5FymSg^jb0RjP;_?O-&{OeqM;IWm%JAf*`M@vuQq}wFzPEXtq!yUSkC7;e8ePXotu)MWoB>hZQIzIv9jf<NC?ICOY1^>f2", "X1R}F-~=_v@54dkaBb?0m;7tKS3l$*tA8t*Tz>`lHRUXZMWMs$tQ|Zn)X9}~5UGj9e#N#BAfvi_Wnm{n`T?eb`qy&*38wABya)yWi4VlDap&8C", "zyjjFC%=flV;;TUfF{HM|BL`h?M!P3UwTg@(OAc0u_{MKzgTyJyU&FZ+|2*T=H@fc6z<mt&le;MII&-8KdFHI0QRm<{s<qV@5A_K9sw{v|LmKW", "-twBA#lO{=!Am9Io;1bER?C1+9OR+6)EGb2%d&qN{s;nW2LC8JE&gc!Le;l!ehU5kPgcKh@A)7gK=%G|7{<>QyZ;#u;uHRLN=rT8n$NHPpT-lO", "L45yf_RhZBPW>>g^m+Wvb)UO40K*G9-v8<u`r!9C3%3+n@zY<(8s(qFfG*Ad{|d)t@Iwu|IF4y&Ww#cK(z~hqGaYpwgW+KQcSH17iP!)_#V?14", "^N@dtkKwD2gr|bdfqDgkzlAlpn8^ymldIML!T*I5`uy-g{w6qjkiUfs@;|5mvWn}!UA`qJ($D0duN4K@|G@0d{$|m|II&r?#($ePU_v%iKh??T", "Iu7bt#xboaI^~M~NEns>xT&K&f0eg!Z)fmd<}BZ`ds+QKs#gpvM^$xx2yTB11Hss7;QsjUf1?I?ES-pNdIZOh=Ldfo)sR6Crmv|DcsGBT!Jfc_", "6Hc9<?0*7pnk@ldUH}QMt$*V&haSK3KQO<Mq)wlRlvBk&Ry4d{zpG3EGCs7O$v9{6aKniFgZ@ij2h&ec^4U{thC}${U(!&#Se^KV)HA*B>;O(*", "&+25<ew~au14CcrgoHOAo2V*Vh^P36$N)`0|AM`Qac0e~0W@vf{H$&)v&G&(90!{(_z2*9{7er^eXQ3jU<Ar#fF>t+SOI1c{3xy*tP`1Mocu|?", "CmWIfZaY4};a$?KZl_P5{A+GiY5x){WzWnK)t}S~-|v>=v0zBAYRUjvDptY^8ot9l{r(DkXdx>hlO8`&x)3GBc?!C?Z(dz@^jRgn9R|m7XO9=Y", "^ga71KLS!_a^=7Z{0lx{LWpjCl3D@X8Z;20`hvCH@EEiw&&*LjgF+nvFZlq!<qXEApVW!&0&)(@muIe2CV#-kk-HDgv&ih>u)eo%65pe<0kzX5", "sH$<Z{o0CODhScy`ANTl^4yH^s(;J?VNPQ++W?+s{7f(TPb0{wmG|#_1tqK8j24<8z#Y6}<ULLQyt#GQd~$KRF^ie2N&F9cWC6k7&}`W<3~xZ|", "{Ll~lyEg6E#egOckHJgrejDxbh?+Hr=D_QMcAw5oT<Io4j}UP-2u!81%766${Zh{AAD)xD9acZg|1f_fef~$M0>az7lV60Ow6rfvjXTy_Z?;0z", "9S`i9;M(^S@AU_tl`*O5Ego?~?EVvfvJkL6%)FtGRt8(}MJnX@XmllOIGHXkH8-_G`~}0WS6AnQ3hwMzKL&qL{s_vRdHL+Yj7y8kfx#3(apU+M", "8=pR-MnItAXaIrF49pjcAq#g6{)*TC@&8aqN(4al3FfE#GC}wNOkbg_^vdgiOZgvm{A9cDVfT-Z)BsQd6Fcwq{Z(u2wt<5i@&1We|IQCgejm!U", "Po}N*6@CHu{CFo?{1^dvNBU(2`Nr3VE@AkKu`s&IZ?6Ym7cvBJ`xl29IPtu9hlzroL~}LO0K?!P0OW_@T0t|;4+M?kr+*m_5cgrzdnR9h1)C$D", "B=u=}jHCCC|H&)=@X0T5ELa57kx3$_8Z)m}F$GrfXDZGCS=&3^!4>a?|MZjKv~|SnPy7qNoK*n8+K(RlI?>X7zG_*M{&9YqjX!s)Mvc-XXD-)I", "!#*E8=9i7LdMj)sM&2LJ%dF*p{Z(-OaV(YDlgIC(N&xX&shPvOZhtt1bI(9=4DtS;AITvbkKsS8-^9HH09OZUt5$vdXP@~G`k>ZvKL3IH{2Pxo", "o<D&PQ^MDNYCUl9et;sn`5$fLmHrhkYIkI_B4>1~OD*8i(}`YqaeZ&Ur*Z|1xA$(->_z?!5*DC@`Y8PoKWMLiaMnNYSk{NfS;TsZie5XV^=E>m", "bGEIY6<Xi(fxo{%$;f&C<Iy!sCKrFGaug?kqM^t-ZzIKH-{9=g045&5-iHRJ9CT(w_?N$e;_xqnw>}RQ6TzG>WgPIm3L|_!ItlIkhlKbOeNcFx", "qHpn*#SEGOfFTbakLwX;%iPwO^yNU>SG6*<BKajyc+Ybp*ME;(d$E4$kwmFh4KF9Z|J4}Kja$%uTB+E67}NhM0@dX0;FHeLfUNreh<wTCTt@dl", "U-7s7pSkM&j^XR=0tfjLbub4WgRlUREi))Ery=~bkn$Ke^>X*o|9}A}-1*_P;4_b2EdK%XW!lI;gEZN<{;q5P%P{Bg{sKjBR)=Aet^N#R`+An5", "&NV@Rz!I_mGOXnG<i=F>&;EseSP*Br_kxVQdVjHbhY#v@U$<`UHnyM|xja7rfBqQQiMIx!+Q&B-!*lr<s_0g9t;?7E{L<(ADQ=OhIGyGE^OKbI", "{D3*95z{BJkoRWHn0Pq92J$W(0saR4$S~k{Uj9q){6XD^&yb#-veyk)4e$V5`^P;nnd#`ZL~MW1{zw@Ch-BgY1jN%@Kv|JsOBRjm2?Rat&RUzW", "-Q53xhL+DB)sDgW)Jf!%U)!^9QDctSxc5VUfN6HE|4?bt%Ue>}pZM2)c>AIzpHr<mJvrYg>r^gnvH(H9_%3x(@&KG~FZN^L@esNs*Zg@9aC`VK", "^69j9&JTnofJ$2x5$fB&Uq#vcGvI(^c?fLmAK(E)1L=nmxAG|essD*O1#&;atj__jOF2`)!gq4{08ql$txjp5$vww6!pOq3vy;>Glvl#;!~#kD", "*LdjvY*_PZ*1u7^R@?+>V?Z#QQ~XJ-hxJo)|CN86Q^P`OXwID?OtDGhF{P)cuEdL0-BQK(pTe<W6OEsnx_3ChUm#~iKb-t!c>V>V?c2R3B-!8z", "#IM`tKZpQrxw^Gzi}+Fje}Dn&8Ldz#$enlmDel*QoCp31xCSBr3u+j63npZDVR|9$OFjWU<{vJ3L}>ZT+Iy}wy7F=>q~2Z9g(*hZ<mB>y;==ye", "{dZch8K+|YQLR|^jjX@U^vwLwPyPn!UVoJ{NBWX;*IOakhVy?0uKXDz@5vYPzODWysW<L=-)YK!r{l{<ZNLI+I3Swg=fC7nBOtC)hy^(Ge~o3o", "+0HtUAK(o2yqcK;g6JYlbHX3c-H$c9yMGF6_C0bJZo`IR9$z%!o->xtGPd45e8b*>_nqM}zRk?{7q-NPXGZ=&dvE6uTD93>?fv)m5DbTIbdvyc", "GJn+`=!}f(kDr87;MYNu;At$MXn~@=0_#G4wB4fDc~&trp9RzB_>J>?z}fk^dhT@J(!ABP@8k|czll5dBBt*Hf6f{H0{{qD$N+L3Q~1O`vi2$z", "KgNC&&Sn1u=U?6V{lGj~D<jhs#-A}Qr<;Ey`7UvGN+zA31qgOsUS03;j<EnfP+B>D%ca|z@9(ZeGrRU5w^nCU?IHYvb}hJe?cKU(fMCKlZ}>dg", "VDbM0g{<x}ct`L5s<^(8j8v@QhRd{izaDq4iPKC_eT;w9^#78k4j=UyV!z_Is_Oag^@rvTJ;gZciRxA{my!M@oCV(Ufd5DU#gAXPKnDiyNq6&u", "!Tv|}`70)1Kfq(hI^FyMo}5`W)!qCU5+A=Brv-0bA=i@mx3{<Yh5uANsEo<(^(HXP_WnaZ|AlzQ7XQQ<i!QtiwHJ@ggpe|HF$S^Z-~(zY=8tLL", "_ydai4d++tNKc<VAad>g28=(TBi{*wW>@$u`{QDdkRx`2fF?JY@kRMbGy1z{<vn#WPCzZB1}M0v{1QO#i;XX{{mFJ0$PN#B&at@Uw@>C^X#O&t", "tnq??Pw)T`J$C*uhx{u~CSQLB>&UOd=d>~RBX_6#F#CVt`=&3NyAMF_WRNFs{_Xuy9KU3KldB6D{77us&5Ks8^G304^QUf=9=7VXlcEh{T=!$h", "rdm9+l}RinQup8dIGDbAm8C7_u0jKDLUQBz{3xLZ$uR!W{&VJ${LRyM)9Rv!#D!?uJvk>`6LI_mLvO<zCECaJ2xq_NMLY0-dur3IO7m;Ej-R;x", "3B`Yw!I;65L$mN7dr@Q677b50_>lj|VBy@`*im1E%&zqT^3Q0Vqt7c8*eC<hT=j0qH^vrXFJE3i3U?!yPx&jpfCyt|0I_zCu0XeKyDh<8e(OFL", "7VX=q|56<jcd20Z5WRBPIu}>K{N=kOYYEBmf$Hw5>`CCv;0}|{-A@$s?Ux?o;A~qU<Fc%8FOb!`kLGSO3YR(Wb{_CC3tbXJlC%AWAU-g^KY_mh", "?d)}E8;AZee*ho&d&l#QG5?5EdFT)FkmTt2zw}SS_y~74;Ty>(dzA;hbkYA4M}TcUm_LEi*Ap@y)YJK;{t4(8?AwxbJUjRr!WEA$0IYi+Q>Sx@", "<@4ILN1ZcvjO<hM4vx!<wn+AA9Dls@H`>8OKL~j86CnSo?#3t3DNo>FKA-R-SRRf(IoOGO!MVHtv^P3`ZX2zi{K0t6=FHVIg5!ST#JiWOKf;Co", "rm^qBGw`4AURn>0$=U7hcMFRFHwXAu`1U{X(L^wGivQvx9^HUeq?s^RiK^gmxSzf|FH2wpR#J}e0y8y>`}iXxUvp0<YH01?eR*Hvfgkr|at(lH", "qgqlG+jO`yb>?^yg3R|5N6#oLCyi6suo>``-e>f<f_9DS8CGxvV`#Jwf~NN-^5kX!i#pFw=I?pO*!#p`Dc=FeJoG>lRMh+kZr}LKOpO0B1uoCZ", "8UX$S&)|S3Tu)$rZ~_h^_!C&l634Zpjql))kVZ?$n1D<_uAD#=eU--Z-Z-D+@cwak*SB_)_=@+nw2ReW3EH0Hcf%XGxV3MzZlgwTXM)F<QEB~l", "1yA@j(fbqs7kh}SJZ``oI(0}8!%d$(NbprNGI>s$Md!>LAYjuv3rN6b^;PY>OnM?t-c5k#er2Kt$L$0eHlE`61{R#1wNb~*2mu4yxr6-dq;Efo", "?w;{)NgpLGJF;^|_x(`W{&lW`oN*T7@Ru$Cek(z>maaqDP;VbuKn_pg{2Pz*{r?&F1H-+;aBu|N?(pDvM)H3FYo%1RfC88B8`s2yE|p8QT8lsN", "9?MUikL5{xo+k^vk4aaf2nG$ySSa8!S}m%e#$&U@pxPPZ!O>{hokn_deT00$Q=W@G^;dX%5K;4YoH?>UZK4KT_$FZGG5k%pt-0*{GzW*(%Kw~=", "CrU5`0Y?9lqx>0M_x)1)ID=(gUw^0pjndEXQnf6BNNfl2hh^^D#SeQ4u<}aT1TW-I@ej?w#Odhw`7YhAE*%a>_|1^qnca)~GyFf9rsRBpq2tNd", "-+#pXK3ab2kp5I;d;X%_1zt{0e}5ugF4I!<XKpup`bUYmw0XwOA-n@YxVZj%dh|W*8_ebqJKg;rOuK&HyEO@?^OKCdzQOw!U`taNuQ>8$H@+-d", "w|BP>l=_Uf1o?QDyU+TNt4fATwSVNTe>i?(KfwO7DE>w3z5rhUrR}cEDuW`EW6((c2ly#}fs}_M5dE=v3Sk$w<p0jL&+&-(!JC60;8us&E(eDr", "(PT<&+eIg^pJ7G7-B@q&Gi~10%qn_$xcbG9F#C9X<bUN|h^KFaf3owx_THtbe}wzo#}{iny{yHPVFSAayVt1CA5VbEcfCBNMAoeDv!xL?&Z92;", "7Ts4wS<ns7;Q01?dc4Sn1jNJ97;gX^^A-H#ncw)s{yA-$%Kta3%E2Gt;yh|ROWeJ8Py%UYWe(&3F|5IZe+B?Zt!gg!`6z$jIB+MU=kX8V0HcTk", "uK$RRHvR)g<UjB$6!#DORXiU4363gax9;P(Dcf^;2JoJoi+0znP<*jvk~W{zd$asQyN%xj-K%cwlR57L?E2r*`4GX4%jbFHQ#YAes%{_6hugq`", "!@z;J8qb~l%dN(}{LtQ-UekH|IYkg`7P0$*j8+ei`kAZDzw%FIU<tG9zk<H@{&5Wv-Yzb0`J0_wK{ng79LbaY0%<B%F!(iC0SEA|)`R#Mil4}r", "{-#0AN44L;%d7ytArdX2|E6*NBa@@C<y7IklljNLA^vmv-47Fc`2I?py<Ok8yr2DLePhizJsNni9<8X1jA0ZT+e$96k1pZ@Ko4!(WXs*;BKE5;", "Jv2}|KY=Wsp5Q*Vs=arm%)TAfck?qiy-XnQ_i-0)qkayuyFcP&Gyei#A-w}^hjnbr@gA81r`!ieaZ?}(C})eg|CyJ(iG|J0hw(1|Kk=UEG#z>m", "i1Dle0GeULG5l!}`vc$nB_-<fenZ{^Ma!6$UToO^Ol<$qfFFPe#pUOP9bxT`lgJ<W6Z*+mdHMSPXVG@Zu-_!nzMXWBDX`(2e}NC$e>1nh#mqmN", "M^TcliQ0AV`hBCLdNUWc|5^3Dqb6<ker9xg&Rzo`zB~h#>Hg{MgP<J!x6T3p8@u`Qhi?_D=51$Wv;Jl)YF#5)QS+ydvFjR@lh@M0o6n#Q#iFOQ", "Z|>2Py48Q+wZizyNI${4>ewCpe}EK#_=W4%n!@tgPVL$a!ifJ9SI@&A;2u}W!|?JSK{UMFIiA4|cb02_$ODOLosW->;N`!P_-F7?u>TnMvK!nj", "KZz&<vw^R^bM_nBKD_$UAa_=dO^Fx*jN8*y|25N7fAKEv{{eCx=lW;XjLX~ofzwRxfXFGvwI$=1I%(qIEOcOxFei^z%Ks2rT<kln+f@Goce@{i", "6BBxi@gE0<y<jQF2nJ)gS%G{bbk=+rRsV^yXLjs8<2e5Wy@kUMdH;;#6N|gV*shJhRiDnjx>md#E*17d{5%J?473MZ{O*W+8zA8DF^B?}GrKPS", "G6%C3_%7ebVf+{$-@dG5IR3N7ZU6dz-?rxX_5ai|bF+T2A6mrufV}`n@3G_E+WvFz*~gDd>tglS0%xbT(W2fOi)W2a0SRYu*N+m==mdYh44%oL", "HxEMudg*IEuBlNB3hw1;uORXNz<aUd!}!AA{3ys2o((I9J>=pnLbl4!bfFL8w{On9h3oT;7_nV<^=i-KS?mGmuZ(a9@8dsdi`>1j<S~<EXY~>9", "zmbj1w1aBZy%n1(9Q@phEp}|VG-UT?{FQIu8viO?->X(=ImAsLrvJz#=BaPj!|mwjA!*=FUZcIMwvldt<XdPv$C1?QU3E31H66OY9zOvxgU_8r", "5ZVv=6>!Y}{DykrdU~0`0sE)(^~8esLsxzb#?7`b(0{K767YD_;EOC;0VB8{Ud8;VeoVfK|3dy1!uplr=NCW3@9#VJAyy!|CiBS(;15Ug8eC$?", "rXP&lXZQ<-*N1kKBOlZw;~xA;`TUb_-@tqM{{ahX6SC&8|BP4v44=j;4Q<^}-|F6f$^RveoBRi)WB)}tzB_lFH2S$G=y*LJVMuizSLyrcn677j", "*7fO5kNg9u*1V<j?U&7-<M@Q;^Y<wUH=SUwF@KxTXm0l#pFV7%HC;Qj0QX_^k6aPqy89o*k@f&d>jZ9yHx%fhC;^x8V-4$H{sUVC@8Gn#SF!v@", "F5v$LIKjar@UD0AUS135ki%pfdBG$Yi2o(H5WxZ0fZ(sj0K(_3OC8w7R=Y>Xhqv%6*ZEshw-3L8W=`EbyVJ6=8~UN_4?9o%Nq~?yuoz(e*|BbB", "@%!kHQLtc>FuR?^PQxw%XiAp9&Hk`s@d04wX<NAMGN=UO&W<4dlpl4Ch|zZ)pYT(dbm@u>0K9J+#-rgk?SYhT-dng<CHpBR`CA9YdbNC8VUOU}", "g9z9?5UQMiW#u68I_dnYyU_4@LWOv{b7s$SApR7Gx9~R_=WP#q{2&Cziw;M}|Ao9I0SECO4DKxWTjM)zkas8EonGB3@vUDcB0J~jLY1ojKMC7r", "rxq(2Fft4i09twhfNDH1o0RR}gSh4G?b<aPfE^O?z&Uf(-7n5_ihBRR8RTf&gg*Q<Qlc6`{%JbA6jdwkTlocm-){nYtLmy~W_R<gVEzaJFt~j5", "{zyxk=&aG$4qBu?rRyV`B-})@*U!KJ!n$5)w4dNLkM#`Myaz2{Mu7GP5&wd$@q=f(w(O<%?Xu>8J^v(FATa+EGq%vlWbUkfe1p*R(`|_{!)F9s", "lg`c290Y|tTlkM-!6W}T8o8A}-+=TDKn+bFp+fCY*maz}+1*?PDDW%%?zlFaK9}>B04A4vaOW5C%a4}MjTIop*-RtqgxmsP|EK~{9iuJ3WooOX", "0kVSU8QV{wHw*uX6Qt$#AmC8!{O2g|Id*56aKDVaTR8CmGRbA&70-Qqumg~ek^T$?#l7qUh_<~w9)5Ezwb}gV*APc~t4>n-zk#$Tg~u<8bCfvo", "bo-QuIArUd65ib$uP0ak9SrYqvvBddHpKYz7(C#dt3m;R`Tk>U&YnC~xCGg!1Hkni%1`=`o+k5!;_lIM^Vb0le}MR}PF;JTH7fKZe*`bBodgzk", "{Lnn+n*_$udhg~=K5B0l`xagN)iw;J>P@Pq<GeS2vHmgq*9qLgiMVslF8~XRv;5<`xs5U`SpFD-^D>hm;!?F|$tB%SQ4=Si!CwF;Tvh%Af2Zem", "M`lIRcMIDN3H5Kv|B`$DAIVGJisoqjglhn1SNaVeSEJeIm;5Mf_?9hfPzfw!OtAj=7fzQllO}qbZ$^%30REKqI#6WunCO+SEgms~!@V8fQm2k`", "HOZsFGreXT55|AaH4?{5(;C<Ck5Bi<*ROf=f~mb~+K#N)s4S?^>s7V|;3DGByZFU_aq_hxKZ8O3&RIXRjBhI+@W?&CsVDza@dph*4U_{1$aK?k", "b0h#K@8mWIKoe&>0g6BHvqo!wh%N&8!Til{6ab5xzBdweM`FYBFHhnFcVngR83@*o!yI{k=7b&mJp3>)@iPB``nRr}IKRMGw)Oi0=PqA2qo3ey", "fap$RGMLJrM5%i)^4pUKsIuYA%%3`QO&a4MEgg>+aZKu(4*dM12tJVVdvR*O`}`|2jYqe<Bfi*v_{<Q#zUEP92lI_uc+2ns!;kt*|6}>ifKxX)", "zEQ8AYo+|;vziCsKfqlrltXuDRF}Dn9j`tA;}n+i-}0lscssM(2l5uH0+PDrtp*S1_rK#h#ouny?@q!+jv;4e2Sj^)IRkL~lL+;xw@=^$TJQ8B", "Tl4`iGCdBeO$$@=xO=Jiw%rLm^#GpL3GM%f|BSqHfbjHmM)m6t+zL+fv}oNg8VLRX{s=X)rqZ&8e=}Y<r$z$4$m+B>vFkklB+dh%T`2zrNRJwI", "K>%F-PHo3#<#G3lz<#3_ZG^?|_{-04ivCNV|G?}3%b)oGfcOv6GBy?<>@T}14tHC%<QNXb{1t1zT7F^AvMZr%RCjDZY_-cD1_9uf&CUPF6aD<o", "0|<e;Tf@=N2V>8l1>C&ZMv-{_6GwP%#iBW&#Xm518|J-2(T9WZYS8rpRMDf^d+?OLBgAx~WbvjNmk#jq?t35yYb79!l3sn#gX}MV#NXO?9$-3O", "XeNmor&BBVn1?K#+H__01V@X+89&5paZlr4Cjd+g>tcBIXo^)Ez01H?%8u~eODf)9D-JJfDpsHb!~lSEL-AKFOH$RZ*I|5l#fN_?F#Gr;Yr^r6", "ZFb6S4Wcbvm76ZxZZ9|ZpYJAi0HgM}9>VqB@Ax05dOp7H&<Tef>j87b4;f6E8r#AU*PQ&pYkqCq27pc=-s=bPKNr=;RJ1!gM*q9QOo4>(-qheG", "XiNFx;Nc*CHF_#LCx*JbTm0)=EB!x$ggrw%koD{Q`KS2}M54{r?=nn~@Q3hby0LA?A<|uO7(wV(-sS&9%+J2wugG#gKmkHDkdJKs73Wj_gpHr)", "%4(Kuf<p=8(*NRZQxEWFF1<_lI@PoJKMyb3ul$R*9XmH_FDBxCgupaIzqR&YI`VXT^-25&9H}y{_k{>uUw<K=mfw-(ai9|c9>5L>R%^t)x_$oB", "X|1QY<A3569z1(?N|htKIp8zFAZ%0}M)((&#ic`AbN-`z-J;XOj=wcq;Ll&`D)99NaC030-^n>Ae-m?ILvLW40t(~n+WB04-2Mu$5B#h8#CKL~", "lC0{+s0ge7CTfe{_y_g`J^v-!pTs{f?x7F_{dw@0fiAX6{k5n03s#rC4zhphceES)%wOZ3Ba?}Xjy#QwM<*wjL1Uh}H={jYHF4O7Ir)I=Pb*cg", "HZXs5Rn|lH8tq!Ozhwj^Z>`T0h5h&E!a8K`4b_iYavyu|Hk|2)*!|M{>(58vKCh<uo*F-f9|<yM20wsgMh_WyvHybD;as2Kp#BFR5SwltUSnkd", "A_>NJCHaP{9{a++Zpa2GRc&RplHvfG5N)(EnKM`2YrEKR(jRf#zl>Bp-@%3Dtk0`TO0-BFXnX#0{}@hxh1(PA(-5k{@IFQYpYv_Uk$-^169AeW", "gBjSM#%;!Y&cyV;V)}WAy}s?%FZa3eyHe#l6F3Mv+I1#aDc#fe+0GB+Q~S4L$EaEZcw4T;0(!JDkdCx(>}lL(Mf{g&<2mQ^{&R{SH-t4npW<&e", "{lWYc;x?<geSpkw@d?IukMS|zC7<PN>RaUgUW6L;{7T=%JPz0oU^-vM@u07)Z|7RNa(n*=JFENxq5l&;ZQGPMCt}6*HIrQF0Km0BN{|ON0Q}H*", "@KV(O2X`O8s2^1~YF|Eov}bfrJT~pzGqig)sCaw5=FW9uQ}@_$sHeF-RhHV%ucLkbzJszH^XdIktK9a*hw>TZRe7Y0t5!qT1&EqEv1aUIRek*J", "Q)k7uOYq<X33K1|=lC-IvC-OhJGXW+l^6+w|AASvy?>|`Yt{DVHE-fIwcNk>F%d#oUs!wrY+3BV{2QszzC3na+5Af&_<j^NhL@K{KkzFwn&*i+", "0|z)fCXDP<@8>pyhRRTx#?6f<o12G&uWtax2Hwvu=XQzwIkj!lpm%rML5C3kJFpfYZ;0Nsw(%M%=hJ#+m+1axC;)^n1GDY_tN(zMo_VWeLh<KL", "ZpvJi$74sepW#gbDL4M$R&9Ivl6oW``#=Ui75~9OYDTZ{+LQt42LNz`Z{Q9G@NfF(K5EskA+PW^$MFk)vOF*aJVi>(;u#O(hOoVFzy!t42#FlG", "N~=?`+1*k-i}_S})qwr>Ud5xmpm@^94G7)z?pG#I0b>3D-Q3st>6pwX7}@nGAo2Xd^Q1_hjOLNEk>H!=yCC~*EPv2j4nk!pf#&E(8sC*S<Npup", "zskD`l~ZwdyrwVtnzuw0&68T-@=^h2d|ZqIOjxEDt+D<?!Vn|;o4<inuEzj7r|H*s`snrZ^N?2rHa}`tC={h}@*Uf?eSH3M!~97%Bh=Xtfd9yc", "NpL^&z{(N+W#Yc5vy}1OuOkeADnXI>57tNj?f3Glp+a`}lX$V$!0=~s8|8wK{%Cigu&cc>0GK;7q|u`$A5fl+{sS*h)<i}q@3GJQLEHG9o8cT+", "#hlTLmVc7-3+=!2tNep2t=5aa*26$B&+=VWB6$A+antw-dOu^A7{%}$PdsD)GM~go{{j#G@8BJs$D4wo;y?B)*dQ@NVN~w-ANiX$$RYe1f@=7W", ">U$pljlc*h2ZwKq;6wigAF*q{1o_TJ1u<2qe;Cy8R5+AY>t*lxzvD2$vye+*?LFABs&@Lbu_xEzBmJf(QfH%}&zQbiIeBmwxc(*+V;4_waq}il", "rAU!EFGZcwH|zJ~@89B8!Pl_&@nr{UZf<Xe)uA<6CbRtH7XU*3ceQIi0oE&fwiW-7>Habr%aI~f?)m{G=h*aa$I15-D)_Myx}*sIs-2zghF}`S", "pSC1FdjLqf{~FMahg%y%Rsr-pt5?sTY(f4qqRgO_6a<4>+Oi10r`@61*PjC*9(8NA0K)1<0Whl7V{^6a2*Dggp&5}$&-o2(N__u;<S*05YaOi~", "ll+I+H>+XITlU=?1pZi;<NQMdA$e<IqcNA-{J>6{jni4+&0EpO-BjJLa}Q@$Cy(G<2c2H?9@RH9u5?Y`0E4gc$vunU|2Pf*f8?HvK)AnE1-e-N", "o-HZ<3)W+Zzk!eZPIqr6e+py7@ds{tinIWS^PVqB{RiTc;9Op?cGs>SzODRB3ctxie+GU0uQ_dO(*NaewX8T60X|tG$N?~F_Wnx&5YJ>#=q-7`", "uo>Ci|4Feci4NJX7sqmBAyn?FFZOCgy6Ixy0490&=cc?d`3--7r;Z_ya%vrx#OQRNaq{hT8aD9pcUHsIH)!gJkoKHdVyU_BdRhPj9PNLVx!HsH", "<9GrR7;m_?7grpAu2KJzTEf?m{zo1n58`94AufUQ@&rQ1Gx#&#bK|q~2LY;E@I;T|kKktvHsD$JtxoXYIWgZ}?wgwc19UnxKtj-eh#(G4f0-Kj", "=Urdqw7qoiR<**1&|}Lj84AW)@8Mlo#P?<nk$Z8W_z?Jdrym}7k8S~@Klzebo$>wwFY%mk#20F{DT7zPK~L|z3vvtebnf-IHHo$Yv=hP&e9ZqD", "qtnpwliRSVR$!d^FCzUReEF#qEvD+X;6$q`dQ6iQ-T;Jet5{z6>wkh5ulxq0Ts?mTg~@Q$1sg+M@&F+I15F9O5wpzxADRgN42JLE`{J6ofFOd4", "u<6iDJE$$QRr9qw4@Bht;s2<;t`@awn12}6YuM;8ioeJ^?Sbss^P7&vdt7^Wo4hcN0Pw7fLVd^?g{lFDF|3iT;x)1X$t%F$^A8t$lz-<X{xMBF", ";bfEX@Wtx0muQO?QREw8UIr||(=VSv)so{Ly+lrksmgU5SNH~04-e)a>@78K=841!=g*DRD{RC$8{1I}{&NWtV_KrXv-p=@E_+~yz_e>NT;8_}", "uTWgvpYjr0tyLjh!7<}jAPe9>kDwU;pWsnx{Eo{7=>D|pkbV5*Q`&;BlqhZgvv>sw|BZd314r^93w9WEcmd4*Ui-Tp4$bToTlg>#=OO=rFNO8*", "f#?@{7#=Ta;YW)gnf#OQ{i3h=01X(q4sT8WnI(LYjygR&GIxfbQ;kSjMh3sY`M>!CrnV~Wyg!k6*{`aBt(!OP_}M&L6z|k-T}$Cp^Eax~ntJbd", "Q#kMzxxBU%G6xB{;sh)8>e+^~U@kQ+2q;pU^rY+j8Ou;_CIy=R0)&r12Ik_^Ja}~SG|8YQl4_|C`3G;mWp*)ZjFuop*Iu0mYz=Iy*!G|XEq8we", "&;4f;>^N|tU1qbfm+_Ok5DOR%_wfr3BK8jXz{1<`^UZ=E09KGgjH(-(TlkHCnU4Q}D$5UlKY(X2gw-i_{tVT&tzY7C)&4;SMeXlSc{ir@I2VNf", "Lj@k4Vh`YPNjcfxzsRc=c(}XQLA`@}O#f647j;v}H;fS5zEn0rYMJV3-~5FyWy<@#1N;gm;1$}L3Anhsi+?!R!|;mxbH|ITg9S$zi}3F7(bzW^", "-GlkbF2TL@s1@GN?PbmXWB3B*>%pUp*+GV>0Q}5jFC996fdfUQ4<0l?SFW4|b!+zU1-O-X)sO6(5gDUe;XQf@)of3&|Bwf;f8kYmxUe}G<U{{C", "ykV_h9mL`Zf8=pqGifFR@b7^C049Or3I?P+YgV;xv={(f{Ri=`cZI&Mk4O9tC$66JYN1DyhxmtPy-AXHu&x7odAYmSC8pzZ7=4f((R$zXgRSR)", "ZDAT=wM?`AuMcVp!&mqh6UTsoS89a_^?=@QtNh`(J6NnQp{QquSc3pH7ld^Mg_uQn?rN?8_^_ZCHx-ygYHsf2_>bfnzye@zAHe)TIustXLxoBZ", "nS)#Kjp@&@kT+^Y>2L)j-S~~gs13_j*p{|1x>FF{|A>DDfCv$4sf7T@TMJX@uOMFBWC17e%%PS*=P>*^xQ{zuQ1AZG4bb`x`45l*r+~Y|_(7>7", "BW4do1mkw>{KMPaI2>i;#2x=4Kl#01MbYyH?TVZxs_?6Ye_&U_z-dx;7UuJMMg_o)P7hWx;6JoI4B6`;hnvQ@U+-<v?JK}tgXA@Zk3J>sg9sDd", "f$%N><aNEEU|6$XR5Rl$4+eNc*c2u_{4fDQ4j^FgF$cj@0%aI$yk8GbL7TV4hxx-3C55^*3-<sTygUGZ5H)J(z^Y{kvq2a?rQr4*5dNfG0TA5)", "sva8n?SEItSbyXm;r=1J{2}4+0JcG?92ivjk31pk*vntwzA)CUr+>zL04@AVdw27Y_rJis;`LMxxMbfDC!^wqRcpV%L0%8Hj2E~jLA$+#3!sX4", "L3iW%@E#w_)d(;H0q^oEJAJT!ss-xRQUv@zW^>>P{4jySlsH=c9=&P--|z>@508KZw}apWb92LN-E)uvq<#f_X1~);VEmA^5TX2dB#=73q6@pe", "1g~XZZUhs5P?&Wv8>lF%5C|XO8UPf2AAeLEtK-j}0-fmk7lM?3i2Mqil+h0l!3JUc)bs{#!}uv;M)=3{|056Zhro0l!Ji$~vcv|TJ_Hm#Yy66&", "5bdjw+kg~*cKY${o5lZ#{O6$>@cVG(3UA?cGhQ5dk7errB!&n+_;GlDTmoQw3a|zc;CY-jz4UyN^>Bx(PlIBx^fd$F9{300#HuuXNxmKbtS^8x", "VYuD=fpDOD0TaAG+*}S?uZUf(WPS05zGZkcJ{tQff7AeV9~S?IJ|7EBCFj*=R()2<%3mMO4n37lejS2j6<j<vG4BH8WNZ9Ppy<GA>i+}c;~#%I", "l2E`8`NqG<@cwY`-tUKWWvsyMe=5WL-kXegvjZedABShoL4OktAlJQ_|LhjZ3w<rs3qimBim28F`e8`xWgp1Z<KuSeLPxOP@%#y(LLac{SIYnL", "76QI@JOT{~t<plwA2zL4@-U+P8CBsYv10aBD?N?7aJ@7WwctB3>VtF8_wfERJs-i2CZUyVpT<`HyS~IR05R+x3;zH&*h3ut8~~0Nef|dcFX5PQ", "<_#Wz3H(jl7P)>dVE#+7{eOIackutq59#>7Z>{^kf9vCZ{Xez#^#0e{kLdr8eh=vW>;B*WKi&D?e-GCD{U4+B`#-1n`v1@QAMXEe{D0s6=lx%&", "|6lU|uls-7U+et;elPv~eec8a{@*+2{l2&M^!*>b{(d-TtN(vD*ZTio{;%Kv>i;j}(f&WD2k`!1%kua?z5l;2yZ3$Xm)`x~pUe0^{;%x(_`etW", "?EjzZ%l<zn^7z6Z_5Oc5&+UD$U+e7td|&4O`QJPH_P#gPC;WdW_+N^D;{P|s?)l$a{r|rA@L}OEzNz36eeeDM{2$Bz{Xa+W<^8|wclm!W|4;D$", "{{Ij3SMh#tkIDN#yf*y41AK4v<}ZUDeb?+e_&@vq=>A{f+4(=me+vK4v+#Z&$K?K>PwDwTACvlj@CWeyuM57ah2Pu#zR!an{X9PW7yZ6>Z_WOH", "U+d$j=Kbe~x5fXTZ|(KIU%Tgje(&`DhJWkz|Ih!o_W$qcZ|44Q|Cjdu!~8$~f5-fP>HjJOz8e2O^?qOe(fGd)hxWd={`c<xo&LYgf8F`t|9@}u", "AL0GqzSqhBg5T%ye;4%^_rC}F2mil&f5-HH_y4>2{eSuY`}4m)@6Gam|MQa|#UGwMV}IjK{m9_?zJLzPnZL{Bg@#0ARsJ4P&v=*r9NsM1|FhMW", "QU8NKKmWo4IGh$iv5T*gxD}fs46ZiF`mIrRN*{40Ls9-J{S=3nWqu5=+lu5qBCN58B*wES1y7$&&(R$7l&QuId>G$)uNCsPW2=HX0;}u&znA?H", "3IF>cd1=%1y*^Rzj91t)m7nMDSQwSSDPOEtY#MH(Y$0%JtqLCi=Kl0zji4;U*O&OxwEy(|p!hODLWkA>It6uK{?5N6)SZLFHZ}USs~AQ;rXTon", "f3pn#@@x@dP0BdRH}lULn8?G}p0a=7d}w?h=TM}~&+Ie8et42Uici38iX=XdhC-W<326Eu0_*swoi`pn>@v4n<js|gn=A>$te-%I0J~+2$U;pI", "9}f3!RzhBb9$>J4E%6E{dTlX|&E;ugz5Z__LTj8-@~vMev-p~CC+A48bXI4rt_{<l9u77_YYmE`BPQF#$K#H6WkZKgJ(Oe`@GaTtQa!4-B95#o", "tSn#r69_I3`%hKvelwYj*@J!(Gyw<;a$w1g-$`}9<&00jag2*;9>CD>&u3o|4wIU}>}QO(fu6I|z^6b2d<j%%<Qw9Yl7@x1@%jFI@4!6lmAM(L", "8^9`GPw~zCD1QxY7qK!Fy~?s9%;uL~+I%zghRj{?C)GX-L7ayOw0kfizC3<`C7+CD^0)L)<e;xkVKrJpb$|Rh+7B3(d}aVBYxpbb$ff{7l;@&e", "$u-0k)T7;fvpxpa7mtG?6%eMuy_IcJ_f-w?0sn`eFYz~Z*5qh>?>?|4`0M@@fh+!{%(Cteo34|rcE!Gx&uw0Lr{~lx2e&iBMaIue(1K|zaj*6I", "2g1etj2l1UDSkA5E6H*J02Nq|)=$CUpR}0xHBlUW8>Y5jrT(>}MZkq;9|A$VsC}-R`;eis`04UUfu#X+{sQiwIjjK~75|lczk$D}eLtwK>M}NH", "Lmz@k6C}%jFxlX<G>Dn${s{V&=$r9ddE-ncI^zZUU<nWM1CrD|m5<B#pURu+e+sX>vD*HPkLm`p7HmT?AfK9WNXOuW&-EGLzk#3U%4-fu^Q>XN", "qZ%mRo9Q7E116u!FyD0~Z-gK65A_N1B5%x&zW_r4vladUHIwecd<iDT7SjF%5UlhQ9YTWG@on8Q6#wBTDx84&9*_0X!30GarP(b{SLIWFI<`L)", "pbz1m$DTCHIRWx-!Yfvu7e=p;*ZR9-=!@~!<MN|vC-nF3<G4TzKA5gg-HU&Z%Dx7Ft3R<{0RCUvSOl|wg`doDe-&af*}sKmkHBpD8TNdieG1R!", "RMI-`Kc|f@ugU;HKumrN&;B9wKjtst*;@cwKa>G8p0K~b&ELuvgnSrY6{#|;f0n2L|Ij}jRt>p~KCCdp5uTFD{Q*t}e!yhY+HO*_`PLgYd<~w*", "AlSyr`hpSw7t%~|!J}t(=!UB=O6ZY8fD=n}s1YaQQ{i~1`X>H0<6%Wt$JMHfzbS|GEE_HOH}vY80#$R32Eu&X&8YJJHeb_q1DKMHK8FwKP;czg", "@Hv(ARKR4R1k;HW1e@?sbIOaLZ0tQ|>DTg-3RJ6bz?t$ME1owWd5h<*axefz<3{`j8=MJQ5SwU*s%kHcdHf6j=%#SogN?I(1D_T=2l$o6=HVtc", "3;4~LCd}-ctV+Y{MaTKuRs4>Y(gmvga@GK)>Uw4_KngyLE_p^io5L6#S?9CN1`WQkkZHN$^79Qb9>mZ?f7_mwd(giFK8*3H2-Qs=3<QOxUnZs7", "*0{(Yg4ZOzwIG={0YZ{I74g&LFNC`Oa8j^DjQ{Nb40i^8N<8yns=kbXHQJE<=v3K3WgF#OFFiOBXd@MY{7M2Uyy{R|Wtais(@pJFel5R*Yyq0J", "Oz_@x>3hLzJWAZz1j~M1EK}s*A6YRxFvEY&&%$20fDn&u-^7|6&6|Ot9&i2W^eO^U&y9?=f;_my*ZW0kzrY^?@Yg%?w*RWH-<>J&UTb;81*R93", "9@l@DX(_+K)R~XLevPv~#04FlT#<f)3;>0t(+}_o3?JY+r$NJp8+(zpELPKHr~zj2^}I1HSNmOMLw+OqbJ<tpxBWu;umo4puabFrRerBCZVDGZ", "<hcI>_*U4DhJVv<QorzD3z}36|7UZ6^##X(+++F&Mp4^<>7uEdMPmVTBXw&4;G+ZCY5Y{zsMq^d%)e}#H^R07broR?JXa?!@vHq;<$ip~5x2%M", "$=gpA!XIj^wram$FH`Fj2{liW=>bSUZgzenBHx(k0gW-=%_2e@G7+lsrSnWLXaQBxDFy&s?+hFI^v(G5z*8U7R9jtMatr&`x#erU{-6X_UUI$w", "HT+>WH*Clrpd9i)Bx>r<^DqJf@RP8|Q=Qq<1~vgMNPiA}2MjTH)i5N+Vf;)%B>&;wDxC9zU<-`^*^8ZJS;4b@&AB-D>#eu++n?ubM~K=Gv&aG|", "i})yCDvK4m70=_I9Dh*K1y(i<@t5$xUK!^8O_;k?8yGa@#7vlimxc#d2&!aO;V!7aW}B!iA)m^Cy3BXNO@mfz$_wsO>j7)eG#5AMsjviAE_lV^", "_n0G94@U{k@M*64N<YX0znq(W59*Qjls7&Qr=TSX;fK~u(qHulqyzDonDOxi_0Pb4fEhAo1e+QFt7}xy+xhwAWCK*xo14S}scpPgMY_anm9rG1", "%mkYLbkNuWQ$015d0eo}@hl9!ZsK%nrJx!#|Dm9ZXt%cT^Hkk`PCH3#APJ1vQ^t4k0i1u*%IXou!<E<I!X=s4+2GI_xs=KQ#{8xLTDZc&3P1$J", "W{>fNcCs(vue5VZekvIz@O>)tIWm!%eLC!des6EyzC2i}@X3t6JK?x%LI>~~eR}?8#M<*E9n5s!7%Kn@Sz?$h;2+^H0&G3qE5aGj7xZ8f5X?GE", "ROr-oEBJs20Fp{aEX2a73Nw2sCZB<SviG!rI^J&5A4Oh~4eP^VWgv>J2>n6oZ1!yY{HKq?KYMP{R23i!lV!{KU7!3_j_Vw)1dz=^E2Y{1Lm6*b", "kY~Jm0V2QajJrPrnkXBb5P{<dcq>f+=%ijw3K!^fkZgbnv-pZzWZ8#F^H<_r1@B=lT??~+9n2?9JGvpof-bZ<jr_CB3$2T%1P|eW!2YPBDheOp", "a%5BZqwt&S8}V29@I$%h#0y4Jgp23#m;8u-%mE<A)Gzo}cmSjCK<-Lts$!`0r%nVQhy>$2jm&wAtp2K=Kcv>u*_%5?gK*^Z{Hnfy>~00?XC31<", "I)?qcXW};QA9Gj&0xA4v5s!OM{=b>OH+1LOpZo^Ospb5sO@xT<f<=)4AMGLaUMi+f|B~dc{(sd><xDaImRz9j2;W+nNCd@T>}T_>k;pQO=UrcB", "HfNkOwt8Z-5*YKZ4#Tj>9-qiR01;aefLdK8-08dzjz8cZf1@IA#_+`6{RTj=rPC{`28GH707?H$^(UUX!-!BH|DmtF1Xuj)_9Mc;mLpjY!@GAT", "FaSxR!}(U-k8$TOHOgWV>0ilS6=u(>>)Rh#vn-p!CVx~PgB4RTcVxXMlc#?e8w2u=zt&<Gy369p7aZw%H}w@5cz5sNW>tjhOS1T^aKzCz)G)uZ", "S-+isc@E+L4&xN`<2B!Bk3bV=%t}(H)^1b9nZ&PCu(ki9U_;_sTlqMd`2M!<1A1Q7et$au^;|<Yn*2uN6mE((08#k%49VYwXZQ$Eb~F8S_PLah", "npPLcJuCIC`^EW4tM-%4;2^*1{$>D70Ttu&0XkzC3&1cRtfE-+6KigyQgSbVqN$TFrt8m|eiL8C1Lw&+1lB}*#b@~-n>Iyuht_MdE~Q`z>Nzh(", "`6<Kas6UX0^!(@h5&%_R{sU`&(zTktXZ1xJGI1Z)HwBBvvVRIca?$uPSk0K@rW$O%6PAz(RIQ4DsER1_T_U_k7-@xF?B~<#+>fOozk#!%Z{}~L", "QrBXRPX4KA<M^L}*ZP9b#9aG7%jmM$FzXLY+I?WzuG;d=$bE_$XX#S;&5SlYj|QB~YJeu!Y>(KBO`kxJt7x?V+WOfSlbU}z>M|lc!ThMGk8CH<", "8(XUKhiv{7Z+;5U{NNBMlH%%D_u-Sj5P_XIm+P<Nz!yK9LuL7Du4&WkcWP?yypgror<6nT(>2#T!rI?w*)Rm3g44gup=EoV)l%J4hvpkBTDDi?", "FxoUB(wi~zYaj@=r<R#)z4#hn2F+gR_8tsKdUxG3{U;tgz#p0*WZ+zHnrcjJeraA)QN08ZsvQ?|KdFTO+_L{Oiys2BR`KJ{vdUlmcmSH++bnI)", "I;HD@(==INm-Q4kN!{UM2(`4R_&jjyZ{lHuZZ4PJ0o@g_n*(0teHH*F_>uB3)_`C=-qrW`{#MqubAMEQS|}YCst>G(*|B2(B=~TM;0~>TqObuu", "tTx6IJjX@FC}`2Sh@y+d5><o<RMcVJ`egYTIyL?#E-tc9@HaSU03`ZzR>iiSe+5VRKM&xK_3mM-S!PnXy`BFXY)bt%Gkq4xgjF-88dT{NML`r(", "X5CE$6c;@1PLL1~|1&gDedYIox$ob7*LM1+dsS1e-BYR8yLGy$_y6uOD-jcBW?^F18^-gUqVbL6A|0n{*^K7=O9+g`dH6&001(vy+f*2~E?pmp", "_(|&?%u$Reh2?5n(#~K64Cv9!tbZT@M*fITT4{g8{L7T%hPV{ueShJhnWLr>|2%qMzY_id_@DYXtM+~~O~eDr3qOhYyLa!vKf!+eXy57se~N!z", "a&Pfl@GMQ?ZL9bgAOg?AA-gU9v$|ncU}V4@t=a=S)A^HDci9b6S#rlLHb4nhsI1UhkLqe(?y-KSzt4XIu%G_NH#ZUagcqxe?$b;9TtFr@{7|3A", "5EWAK;9{i!;oi@F=GUinucmAZ+x!sps^%_KOENA4f5C_MpvJ6!7B}&)NHvWf@#Dbs0#g1gS}pu$t>`N+vu4#q76@u;OK(FfPXT1_zY5ic%HP!o", "6UL+8C4t5KLh1cNJbh_AK^VUtfC*p8E5ms1<3EVbW&?wF_-$|g)UxhdpX77-AO+Ri|EmwoUZ2=lwLgbfU=s`msRGk9HtflmsAa3nl^#^#09h}X", "hKESB4{s{JAGH2LZ2-l2%=YiWe}RCIBA!G~K%}JT{1)%S2>{Z)99O^}ef-QO%ZNX~(Z9$5pW#ky_=``zMH~8)0Ggb)VLkq4KjfeO1h4{oc#|Q_", "Qsk8?t~FU`cmkE1zwr+DT4nT;Ie+7?m#>+Hiop@GPkFVm{Zd`zbx6MTK?)T==&+y}(fE_kAAd0b{wfdgpUt1w7ICkgE<gzall}>N25pAEb3fvK", "&;l3&tu<fud<NLa*->8(WXl_D?*c&YZE|R+zwp=ak8{?Xe-*xk1OHc8<4^3vQxX0rufW>jnYs7#&r1e>)t||qV>zhbA>qZF`ms8#w0*=6t(N~f", "_6l?I0JDDt07Cu@!L42;H+xzuCP0C5{v_`(SN%<EUS`c#`%^s!<1MsT=PCz#_}AdI(`A*@WBd>T_$%MY+5egQzw!pV6#hK^fw<@TArJnVztn+H", "9E&SWR;={@;UA3KG<2a;EC96rop7v@?HA%r>;Os>_5Tr!p((#LdHDAJ-_`B7FGA@!@t7UGa_{OJP+;)6NBMw%1C#J<i1`5k%u2>Tqw%x<C)Sns", "GEhm0Cx)k&p3uHZnZD2?KMHGq{{$u$z+ebZrk*eYm1|Z~jjLwObx(uO0sti=s<e=R{Yf|QGo-cU3+bEK$$kd@P2Nv`w~Fav`B)F|{C4~+t~dO_", "wty)=7Sw)j*+NVL{YbX?%Gl<aGJum`5u14YDgPc{CICwQ1;2p)94tvM#(-1kfDpCy{AvGG>}Y*%^RL>iT5}f{bI>I=oPPwl0Fw~_KLZgG{LU_(", "DnG=1`lf&RNk8UmU%>!nPvpO<?=IFJ8hPdA`Sbsb>HJK$O8fOCU@r0iH{fq%{2c%B!*APGKZ<RC=g+^Zh@crWBF9Q9zx<hzZT=kmzWo0ar%a#f", "xqk+8&$Hg5@~T^W$%N9T#V`dY1MwoiNH)Ij_e~uDZGZI*3G?5B_^mJeReAi)Qoi?0dXVw`X$l|W0VpH*O7;9&6VdnqfBw-&xs?7o(~|R7*+c!G", "PTDU&1dOWC+pkgnZEYITif4219+TG;RlxT^mel}5nhrh*{C3v>$aVc$W;_g<KgBcaZePVbKQf%qv40CLWBka%%>DdR@}SYbsORO+?rgJvitWoO", "dR!B}pN@$c#UhV>Zv7pq_U^iG_COQ4+$dMAvm@wY&h6R&tX>Co`jmcQvI@Q{g)}5h*Lz!EnOk4fb(yQ@L;M&4`AEdP7;nUw6ctJ!q$|6BwV~3R", "`B`l{vim(0Kqdg!5r9rke^L{hnyde87j?_PH_tA)f0BQfHaGE4$>dNDt9?iKc9rM=bnm=u{t4k})qMslulS()6#%<xpT@U;fC(@iBkL$X{LBaV", ";oWC1I(9xSe-XRF00>X|y)OXWPV9TPK*88YDb>e)v98_vj;<)~07`g&TI~KRKQsul)uHoz80gUiU)2}h|1Up9rq}!(^4PEV&ww5m>HL?s3lREW", "!u|}!js8ghX-@8`dVd6V_Fv3TpaL2Ai)xeBLhz6I^3qB>;@ARm0#W=|RN>T555{XK)9CKu5B*8}a{2H?iTTY&|BlzZpF6gi<~-9E`7hu2Q$hff", "{{;KPv=7}&4eR-B7KvPz)hDP1(5lzJr&K7sYfn#%AOz9;NHDQ|w(a~D#KVU*{wefpro8g978uX?9HXcK1X=V=irsW{(8s@-*Xo9UVGY~({ePH$", "f9FE%({^fUZ8~@PaKfL7bIxDp+ND+N@AXOT7TC*HCz;Njng8s77ywP!;W9mj(_6Q1{X--LD_{BT{P;5d;#dJJ9)2rMTKLV@9Y)JAU<8WrPp&<h", "U$^nv+x!*pKd4{KxEKF704D_H>d>C|{s-a<PfF?qNAhMD5B?U;HQW65{ua1)G-&?{O)vjbC8zJX+xHbP!9Nf3CFAYi{!Gw-AQ>Q`41eUG<p4qa", "ze{CzyDOVR0CxStuo~xosmW-U%1`<!eq{(O&+tD8DnqGf?<o;qm_Pos!T-*NM%dqqIxy5~sBh+<_wwie<9_2<uk}aJFD&8BkIr=U;-FybzycYO", "|Cy(nyT!%n=Xd3II%WJ*G-3Qhp!>0}LgJ{@s3BH3mAeP$dT3}1zttavvHm7iN?~rq_-g|ISU>qA3Vt*B0twak$ESai$v-}qJS*>?fAt*r*#6Tw", "d}Ha1<IZHYq=avQ5Axgoe{TLt-~5UoW&R-H+Si}O|BW3xDp9p{@Te}8cRyxAv@3jwkI_r^93(%9)ld>?u{?jwe+_^Yjtfu5#=1vZ>;9&HKjv@h", "@#r#RulOg=(T}0(2wf*bNBFIMa(D4&|M>`|S3lze{I)+`#_P@7f2v7EUu#b}2$}b2{{@oOhxmzV#pD8DpY_lT<44yPszaHFksld9_yX&0c9;G<", "p4E5WdH^ZEzTm%_T7VX6{1IMPQ~9$)RO#9Q{tVCjuV{1J#8ub-uk|8d__%Twi&uF?n5Y@MUBC88(`B74AcL3iN$(thC*c`tARV-3{}lc>RaUoN", "V{)c#75tOe_l=JJ1npRr%)zW-2U9>Y%uicaM@{uKu@DK2i}#P?GT;0eXzw0>-x_cNgJ1a3ot>Zh{i#%4k84jbGW1`}i}GZQ2#GWNB3P;XoPo)K", "(jUwMQKM>u0iMlm{2}#*FkHsmKUIi!|5IPd{xemzDXZgE<^V$c^ew`3Pxhr(wW?ViDs=;`AWKg_o&1&P@>u`K-=2F{>JS9+gj@Vi@?X>+*2nb+", ")ju?LU$vKZy>N%|AdZ%F8bB0(YJote%YSM?$3~6?86p5)(udX-wv)X(tA7Oif7R9ZP5nxBIwe*7xAL$M^?kNGGwUZ4NC7*40GbZ|7GGz0aa+(0", "Y+J(YJN%Lc@f&}FHJ|#kll^R(u~huRC*faJ1?tWIH?JR=X)XJRKuIuL#7YuWUfSaS)E~?M5^wBZJ^fjSfAB^88NZu8ix=@f0@=PN34Zc;Ks0?5", "_N!Xhz5M6{gMU<B_H!nG#cS>MZ}Bbv%#Fokg&&y?H~0eo$^N7(wf}}3jwdZP@(Oyy2>$}FhVl>dfR{Q~4om>2YjMB9U&#O~=g}WnmbNpMeIM~o", "{AvFN1M%%IZTuONomlto)GPg^I}se&PziLr<lPnjp3m@U?gts2=w_w73=BthGx*5lO}})1+ByEA{3g+HNTRtTnYaJ7qxpzPQ?z0Lfu&A`mk*(z", "v)`Zs;bXpYuRe`@m$R|FntyN{ADid@;bas`g#Zz6_qMB=e!9%7XixA(@;JhKgCC+a!ILz9!0LBR7r3{hVDIrv_>tMNelz^Z74W}u>KS{kXB+%a", "0#Cwey^s=63$vx-09+rze-!HeONYGN_<d{$ajZxbw(m<D(NpjF&-&GmU=vTqKI=*4^_W&;H#V-H=kuTh{}pVD_)dmsh#>xAX3O)l0{_a#xje)8", "Pv7-GsnPrzj+pvNKfpWoUX2kOM4ls}adyU#qxmny2~6q*64UvB6rWiR?$i1;<NzsF|0Ma}OV7-w&!OvUPnUoq>?KI<%GnwegCE*Kx$IbfGe7v&", "Su#iXn*G|^yq^E}EQY5&KdV2DvR-fTmI2fH;_SAS{EzC9<cIvhk=_p;!M@vo*4EPzH8?6Wfgk`_f6B<t+J91D3`@aj1SG%6(fO3{)a>57X8o$)", "C*MB&f-vDOnwuFQk(Uk61Rut~k-PYykK!}`H2y#Wf_y)iB~%V4{X=X2n||oCx3yj6S#Do7PayaC_z|0XEP?=~avcPKgJt$}VTbbu=DYx&SXQmu", "N`Hy{e^e1<ZFkk;-@8l#=jPMqE&Wxcr~ZBTGBH8#ELLkUG9-WP@MwY6JpKvy{8OR<Z`YZl)HGe+PtDK-J73fT#a|~De+G6Pf8c*mO{oZ$Nv~cu", "3JmE08om0FzmN?$35)`HF@I9Oq<nG#NF0S?o&HJbH&b=aWky;*_>g&93J(8O1eEi@8n5|mimhswwvjWqiWo=mv;c6w(I<mewZsl&klaxVTH^Nl", "_0FJ~%$LQ*f2mUcpoE@08|~Vr`p_<$stNhC5`IoyAeu-(KM1xAzz9^y!_<Go_AM7hG5nR>Mh(JximC-T;bMG0GxI6`IbA;kP5hMZELJpIC)KhW", "4-fiw^{0f*yA&KhW&BM~FP;Rmo=zvRlu6=^CL3>OE`DtOQhe2__6)Y2`O(y*8&~?HIe!Ij`6_|~so*4tn8M8E&;miK#AwhB3RFNxn+ku5X<Q2&", "7k!H=taJiu`MNv&ADJ^*_f5%b6u$z!Fs+QhMyvi-Rli7al6jLZf0}c@=8xk<=AD};TBqiZy#5K!($u{H$c-HK^9Wq}%^%Ni07bRW(Ha4oCbwn!", "{t>^e4vD2xm7dB6@MbyS((#n1sj>Pt-?kcfx9{d@KQe$7)m-`>e~UioFg%<@08U@cb44HK48psFL@!hU6<L4upOgpY9+t{u`S4PGC8nD;WuIey", "vFju#GaLNEPy#`q?jy(i`H`vi%7d=a6du{rFAIW`9M>9^|G_@H8~La8{Y9sd{yT1cGRyqRgBGguw!{4D{$@k`1o;3Qf8dD!07?9UfCZn#U-25I", "OYcftRezEAf9g-?i*QYr;4kEbP|0-T#W8vG4{aoW{tc!UONqKU!_h7tPXS)i<WVVG%=}^0clieY3Fqd_xr*BU-23{ShW=^(<h=L!5i2lhZG_ER", "0N6+P{C3^>@%&6z8!wblAh@B1xY2wE`h{mKi~j`2p#2t(Gi5FFFCd_i)8>=;g7fHr09_yh(0H*Ohjv=SJB%0j8GCqg(c+jkXaA@`9a}Ob-}x`X", "8R}KYFJRy1foQxp9lr&q^7$=)_%n})q|IEvK5_gt;BucM+fU@r0(MP;ZRh|dPs}8_(r59QKQw;^dR%4KN6@JWd@xV)|2V$NEp>_F<+Ok%b*?Hc", "=`8TMR;Kpz<)7fsr+7)gias!rkIbk4&%X+L06JfS`h|Wo^M5qu87Ho_oMa1a8m9`+6yKH{LIB}^Q5JM7LD{aDTsn0AqO}d0IcoVtEdNn&QIX&{", "ua&@i<9`i|AIWcQ6f7761k&Ez!6}gFm=(SKSxU76q^(cKQ{La$0(dX{=j|Zy`&O-T7B5Rt0`yk?)?aGB{Cgk*4ND%Yqz<}h5lF}JBIL@?ZYD+?", "WbfjakUSy&LUz0*%JI?{;eseh#Q;wxEW6$RkLnlWo&Gg6&6J~7zmgNCbRg7UEVJ4E{jL}DP#^^s;}msrxc;R~@Rpjz2U5#<{Icix$u=Ym|C(n1", "JAXZiuf{(7{0ZPo%KwThjG6u{Lyx;WcfXx=&Wit<XZRyOY`)IUsK1Fcao#l7mL4bRT`Ix+{0-wvruo6Izk?Cee!u8fk487R1R{vM?Z8REEBcFV", "GYl0<r|FstH9kw#Br97N12r@MO}Fu8e^8#j@v{J3ULgKUSn&QEF*%ul{td_YKbeS;KY*ZGTFV?H6`ik!Ay_f|e}dQk4NF4<*;4|4Ax0W6v!vnx", "@IR;wjQEE4|Fo|mBFugUR@c|6I~>pf^%B^_bMUV}63#E+0Wh`dQFaR;KrWL%{{o)GS^2%Sxxx6A((lI3A?r`#r}?^A{L|ST`D3}!v-qq(XzCIG", "W510o*eZV(oM^yAO2oUpDj~B$PCvkAu*7}G*;53$e;tO~D-!_hMIL+rGoTql)T&*Gclj@z4mo9Rmj(x%_<v<pbh!tFrK|i**kYc123<_kZ~km(", "*FW_P`C6QI&WEP^t-wfMdfQL%;>~}>y;ej3Jy~5E!5{)Lg5=a+(_ipUAOz$2s!BlqIF}eFL_^2op&=L(!}vD!gZvN|5F_K2<UWW(U-(%KrL}2L", "{Z;@?3W)hL{wvS%@(kNzCGz0!A0MytB~XN8`Lj3vZvRW0#xDLFBL?hm!M%F^ADUl`0^I%^iR2Lk88Ht!L?8p^gETr-;;B482&a-C_|DLsKptsp", "fZWslFf_GCw|93xk|jpByUOGE>_`9DNXq*uWPND<kLO!qkcLJ00=k~1sZgD_7Yp%+j4q;G=;O1Ca)J6W75{9@ullop+rN^1@UuKTea-yqD+Q`4", "n4FCobBfO{^5^2$72pYnc57+;qysqvH(+ry@L-SdM|XOEWBAYl@<c=DD+%zA=yUxXQ19Sra0Ml<I<BU1#e@R_M#yo0Dk>gHE?TL6>`=wM!W1~{", "_@ugQ)Zg<<j-%hyZTyihn{d<cJbFeq=wF65ZGXYJD*Qj1>9IfY(IN#J4wv%?CX4wPa)0D%FHiy^PG?ZIO&t^ei0}M>SWNM)NH?fV3=*mU02~O`", "M<0jsog3EFtY3k?XZ{JS2@3x@JHS++3l$2)-meD#0tX$RR(f!_lVADO%lXy&0fbA_#Q!t06TLIvSFfi-Y4}C?XayJW%WvPoMujwAJ^c2gUTS|D", "G9*L5YiVz%^p@jl_-r5iH~3rMiim%RR0Cq8C5!2T!_rxI02GB{;AGG7;iEuT<k}U{RH!xx#M9{D;D2MElRwAr9XfX{{7w5!f?vcv+rNr>H3e;B", "i%mEc{tYiI9^`>w$FWs`qneu%5dJ$+(=$ZV{L@4HWWpRH3aNQcKxYH^*X@>@J^lZZeq{j8Lqq|{;GgDxjG3367;W-gU;@qf9&kAR8xjGa$|l84", "u@AzIkS~t_B?$&U{|dl%C_X5)hUY``sh|A`rkC#izY-Mf{w?QSj?ok-{1aUS2XF(0KfouV5+B7q)9>a{`EC3842~Ytz?vYHNBN%ro1}jflilB`", "2lWg9Bm9H|I36_V=(+sLM@8V-xlsDU@jwVi2E{8!qA)*5m(CH>UkEW`0F(ZO{*<=fMb!Qazv5=In?IX2(TdN1nEIpQ&l_!5tAC_D)MEQn8UA1d", "Z9ac1uzUCb@U-LriX;1XNBNY0f0{p;B{<yV6a7;D?)`evPXENtF{DrOAy7_Fj%z|M*U`U{#J~%ptNANGUW_9nf2u05DbhU^oC!zrP2EJbYBs;%", "LdB?W-@!lqm7bd|r{QJ*QKR`E{8O=b;#V%k|DM|a{0JsVUj9~H{6c@?{E!6YoBx6vKhB7gGgt0H5%e8EU^ArPI)91&^jy{<LQ&8O)O*zs{}o&7", "oXDr3<K`-r18O=8_%PcDA;+gXn`Q1U^E7yd`lI+G@seA^_ojP~(-J17;~OI8L;PDKY){~5KMVjT6YKwKdYS$^I0eKeVsL=&{6ZP{43qyF@(_?X", "_@SczhxnP_>QDVa0W}vSsQ(3S-QJWx023GA0HhLEt{HQT{Ez}o&;>lB`D|4H&ZUC$G|C^}|HS%r2LCj*-{#r>px53<!+UDI%pZoZ82I#m0GQ1&", "Q78YPFn<0!e;Owloj-+#5Co{v(Y~IF{wkmOIiKVam;EI@0ds&8a8VL)$cMX%X$wt11TXTUweZ~_0YpApScLx&B>n>-Kb}DV3&<|WCCWd=!oy6y", "T$<0H!T_}uHM{t)Of%~0w{0}G49!2PTwpQ7oM9XaKd0eL;RPD9rcX~qS~su#PK`Z3|1l5q|BvPqPGoUJ{l@+UcXwyA)i2_8Dspo_&@qz@ME?W)", "E|Bp0(nLwh1&iHsJcSU@0#I09utWGTNYDHVBtMD(wfXqUyCsk08z}WRqgbe*|1q|>{27&=CnrL+`%|l1`>Uqw<_#pGzlPZV)7)V3(=+@6wDdp;", "<bC|X2>%2Ctci#6X79uJ`q86~`~MmjZlA?_Z~g+VNdU?kLH=m|3XgZ`6M^K1_E|rYR5W7?<4D5;3Wa`;W`|T2ch1lOmb%|yYR)PA03@T-T|e}1", ";E&8(&&)RO%W3=*lH*I_or8T5ZLg}SdDr)kXVKcM)2Ao?awT{U!av7i|G=aC|HNy}UbOV)u0B3LX>e)3XZe=$55j*Ge~!oY%IBaKIslqwm%tQ%", "B1$}GXabfG-~qzncsUlwKqnepKwTuM8VlEz|D6rjKqrQ25w8vOer0_znOnbrj~~Gw@cdv1C)=MtmePzi+Sj!&W8H7ygkO>EEvWwlI+NA@z|NoX", "8t?r;)fbS_8bAa<f9w<gFzftQ$Js>3Vy>Uc0F?eBKOh2V-2SbKYfhHEh3obBwL&3f;bUE}6AX701(rnrEd=X;>_k**@<<VK1s_2_R7FqxzPR0W", "V81JriC6>vCco;Dck*A<;IZA21(~l8<2R6C*WQU=mPiK8F#ZhqWEdH&`;Dif`}v(lgMn0>G3J-_Z#_Tq=l%h_(wyFJ3ErR6Kg@UjAL0B;ABZWK", "-{E5)Oo#Tumn~m5l;>W~Kn2zFSf{u>)0Gp4KroTJvH;-;#nbK?FytD2Kl$`Z5J3oBQ=7*A{s0v0XCqW62l1}QC;mqD@MH5PT)*hoR$tW7UVH^L", "_v16i*Zze^H0Auw1}*%MdpZIr$5(%MNAO4he=?8#q0wlF_zW)My18sX8K3-y0a<bU{&Xc9#s7x)wrt=9UeElD+&N9-3>$#-@BA28D}V|qAIx{B", "K8S9YrDRX?7^>s|%r5WM=u)ZtTaErj|1f_Gvi>Q))FsN@mgq3w0HhwXwIixt{n`A@KMfHABu<1?Q{+&8O=1E)R0Taee-y~|KY-+n2ydH4_`#!p", "b^bN)!|)%;)BI$6c}g$*1#16Lx;gZ#eArXg6<+`p6F>whE73!sT(ST-B|Hp?bx!B<vf;LofBd}<0Y~z%`Djl>P;c^5;HuT*i}=<b+n+0r(l%d=", "1y)naz*atgEH&@oz`t;kplzt%xQdKhHQ)FVhz3kfI4D1+bp<-GD*^rom}iQA>Omks|1w-0o*%_~^PA1=d;b$t_Ll#})tfiSOh7Y>wy2DKCHa0|", "LUe{Y@Bs(%&*ls6p_?ERG)Sc9U#!G!<4R?qNI&RukKzsfPnZgMs2ovp=QsWVe<1wA(P}To#E;W@)%{|xJ|6yQYxtSXQT{df!CQJ&@iFtN_x=Gt", "Xx>h5Gx3N94TT2(@=t()6DDBK4e6MGpPh3q2N|_f^EJJL#XBd5w_1NUdWV1Et=s$v$qVCZIF3vI;ibgCC^0aEi6S$AAR>&Dtl91`X49X+$M66W", "Kp_MJ=R*5C9*6?Zrudd~IX?#RC*}ix^Y7}4(&WH<ckwk?829xnkn-exc{P*s#4is+`0Mhp^7s5#`jtnmjC<B&f8?W4qc5)taaV`of;0TeKk!4p", "047Yq7~X?EqOJd^Wp8AU)A*zKldU;CAQ-ZdRJA}9i}WtWSvS+uyyds*tjpr-_@_TK0W|7@AQ?Z1%6j11a^j=>z+0>@4V1!f5SSu`V&njV7B`#d", "|A=q?zK}PYbOTpJkKl{EkA4D#dKmtpRUI}ODg44e2E|wT3ts=Bf8v1tzwoNE>->p)zyUbN|018vQ~whaxJQ5H0MU<+V}YGHjqv7hYbWt2CGYry", "iU6E`ulN*y01!@P>-o}v+_gYCe-hm6?J5AA_)i06m@{)pk+R+10)PqQ(2xn>CY^u;8Oi^W7w|v|%zS_P3Mu+&#GL%#e-I54`ILA_;AQ-gZM9&D", "02UDxp&B|q{-s7mU&#7qRC@hQsHfXo@&G1?QX$ueeo%<8%{PDKA{K<7-0mFy6Bpeo$MR0#5qc|{|ELoXQU5KS8QQw%ul<qT{xoD?MW-8>mTrLN", "GH`$<O`v610XcO}bXMY`37UW8ali@5DgUbz>-<u}f;WI9hS0S?@hSh1M*IekAesYjhc`c+bmFe8#nOoZ-@giw$>5S3$Nl&dQT`0iAJm`4WC&K%", "N6tThGDp}hKf%6&Ha-so9Mi-2)suM3Cx7Q(oiele{w2A*{2Iy_clQEWe-b|*@9@M-Y=#)APng#>3C8cGl?=QflD#l_Sy7|>KZOI0ky!pCVSV8O", "d4hl9SlEcVn3$&k=YD@Ne+v#E;J|<Uqx{0ZzkU#MA-?e2`i?&X0mk_=9aU6Z-BCUG_D;Uwn3gJ#pwY>8x|6D3@f-P@75zoND$INT(Quzoe}93u", "|KLBG)BqC*s)V-x{1Z6b3~hODW{PrUT|g(A0SO=RkMLo9`7nPnKr%CpZG%6=>-;v^lB4`~AV7>iL_6wW!);#v92nGSL;UObrtDlR{LBPz;;mfK", "Koq*izh7~^+JJbcpTcQytbY~O&;AKq?#p1D?P&fCtP%Jvq7?tZ<cwTYKb3>ZqxlXz!#%nAoKEIorMS@<#)5nmz-N-)PXEap|1bkAGLP{(hWJo_", "H1iMS<M=9i*Z9&T#Z&(UPyC1938(UB<IchmKg`5PfsY}89BCdOdB2L8AK&<|tEu115uQwO9*Sf6zXPhFzw<i2H&?fV#v$MMtb&vi-}zf60sIp`", "kTBaD2yeil0Dtg6SoaT<8eq#FGB!%0GjMK~f<Um5EC5eGV*UzhK(mkn^Nbn(Z4%A#n=eo1yj^?dPC1M{;0^nggNq0{@BowWC3e_@TSbr7=RFi!", "@6tapewsd4H{+l${wuHX>JaSrGk|jR*e7JioOOjn4FBYYwB|<53;8d8-v7vu<h}ov-}o@!X8udv5%~Z85%hUfn1%=^u<lv_5+mX;AHv;4-}xW~", "GJpxGpwdZ%!2pi9xT@pZe=$+03dq<o-@|M7{}uR8cBDUmLO?;L6X+g;$KpjZ=Mx%--}zqn0GPV_H^dHT6z)S%KdKD>cJXb#kcc-0`GA<}XZU{<", "PvX29Dba?%=3(dKBjoc>ynThO{{f$+ocuOBH4A7^HWa^-&aK-12TXH6oPQuwAh!50vmS_K@)v=*Ti9-<$@>2@O2#8G;J=xG&g1YYh<_^|N<di)", "vn2sYlvw^LgNo)k5;6&i)dcotT~4i^ihMX|P#&QZeC}!dD4qY3|G_*<_<VsQCfH2)(c6At|0_AthVzp<g=QhC=40$odPCYzYEXbq&W4S5kK<1N", "kX!=aPGpi<k43xD^P#2#`Gkg#(|!C=noYU<_J3EuXZXBKzliUo0-|qmoSEzI_LX7)Pk-Rv@B9)15Wky0wBG!H@cu#lN8{n)ri{b!p=dhulyh|r", "6OlhfJM7m${&jT<{Ad9b^08~h9*B>Z&5!&Wmk9`>3QMz#56|a7eCk~nGyTS1dGG&2@BHdwKaxlJxiy^C;k8u=e-!xN_%Z@&?+mTi{Ct{ureOal", "^EH5O;w{u~;A0O~?lf(6?-#F>Kbn5_ANhhmm}P%6Gap)n`T!+<8aF=3JP%elK99`S5Lvh*fAOduFq`=%{$SM56*-CxzKIEc;P3o#zr{a);4t+*", ")q*Ln4OjD{f>uk*$CdmMYpQZmQ`uJT$#wo43;7^F(gQ4r;Rq>n8tc)~KbmAtPr%20d;cZa7-#?)C=KB5H12QyRFtH<KNdgn6FT=K&i}^0azZ~a", ">i#M9vr|4#TP2juP|F80Uo6>PmAd~6;D8XnFd5AMzsA3*QJ3+q%B22}>DUAT4fOs?y0h4P#Xi5zBsNeVvkf=@|AKm5fAHu1r)d3V{LIh)jQ(mZ", "0H%M{pqlpT{}Uh?g@*XLZn*Ei;&neU$Npzuzk)DI2c$RgG6_fy0MEpK=<NPA{Xhb&cmkKd;$455{6E+H`u~sV>ipl^`S`z=;{<<?-v8eR-TS|H", "`~Q9KkKy<~-^==be~<qD{lD}2{QlqN?fk#z>-~Rk|DXGR`oGWP@P7}<<oq9l^L*dy^?q;7^M7Bfm-&C&-{Jk={@?cg`u^Yh_Wj?-SHj=hzr*~0", "_)iOd{d`}G&Hlg7`||&{|1aS`{@-`$zi*r7e?Rs4e$UnY!yl9SkKy|tU(5D>@9pz{U$^!CKS$*Mevje&{Ga3Wd|#{VzORe@Usw71-#6<2Z_WFD", "f2;j|zt`pde$V;%e=pVc|KGdw|Gy96@c-}q<@~>==KH@-CHlYDd>`b#ME^VY^#42KAMyTQ-#h95{eBMp`2X+S{=cuQ|3ById|#{Te~rHd`9CM`", "v*Aza?fre9{q^DR|6kYk{68n`JNP^v3U`CwKS$|rTj586)A5&s*W&%3^?&E^`2C-Yr-R=Ipzt6B)A7ik%lW>q|KIxm{C{ujeBU?i_<t|^@BM%C", "{D1TR^#0%Ne|dOE|6lX??f+lv)&0K@>Hk01z4(8R|Ihk==X}5U!T;ZT&-Q+gYx{iP{{0^KefWQm{D0DT|BwE^y?&qb+YkTw|Kkp^HMPI3{(S6X", "zA)k_Y%lcqg*<wF;}iepYX4#HY@p0~Kc80`j(o4=_?tc)gZ&1^U1NMhI6vcky_Bg^*jCPx=4Vu=zCk~CaI8CMW-*_K!u-OE_bMa*>G%-;5#L@R", "2C-s~egocvUsAhL^|klPZG%IZDtZ5*f8S`%!N{=QZ%qaykiNj|LzeI3{r-Ro0f{go@JodEQl)wVuJb~Bj3>ovr;Il6=cc@D=^^R0`~wCJ-ZYO>", "7!qCo+b|O9W5YWl09t>5TnhS{8CiJ+KMEV)ixJ33ncn`zaO5+P6^kE)Fn3CW!Oy<5G;GaPtM4tQ??P9d?HpKV1R;nIOj*}J2mOL3#GfA=@z>F=", "3{KM<9&LdotB7pI4c|;*^)jA|`=H<o2wvzOSAa_1xJs5I-TxcAh#3h@zn;x8B%6;F8KP%Em~lme3&63<_$nzde%s}@-AY7!vGAL2z)3QNrmT5l", "8JNbWG*#a<=)z;dhliIoLH~dUd}$va2hX7RIZy80-)WuX`)NLdp*KU57ajxxF9K@Bj$Z-xo*cSyHxb(pHHGr2Smr(*GXIrOHZV<kplRSTE}m_D", "wJKuxNc~BHMqwXGu$!fH{MEZEh7azuP=2qHY~3Fx4*~xI@Y&`McZoze1i?7b^*@QMj^{i|*;+bj*O!9ZU<pnyo(Sh>ML^9J=gjb28kl{_*?bH_", "-46VlsIDQ|`J-Fmdpuq2oIprgLrJb8*ilX(2ydoku~c^<0+J)zK@ud|AY~$@VriI7XM^gn1H80(ACCl>Mig7bW1uo;s{vTssThEG<ZhP6n?fF*", "2iH(%OqnGAL&JyR!F>ImZpEGhh%awqXgr~52%#CW@SbQ&HeB$?FE@w5%`eZ*k3gauijIN4zgu6!8n_aHq$R~n01`EtPr$&6iavn$SL6n-wem&z", "*goPo0)&LYsh*9N&B{1ZCT7)&PxxjQeiZzunJCmc9n3%6X2ca9fL<=iqphK6OFsskZiRRdzMF%mQZy}FVJ>RDhQ$BU&t`*qFF!v&TCj%QVNfHf", "WPCO)EJuh3AiX8?pU=bq8ob?tX!z#{JPTF~hNPYq(&=7m8iQ&*<kGnZQaMGj^i0(O1<$6N0s8}NhhX>(lgH?v48Fj-Yu-(B#XIIT%s<>L;qd?9", "^tS5JLibbOA0Icscp!KuMXtc1NLv!K&IpD4m9*XF`He|(hyap#4or&RV2om#>M$~fFn58{5j83U*4v?{9E|hXcK67Q%~8)$sp}i#;_|ryk6((8", "ZV*Q(7w10~6m#nNaEE7q4M5`?wIky@^5?+6Hs{>g5asJz4CBGE`F|usxLThPXzG|VZT%D;m$y&A06Y+bk`a!d5@^|neI+vhcIIjwMl!;Y)f+~N", "Gy$@ow@T%uk(~mo@tfnkw+@b1rK)1$GCN*SaYrC^_LT%>B`eJ_fuc(f*mQ>*Z}~F^jlbhd{}I2p`q4zew^I5ng`7W>C&Q1Qng00bU{RsH=lfCl", "z~kNJ1etz(gZpygoEAO+9|!>_%rzu!%L0h(6(<*N`$(tIbKM6J#W!r$-<WhJ{y!8GHt%6^W=dn><4e-wXjh`Fb0E?eV9}vU5*VvlFh0>gV)ki|", "iKG4~-^D!wHfj)(*vnD%reKvH{Xzq8ISvY(^Z|S+Jo@E<Uz%m@CeV7P2H4|zv*3BvwIriu+4EgKWpp_a=Gg3qi~$t3u5Y-4tKse497p^F9&fE?", "nM4VJ^1Xf{k}A9~{8P8dQQ+0$lpLkTud{`AKN8y263_gZ{{H^J**sk#J|B<mnbYB=R8J%KEg#bL8nc1p<3<m}j>C-zE-#aw{6M}gxUa~l?}fcc", "Q4~t?eBI@w#)=BE2B&9ewu!&$jw5+$;0*I$?Q0;*i12TA5jiXLz3+ijL~*x*)HHs-#&lZ3b1L5^q5M>8=^uRv<N6J4F?8KAFNRCNHX5D}KN0u%", "=7bHMzM5hGx?{P0cp}8?NkB22mrX{5ivmzYIXz^XV&}z!j=7SJUyN5a-D2^3wQ2`CYYKVo(f~*|wqAfJz422)5eZV%jL9DIQECWc`Z*1(n%%S~", "Q={hD5y<!8%_o8|FE?qw0M7m8-v20H>;Wv^da3X4%b&!RxM28||MFP=HNI$Q7zI}A&(uWxZ54OeW>RM>=rdPW-9JH#y1arBrloMImHnS6D2oJ1", "SmouiSL+^Z6i_(xwgE6(f<QKw@dc@L^lIui%^Ye<HPJd^QG3+ui17GsKMf{Te@gX=f@Q=z?OKo}dbHkBnLjKkdJVGuUZtdXiedc4W4*;zBMJwT", "%rJl7qCUR}6oNcok(*~Bh|R!=<jSTTjj{@+n<3corlOuCQkLC?qQ}!Rn<9MSw>Co0Jg%g)?keA$y<Z2+<r!Won7u2W@_?*73WZW9GuIpFXY<O0", "?E&go+27+gUXh}qgZ?Ix#`gtw%q-CJ92r6Wq<$3svKT3EyHqNR#J&fE%h1-`ic#<K2v5%o`G;#@#o?=2+oM^}b-&9bXDX8f@nm13{xAV4>;-h?", "Zx?w}y#<b^t@s2iRUP%Eu@b+?-6MF6iGL&tu69fUD=SFsqMyL!Dwyr2^k|rOrjGzXPy_?mpw{vR*?hl#UA{1eF&-MWu@C&rm*g_8j>onFaSed}", "o<ma37OK9n!>epJmYqk2jn+8`o!lW!ArghD#r4gB4sMKfL_nfxX-IT+rU1wc_qO)JlSlX!0k`Azs324Dfc~f$6Io-~vogc~@R-Muh*b8o7z=>^", "gEGR871~a=T|NKQH<$YgCp1hWhdR1#f)`mwAH)Dj!zfywSjDrnj;#pocNG5#xVA0%9hUt9sYbnh7S!M4njNJ+Q10$7_I`p)%O!AXm^}P!t!*qM", ")eT<<Mcy}ywZ$mqORGY^lzu;$*ga*H;zp>zofcHbZ4{&%GHe*Sn~#)vQl(mqN3rqi?jHy@7CECE`A7n#_(?GM*dooh;#W?WV#31Tg8>SWqZ2Uc", "l>5+IqiGhkB1MMwd8-1nHI?LD4zDp+{m~n(?9SHa8zRCbHHfq%MH%T+w7#^s)eU8Nrg0bs#su29Eu-I-jI=U;8+&Vim&%%#>9jSFj`Bu^T8?oP", "TRtq+H@{42(@D4Pt-pAyiafQdW>Md}3ru~FL2dpN<}k~Dvj8YZ>1@Z*3!g;DF(NYYz5=J?4~4#@o^#;TbAL@bK8>krTT(cqv@x6(pXp)c8odI+", "BnID_yaKgHa(avn$Kq<Bd;v8dnX~XTBdVptxk}2^QESA~x>VTdEmxo%HhvJ5vjqs7^z^)4%sVLqYsM}Q%$XMjI3Uo1`<A!esy?lCw|8Heu8yHb", "ts1%d_@>p=r9%A!p`a;RYVjS)7BNjp7XBsC(PEjVDc-7L|ELQ8FuKuBO8g1?-b)(*bZ=x=q$_j*u^#Y7Zq_Fx!7Zh<I(Y;C$ciR-hz0nLv1vO~", "RcY0-$ex6_*)o~o*H0IqT*mb%GlftuM4Za{9xk(i%v%;(z-9$@6E?_jXC;2E)ky|j0?`A&MUK(zzV7Myz^aE{8HCwboRaI?%oJWItXT}>tnSWo", "!-&GzOKVWH7$tgt77gG8w5`E04>oEBM%J*e0@M%lHZD9&?a+Qc&&Eg3V!s~gv<jU3En2G8OS2QkRU4vsgr%yJiGwPa&EDmbsNYeCzx2tN3+pRg", "Osi9kzlU8|3n`#6e+J6#NhZdvq+S5}_OI;(eQ~Ab<ND*u3k^-dn46or|BVQ~)Rtbn`BKf6c=Pe6dbr#b4=~e@Um6Z!YXQnpd^gX?eg#<nKD5p~", "bd=P5tv1QPkE7$0_5fD2!aiL!3Fn?rumy;AEz-*r0$O9H_N+BTK~;<%SERs_a*OXPV?I28S+fa+;xLn1m>{toBG6UJxU`EIh^Smb;_VCt0h1ay", "miGT@xuQ?3t}fj9rqOozKAyo__<q!XaMj~#(Mp(bfk59aK2X7DfHx}~jcQvhPNNS-6x5})MijG)E&@|wRvsP%AM@#S165_C#E)J-8RGB)_$sCL", "njRME)X}j8u8_b@Qsx~UM4sP-NSU@u{4<jJ&=mkzJj(Of>%c^H<Jg($OQ748(Hz@{{~p+@^fUZsty*yZhKb8f3>Kf|75AW+7l-*?g><T2rB)~a", "LbqAE;2k^s3ew6KJ72)7nOEl8rUPwC)2vrYHnU2I5N+EXvsQ^i5fa9|&z&I%Z}5UAO&Zs$SB^$sIY1WCqG?a!C654HxkacF!^~KMr_fjYZ(gO9", "_nX(iGIFhO3QsV>rEl>7iF&3s<sGNM2R2VqM~73zR;7k^qh1A*FUGDdyIk)~sYm_-`fi?lElTFjQm_Lt1wiS{=()ykX%{+-hIBu_08v)wqWnNJ", "ss9E)h^c4{E6^&I2=8xi**(w!jW$x9b^-7=BE&wi7QuS(DE2;~241jXaI_ge4O(s4fF!7=I?A<k@E{sa9<?gxlhG+Jc{R{;C`E{z9IfBxxm%{D", "wE^&sNv!V594tE!{tNCNSh1Rwq5!6#rGG3p3|B5t^DxwrKJ&GErws>{QFlh0<OA#guM1rg;b^*qkeRm`Eya{SKlhlW7Zi{}%gby_Ay7~lt|-0i", "T!LYPn|A*d`@s)yrNOeL0W1;e3B!PS1wVy@=hqNIZ(7sh6-tptr~#l_&<ga|rog8m7pSThw^Eg2VeSJtN3$yuNPpTkh<}<BmK*AeZrH6JL|9^#", "st|@-)c|g7L<gTWMF2utZkX3FuCIp|I$2V#n(l;dJ-bydfcfEWi=gLGjqrsRIC!_;<sJp<;Lrikv}3oUA3VR{Zo!pIrx1F{9Jd%`UngSmjT_gG", "|1c#w2+5G%@x8MJP?+)qUpP}ay%7Xj3S5swna|*{cJ6=$I0C5hRdNN+1vuOci80>fvYrwDmvm`NHW4Ol)*p}KjM5_pOPsqw76!J7i4Wj}6fXBB", "vu%PgTPx@UP4W~0*aqCXxhHNP99U_6Sc!8MfD*_s@~Kb>9x4*5_z}*zT(&;W+v<Mt$polG>ISgt9(@Ln=!(hWaq7`Xl<uyO`-$E08t*XK1nElm", "sfw?j9ak5a?`(+@k3%Z~ej1#pTCso<X;>}T&qgY@9-0Qr*+zeuWlwF8#KE5+N($v4iml7Nw<zz(`48n`k}zP*dFH4BVX-6;idce72=jA@5<_-;", "2o@T^Vgi`fFzEg5t2S?+w=P1}MZdzE!`qZCE>YpDM4p9BKAcy2kEliq#2o^Gt5oaUY0?fIzuJ38n0*=)0gT0fu_&}aqQj3u5CU?KxOcFBG~XgZ", "+N(uBOKPj3@LT>R#NA@lYj!=b012j1t2Paa>8>$SmPPc$0tX+(ODDd6KaCTA7fH2Q!*FBp-%3;QyJJ8-r_-tkR><Ysn%MGHs&QS2xK=b%#!ciw", "DJzAK_NIz}@QxKcvvT7an1SH}3xCYGHdLHK$O01`EB{gEDxp%PsP4wYkl4jkIKMeg?V`xLSPvMuEH$zHQP`uFKZ?g@czqnkA<}&d+k@6DgP3z3", "k!XK?GRv31)zHM+l&M^yp<o~F56`L#uU6NybvrSKEyiLDAMqc|<YswP`l=7AK`#+Er-XmtI;wHAJpD9&`d8s?jJ0;X#1?@!?$Mw;X7DiIeTJ%=", "MQVT{5z+nWaQJ)}m(AOlOUzZ8Ya&y2tA6ajPak|Z*Q1wH`G8CtVQl?JC8b_YRiN&^j`h;24q5u3u}i#Q2#~8*WUBMdFnThsazAexkCTS}VQfnh", "Cqzt{hofzc1StRDNOTUsZ)lIPU@g(d;lZ^koztcyY6yBU`ibchj|{~)dx*T<{81uCpKO5u@F<`r+VA>-{suF};zorUY7y6VYTdg_b{0;fijn}O", "i|Ctp|1z5|v>^UxTA@k`r6T+R9f0M)?{5>TEUAYKfX*@N5|ouvLT`Re?-<%a@RV!>9;`O>GT{CAd9s$5u#Qi{C6Im4N$-z|*1yC6LZtLXA0L-O", "WS!dW#mIRTK1jK2Qc7KvfrHcl_y!b-+^JIKs~X!InLCw1Raspt1R->q6d<BD({3efWTnn<`#``*&^H{1=zKB%7YKXz3@&vte{!q?2mxR`Qj&f8", "Oux*_(KOii?HM2RLz^5ByfwFA{0mLmD|gOd6iZI6p;x(&ojO(pf`!qD1`lK+_hdqsTU#4r^fgC^gf61JPvlZ%_7li!HwojsEzC{eKVxQp3g9oj", "iSZKRmhgZSN)^NqL%CA<JcCok)i4^{4_Zky=m0+o^ZZOre~#&iwX!GC{3BDn;EA^sy>%pESpXBo1BtP<kHWr<UH%{f{Ez9`@?1^ZsPYsjHvf|M", "z$;9ZNK2N#C=*orK-jS5R-R$_{nS}=B`*~$jz<{(@UfEct5kSBVFEINm!gkqnK%p*3;?qdW01V~8fG8eN1w3+_!lqWdJe*Nm#s&WO6DSybf{lG", "occcrT|J~egY18riOk?J_|q4S6^U7?#YBu|+oZ<rUHPgs)DB&e@#|K<kK&PnFAWJU1k%fPej_Y6>l=wO_7695u@voENQWBqj2~KA6Qp2(U_LT=", "e3e^~g3tsOI@iDWYK+%|9r)m%-EixBA7d8>U?(S;U;=sXSXjE}!edGqd<iwM0b{a|g85>6AIUvKpVhfWV1Rd++ZSxN)P4n_ExAgee}P}p=IzSR", "@Y;RgoGCq*Oa}`aqUgo=vP6IYnSh=$N8vKPx`==Q0Gder%YYz<>kh>{h_}?6pL=Eg+w!d&OnjZi!t77tx}nN@?E*1Zn?ChX7^~6kYNe`;R?HSD", "VgWdEj@AFf$We3DhHpAIWRLg5#)lpNX&D*@h(Hr+Yy8vV;J*Vkkr)CG=>7}<;6jy?2sH+e8572j06>m{Tpnt@$~hT$_|+=Po9Mp)>>p4WfFopN", "uml%gKkEmZ)a`C8nj8IkyZ}li00kuU{scd9|7s-3%l0PvkyTRBTBSzbD%sjTc>WCqx`Zg<p~WoOWErd#_!|5>scPkxY;G;vbj7g*ua(yWeJYfO", "^gszP(<i<6Ll_w{!(5fdr^gI43mwb(`lY(~h@Sr=L*}(?U%<cJBU)CkMU(jvQl?;sBoRQRf=%0y$SL9kQA`m?0^<?3O&)~v;$uc_tP1syZWn?I", "A>+pNj8VR};;JEsk4?ufArC|rSo{R`vzrA`n-%Kw;aiM;$88)nh*<tLIWYC?(#_r4Y^4+>V6`u)1{0f1AgMc7|5RMfAL@o0qhqG@Km`o*0FxW_", "!s880c$<LwHU13vWlQ@_vE2ajIjrp75d8TA;`-G5^$xT3yK3G0-V)hILC#mRDO7ZBNTk7H#b~Bme*^FmN`3z{4`9Y%o(ZS8<igyOHPs6W-4_?`", "A^<|-RAU7ye}R;%rx!5pOcsKy47Rn3Tk>yPzVfW8bSeQb3aet<Lhl$}fQR)4DF6sawT4VR=-w@z=WONy>WOG-92TfQi77~7uRsLQ@ZsB6O#XL)", "4u9Vs&>w|=kL_f^8f+dP7(74Fg_t<Y{$dR%C$DzB2AoyXR=aBDW9}R-J0M}noWuqes_)X!6;l{keqc(RyJZw$RINNdx52jmyNu5by1J;OuPK%z", "@^6pS3oKpn5-0kz!Mq%)ky$S)OXmUcx9u1C2tR(Kg2i9%d|&J_KI~Ps1|QU#5Xc^{2#`LK55q%-cXjj(+ISaHwERf`6-F16{^rB)#;1qRWik8&", "azz}0yupJgXV4d_kOr`Qc_YCN0s0S9Cd1zVg4&7L<65?&avXlN<rV1@ocUvlO=Vn$9M3lb@p!y$mMmT(E~zgsNm3rIeu5_LPw-#A%aj0M)%*>Y", "t|z`y)zaZ=u+0|`75#L5YL`dw6#7@Z<EIh(A1quJQ7{CU7zz>iFbSI=_|M_6g3vJ0PY;K|5_9kK8IXle3m#?sVm`!={zD6_CZ#3^IAY(o*iM$I", "6t4{kZ}TDlsz9onc3v3Ahy9KrJ%lpJty+L2%o!;OE_TbjUAprZpWv@<(WdQAJRz6%vY^Z0NBa3?yfkdQ0~xh?ihgMPHZ=HDrJmwO!E3isq)Z#X", "(WxQ|NOKc6Y<`|18rXni>6h+n<;(74PvmkmvkW)#{#F9;1w;WnaxLGd@9{HN;@O_!G5>EBVWRr#ZV${C{z<Iyo44MEEF!Q~tzF;&#=CJOGJf9j", "Q!G4@`T6n#zq|Z7kDIf9rw*NY6a2_K%R{ay{xFK$EPpRiUUu!)aDEVNbN-sYw&CH4OjIaZw3xH_vt25s!JwD`7V?V+9=o6cx86+-Tfi@n@Q>Q#", "KnYLdOX{O-_xK<W%ppTHN3Z7wLcIqNMSJk(FN1>W^EJAz#<U~BpKV34`ha9t9LL$36R$@tEI*Lt@V~Afz+pVNpS}tYVFByM$+8b*9Ij2|=H@u`", "M%dn53y_{7-^kiAOaV3YSH%EO6Mux8ei|hU&Ad2jBZ*>$R<o631jF+>18U`qO5)(lnQ!3VJ+G7i`6n_`eFOS~djR~Z3GwH-JH(^w@o<Hb{QfD8", "7UAmc>hNJE4AdAvWp-MJRFCnL^AW=zf_0F`+q4}A@E?UuC{T(*xA*tw>*M$LKbJ1^hX|d#KN4^WGh^r`=eiAF9-QXpJmNu23a;=6y4ydAYOb$A", "c3;eCCX{2EN&_x;)gF>;4W-@#*0LR=J9axbD``uekG;8n@B|#682~1zYo{)-B;#f8h?@uU?N)!K>6dkhEN|*l1#R_ymh9iasUWwvo&%FdtMRs2", "{UgLi(Ib=qf)32~Xq#IaJk6W;PZ9Ors2_Ra7xnSzo6nbSVd5rCGdGLkhvT|{bQz&?{0@IU`-j`(2>?R7zHERcGZjI@i27sd{wDT|5~j8?vE9SN", "@un$v1JrH5XE(P#$?M<2mY$h_pTQWC>5%yke~o+c8PvCS@&5&lG3nvtM2~1OfDqFu1ds#O%&JA&ZvG)$u}9d^_#cfk4%FKNadxsU4}ha1b>A^@", "eIiJc@#m~csU*#cv+o#p8yoULcyjRJIt^8~lgqz=3Rf=N;A089eA!X`T4RRwfM8pZAM-Fa@sOQ!caMhmr7%$S+uNVnC~^AR>DV3HU#H<e@PHl{", "bZVaSDe|Hx>CzYYea^QkBmPYI9IE%j#{bH|^6da{S7Br!`f7b-K<*Ys2`DN*GEviDQEg0~lDBB@_=|@}4-o{*k4+%(&-#FGutEHLvE8ihhrkd}", "d0}m_c`n&G{{Z~KyISq-F~&$%eltn}ovMO}PfnYguGgSQqm{e0zwuDY?E=V}Yj^mFalc{Ra2(T?>TXvJz`@mLwD<r{DXmH)$!+A#|Cq=4=8xl0", "KIN7_g|ZK!eEvLlERp^Gihtr}AU2Kv#(f7^O@7Cf3zM6)OF$Xm!~#OaQEu=b?SQ;dUHjN;0#d4`iA2Wn8GU_qMB&D30uS+Azdz)8y=QJ5!-o!Y", "sovS`H+6AQ`D4gmx=d05xA>dgmuzDx!^O+@KZ9+}w^Ao1sO?#Ruv;Z^@V4mWz`^)-G{OL0A7~3>dn0<cxgKfh&Ao??EEhk_ml5}2`g-K=_`mDt", "$pEvLzr@D>h?b<?Z1fn>hZQSldN&AQ8p4M0@<&r8TI8kl(N7#Q06AoF=k83F{^38t%Pg=W3VLy2)|p@kzy##B%gZf2FN^Ez;e+Rv-22*QmUwjO", "f*XH{BNb}X)wOEWPX7?@v#-ay<Br_jfz9n!99L)Dkp4A{j&~OAu}@m2hhwn^ee4UL{LFCyf?=Zjqr4I;wdcrZ<XNj!-N%+c#Q%zXm3=laInT*?", "FalTPf$q@+7TNJqhQ>2g+9=*!;;h*ghDn#dk+fS=n?#u)_yd;CmRV_|LCcEE27aH({v!!e^Gh&A>3nkGSn1!nSyOKct41lP*}1~i>e)ZRGK$`a", ">>*DU{tXnYKd^oVbJ#mqdjKP4p^>Bf3WN{-(Cl6dxnuarPLCB3s<x<~LFr(L{Z_c`PlK~08EAB|wq^Z7{X{Wpbkwds!+mG50*th~f%5)f{t(}g", "lqOo-M}P@|bmPSVB7#@h@n3;V#Jg)3elz%<T3+wq4&8^&61mf_DLG{qO>m}wa@)`Fwk<n{?ds;mEBwtX{zul&`!-u!S%U_kRbgfPG-Xhn`F;?p", "(OrsXwhR#JbrS|20Zh}}F*asU0&>6U1h)SgEKuUFj%Hv&QnnyFX=jf?g?#d!Z3KOv^WWIqIvGNGSKvz+#rb(-f`AYU;r?as<_Iuw_>O)DE<NTK", "%x?1cojHu<H<>u$Cdz*+l`65ka@%WbU(TgR`=M8MJ2w7B|C2tU<v<&l`W67n45{D5D@Is{_q`K&*C2TV$N@~__$QNIw%-~X#5-OLf0*00nd8Z6", "QonDHB<W)%J;?%469dPOPcR1n{~9u8fEERX;7c19PvRh-3f*xg+l)WdUFR3E9x!K49F_)iS3fXLC4Uob-^;Xs*J*`7(fq7-fElX&TRW<~Rfl%l", "S${5mD%%&x;_iOc90dLF9h=s3998GO>lg&{<WCraWN71Jvm-w?9lqiD?Pv_E54(uG4dw2=YB2(sq+}3QN|l-j;<B<lJo%;xYaP5C0>Beb{>O4}", "hL7T6Til!{;A01IHx?IsUH?Hh9581N$ee_9bxP|05G9$=(QnuE{}lARZj6FgzxpZu)ArHY!hg*^O(RY1j-tnZXua|OL-^Gq#;w#0Z`>8UnP<<2", "L;#uqT7%n<-&n^up4bBF<$9V*%=Rg)|6aVr#>U3dc`196dA2NA%~Nb|PB~_Q^8;g7P;%Bdijw#H7ln)e%Z(a%r2c2^%X<g@p2jyW`4fN0;NiSG", "$M_6f#ICM)O*UyO>V~KiQgfKM2!JDW8|z#L|IGXNYX{hsp+7+mh@)fvq_EB-eiQ%$Jav!cbV~4V%s$pO4oU!+-$>(H9v3564+iG;C->l?LAJB-", "elbM;)7ybA^nfv!0A+)?m6Kb~?`gbSsx8s4xg<1^x)}$1nJ;~u9snFPx^(4<9-qwoxpo(|mMt*6EUCa3a~(U*@8D(Lf|B@f&H%Lkgg*!_16{mi", "-{7Igq94`ORn#lT_@e)@tquGceiQlCzy^WS8?<)6p=H`zgw*WpRT!E9;i2h;)95k3nqFRL4u33--5AT1y7j>1ppBm034|NpRmWA3X}Mp>E0ZQ)", "hpL5m{3h)#;TbC{mR42+&<}1sZk#xG<goyp!T#?4$D-cBc{T@$|A7`3+}y_tJoqe9WANuTyd164+&lk?HT;2b2F0+G8|hN0FM9{Z!PMK}G22yf", "f^lK_f5O*U4HxsQ{-6&mpQk_A_BDw}xFTWNZ-x|9h(Gy@_?h(;agEe1-!I{5pE+gj;XZK1=eu%U%a?v*&P1ON2E+iRa{FfeSy~)F1j7qiboxlh", "zu=^scjW=%iL$Ub=glA!Ul$}@zGV^64)5f!o|fl&zrZ~?9g{Q5Mt~u_3ooYU0GvagMz`I#T{CtVz50A*e+KV<`TIq@cQ@9zKrChSO_#`DGh;{m", ";VyZ9MOXLx!&%wu^A#~+Gx;elr-#S?{4MwSgL#BS<uB{os>*Bo9&(N)l-<|T0`hR^&5yi7x$XM<PX(_$$&bMcZD)^VM?ej2mvIro#t2O+_!i>7", "{Q1wHkD6fqu5XDNa|O?Xa!`g7;2s`xP91s+(rFLml$`F3|1(@xp&wY06`M0X(`x(R(CD}q5|tjhK1D_#*GQ0?ZXwoo*eU8R=gX3yuj=-@{D~Z$", "nEWP(gC}(Qw74o_t)e3#@6mhOfGM6ZFVMM>-gTW+apop4giY94)5l~uAmH5F?*Jg3IJx=B?Y#n)kbJp*@c%OmJ4?EXnTwyy{0qN;_w2N>|B|wY", "ci<A{|Hu*qXMflQ5OeF$$I+VqfdV3^wDZfKO*f5C&&oQ!I`r7TQI3s6{1LpxheuP_xRCSfYxEfG(!N^V^>ya1#-f=YD%r*l@Kcso!^wkd=jH;S", "dcW~V#jsAV{8{Ao<Eo2wx$V@x|Ed=J8^}6-6G*WGIl}>T&h5*mz4QMth)+5&%gdAFATJoe4Tq37_5*+c$3Oa@#2^y^0j=9d&AfI0RK}1ekxm8b", "_cS-40!r!3<Lb8mfk9EaR>$Aqg5X>a=wW~<cI(!5PW7ETyS(VffD9SA_P#p*=Ddg{ZJ-3@#5|RM+N$~0W`bpPGQ2<Hsa2yLsLzjJN9cf(aV?Ba", "B084zn=Yu+@vOhB!_CBK5^|9uNhK}aO%qkPfKD9vU*sFiFgW}s{s8i)#cg<SKP)xl{LP(R{iI!&i|OCUaa;Z<NDwct|4_E1fzLs~{04q+-u;+E", "6N|0%>%)JNTyG`izAD}QgZ13n_TG1MA3(Czv;af#aYVkkw7JulP@%)V&D$6*4zX76D|YIa`HhN&^#B4<uL6$OY#t$XIe&nS!AMQ!jSTK=t+BTz", "-7ClhPimXAzyv4IX{YU9AD<?3C6mM%fJ`C*KkzBY_z_q?&rp}=!+qer5<CImfD0=ByDTs8;D>(|EyS0<C{T$n6QN3$`S#&`#NB(I48dRDhu1H=", "X1%oJ%e1}zQa>6QYi(bvf~WWsQQ9~_=<r`Ht&Fc8Z{TF3>r31_($<R@5;{m;-V5qEi4*0`ud)?XdTS+-V*gXH*bRh#7rNXnv-2wRVEi<BWvqY4", ")BdF6bB#v^>P^yNr(uh~AzhEa`IEOE@X!N;VqIg;aptqdg9FfcSNli=d3eKD^2hKzlJ`ar-|||2D#F^>^k4HRz0U*qD(~VhfNYxAHDRdmo3E|`", "gq{AV&}!k+kx8u<*chNA@<_(9I`>D%yRCqfx%nuaJkr-Ww8aA?dzB0qC(U0eUSXR+-MiDLk7mVz`)UtHXMe$@5qx3r)zXFwOB*##`}YjgFjgFB", "O)vtHZr|brntwRTsqxAGewYI>c8NcE#f%%%mk21r1=9Q{nc4)3T%CD2{snsR-glsteqsCz!~jWzBJYKNKwtG|iwlGUN6A0L);GmX3n1_}3<Pk1", "p<|a9@F!m9Z=JdKQ>M2u++D_#%Q=F&`ugWhdn^X}bDZNR<#29fhZIn6ft~r9B4+H4o}VxExIcka=sT2UM$*#F_<^@7a@hbucIcbXc4@eC88AOL", "(W6o8lijNsdt2T{ai*wvl%i9^=yJqOxPQ6$$r>>GPMI(X^ZKN^{I)|WfX<`Owjx0?`G!x~W+2-5Yr-(SJ{(18i4;4R0#W!F<=!hR^5e^}F_06Y", "&&SX|3k$;5JXS9Y<DcDNkRzhnF!}tErKOFPu_{Fz0Pn+?XL<hqxEqRw3kEv~Z^qUw%P@F4BKGG^Tnm`s5Fj3pGkMk#RClNrv^*I*y*c&je8#ny", "n?c{qKHQcxeC|iI*7O)Ut5U7HyQeGHS<e4DnmTkS|LPCs9mVEwIA^#|(4VDIqYpPx$%F02fD26k%|$o(uK-G5spk%(A80%2`ka`8r%Yh6Ev@d_", "47r57WrNrbbtODZ^2Paipn%RYWIrqyNdp+UFo7WcVf+n!5YYI7QJnmMs2bF9-~diPDI(7AIrQ(~^F5xHG&YkgCXWNbp?30v5Vr~|?R)e<9Y)*h", "ejPw285kKxcH(59TX+?ux3)|nV0~He6HRFNAFmkGCUmc_t?I$Dy@$fLoh8!rhCBm*`5^PZ=uUC-ZXO?e?LU4K<ihfMo|B3h1>9a>{8^&{hUei`", "=V`wc97kV){wsBJ$MQVntDPB=Bmj23!T15uGr&UG#r<XvGQ!%zH#Ok9Kr~r+%Kr*$;0+q;_=)VlTV*Z*Nk5Foe<27*16m`O0NUDRM&~{&Ip=Qv", "e_qtR?QSSMCRastuYRGJeS3X%9B}M=4mEm@?Vs@h9UTsf=5PceM&_Bq1eAV4rxo7_c>NZ$Q8r?G2}(~ITFDQ@<Ta)#`1tCKivP(Aw1xD~Ixz5S", "g7QHNo7cH9*2nVW8`!FPw;Vd%poPO~eFB+oMKAh}50|6}5ArsEvHa_tr$n}PL++Dl;{gwp`HO<u`bU_<Bx`#M&2snv!QGez_V2{7{%7?Ilc13+", "Ds+ynAKOFow`kDuWd%?p0>w(&uukXBj?2scZ&ftc7DWCGUJ1X|>~Xf>w-@d_{suQicz|7pX)ORdbmXFR={&fd#dXv5p>pR=gv&Wnjc3OKc|W33", "@I?n0jg|`E81C_4qa&#1TRU$`r(?ae#@!w=1<>BS#__uD+17k2CJIK@?rwc&PyF>*^D7_m+*Ct@`Otw(r#ZwyPKqEKj+sEhU+o7o2n*)ePUnt1", "24CSH5y%Vrup}N7SYGD5OLkmbId<>s|1<ifZ;ObPll&HKw0QL58Q%^+Vy2ol2Xn_E>+?UvEG`qywR-g3v6bST*Q3{X9BAEqHnw)3i?!p8Bf(5~", "8Z&HP-7p5-0eJ3y@t}kJ$4)|^t5&gm8qUs^in?m8DkN*CKSknvr45#yW`IAyl@dBKIGwBiSl(~sL21&e_RZ_ge&9wPi!Lp*qjIGl-2dPQn~IMo", "5Q?Xa#<9PO;0ZR;3=d%Z`q`=K%Q{sc7x)F=>G1itgX92Zw3i;J07^d?@U^S*;=;npKF1deKG<*}WATK4-U_q)d!+5ywV9*m<AZ8F|A0MXEtkW*", "F%`|wf4~rMo{R1&xHVr3kB1g2&6oZb%G=x98kVN!zqm&A=)fn07XBFSFnP+@w|>jecjUj@Iz`<(YSpZce!a5grD;F69HH?<_od3LFf7awsB|G+", "l_>wj2q6SWAhMRs@L^bpRiyp?|A-E)`@6cJ2Ul?LZrmd(gYn_?#>at3bukwvB-pKG3?Ib+=RovJ`XgZv0aUtI?f*0I>dYrSYn28FOtGQ*{JS_A", "J$v~WHMRNfWp#haRe`e^SQpceGerqmFDC}n>HyeJj|N{(#Yo-Eb3FXe{=zr8S;FVn!H36TO36*X)4KBcvG`Wme)pRT{D=TTXUFSr&SSq(b87j$", "o$twGUHT4RNCa^%^zM|a<l5C*a4IGt!?swx4&zY$bLaN@pKmPgyK>eX9U)4ku@Z%gK_hBJCk`CP5pN-bkh7=m%7NDn`ZsSa&5F@54d;(qme33z", "0J?3h4h|2_kI!>F$Q&PEw3Db)fjxq1!2O`}fAyb#6O#?wh3Fcg^UFK{k45F~55oj2A`bWXD?m1W!y_Rt3gQ4%;Y3`J{v=#q-)<Wl1+^}5`<}#~", "+;abjE>L&BO=kZivcSjkdza?dYOdLEaWn_Ud&d?uQRDlL6|U~*&K&uV3m@Qht}idnXU8x@>GD=0C|aj-bd$%F4i<NT<Z3bUceii^$3Ot!uTh;c", "=InphcWf1NBv0i4(aN<7$(Z?-emgo|p8DMwq5*x+cz^i^b8?!Lo$XiCg5}{tnUX0vFdP_vXE;CbD^=(91{nz4_^7`-oa4doCHGw!Bm&oeKragm", "lHSqB1XJ>9rRSyuH!*UD#U~H(=(uVb#1JP=9uTgB*ogsB56lQ$`Nfxbd8z^Mw)uU#9f}w>jG8b_TD;)@<X`n>PvX3iJDum9urW@wb;G#%;>G@X", "PVd}eblv_Dr^?f|W7_%CP$^L-NR_%3er)=b0qXAV8qP8ZDPmZ7KH#gDb-zi0?WnDmw+Y53<_TEU`S|BuII-jN+}nw;L}e&$(Y>1f073hEcZCiz", "&2*o%8`EC-{Kxmhi84(Qd;Sgh%+H4|0@n;*1?7r(mbrDRa4pHV@FE5h@$5EGQn>#S@c^EGkK2a$mY0HC@8C{ixU<Isz{iZRo_2^s+y?b1<^0YV", "er)7<=V|8_w<obha85s-2<_CXYoO0VeQ|zibI1kpdvKmJFcm6~r&ihL+FDqU(oR1uP726)jUsA*=Yd}bJ-xfWNzk{3B;>(o8O|wookkxF+-P9d", "Rt_m{Rf3l42LawdzR>LK;G@aJw8xy!AudG^eYL&metHn2cOSTL)K59hZb{#1asEb0e=e`)=T<y`J%{lxet*Erv%v$=65$QgBhdu@0G>7fhdmH0", "|I&X2{s0hd8@F|litXRk0s;A9iwhUo83=0&NTrif+Qr!0cfaZuH~deqI!&HkF*dkuR={44#bq9k%$Sf%J-G0{y>`IhBls~(U8{VFuAREgX)s|(", "-IeoY3V?bRAJ;aXZsR(&IS*c`1Q3xsjckdVUh$xMIMB(R4jxXX`ou|5PIYq-cOB22husmK=N0@&Yejt<-#ovHUllO>G4J@&y}!hL?kDk}Vg5UA", "1;>i-0^-JjFU+Ve7h!@LP-5on$MGT{-td9fyqzNU1mwQ7a^$w(|B3>}sMZ4FTu;w0q3<TXgZCS6=z=GpE&>y0=t&Ra;*U&(^|8gzmM4A}?eX28", "EHnM>t@6Y`!5=kFwTDhU+pBTMgL>wz8Mhem@z)mP-6>L_Y}K5$ES?Y0it-)Xwg~Pqb$fDNM`eqZ{Bgg?JASTwHtEnBEx*ANv8B%JslF|G_(f~F", "f8)keSU-xK2H3Fqqxmhr3e<p8CP;YRQ^XihJBJ5-B4>8&9Ds;!;=<Psn*W)BSU^3S`3irkZR{QIq8-z3^AOHU#s3ix;Qz@5^S^8L70?9~AI77J", "|A;&B^CGRQMrxbq%czN?-D!F)-`tbUK`g)DwQ5rcge>{0e%B60(C(4p*RZrJtx!cA@bMq^pTNo8$D$=~k@tSbh@Y}t0EXO6v1+ca$^V!jGkDXe", "r%*iiLHPIjx|474s<NB6Z~94mI0Db+2Xn+YiRjK;;^XKF?d^gT`p?8gP<!zoL8O@gxGY6~S7BUuL;>~WhfecA!24lm08U?wC0@_OCE&Qed5$EI", "!*_3|{z!A<0&nt*)FY_>V#PLS{2!YsUOwdG<Xwk=QjzEoWL7?Zb(DHE{Z$~jf5vz`KE+wSn?7>t{QnRM>QxSarx)ddh8~ZjFm0W<jm9Lb&Z2|{", "c^y$;%&)ux!K(6m*Vi5d1iZe#L#yNia_dfdl-a+;d!rtu&RyETN7y(5Fsk$ZaU&~+@M%B6kygWB{HC7p7!cy>-*7Gqg5u91abokwKZ<XAvPq-Y", "7Qak!$WQoQ;wLTCnah~*dp!4D!H^LKKqrxZZG7R>JlSnjq+9`lbEi?BFY}RM?IAUBWKA6*b*uVM=kwhE6g`!W+ex`V|A}{qu<vu66hWuUkDjzD", "N4-_2?!Ax3B~b`4cMetLTl?Ei2HSn31h7*7)v1WT>kAZRT0J+{d*aiVmo_ldGCc*V?ZPSl{AeDGEB=6at>DaEk^qKw-FY4>%gE*$1_NX+Zx{vW", "fQWu8t*rpq`#Qzp3k!P(vN7Kt(ua0j6F<NkHcS2o4xCT?anFWGH_W0%T4ccFEeFHff;~Gd8oHJL<^ZIU1c7mXXX?e^e|>X&j~{n`Cho~ttYewe", "1<FJ*TceIXSgGM?1ToZnWonc7F!=Pin}e&m$Y>!*ZjHFskOk2&mgsa%j(b1`bF}7v5pf&SrpD&*1b9K894=?s6n~lk@=Q{|(2<jm4+<msdzTu#", "-;^vq_;aeO!tA^uSuo2B{L?Z6dI6GO2Di4k!r_7Z_>-3l8GN{}-^?Fy2G8PY=QqUY$3DEvC~L-1PF&XZdK%jIh!S`R4E)LLW5ypJE+D9N{$#w%", "#@Q?}_qR7Uc1;&?%$+xP0iD*IK2yVoR7LO_JZnPL#YNrZ?T`1XI5%?3-Q65~)s8#CQk6%FsCGv-0&5%F;7Y_8T-4Y(s8Z_U!~;Ro<4k8av;hRa", "Cf08C=a=&48ZoALZB&?`apHVo^AuHaAO!x$w#E{@%_yM4!?+>2R|vKNtRB4;ck$T^fbs#M5hh6C=Xs0!2iztcBS#gGvoo&|2l*2IUJv}Oo*d=}", "iLckS8tVQ(f|riG5}S%YsxRVT!PQ{zf0(=ccy#C7Zf#!|vv>9v`uRVE2iW~hVZqTsg-&mU3oQqjd@;&h%P&{#ICoN&90lDOpu8o{PwaHP?cI`L", "_%~~Sp?x}s+9u7#z&0m27e@X_(`#0n{rLY%@F&;H9_bFQ(z_T@c>W0df8vk^;^K1R)RzmRsJ9+Hf1z@WgBUa!O(cWT{%P%iKr}9^YT}pf*JZu4", "Ix*bbyhv4mFNl#d9sCHh{wbxg58P1)Se^#F`nW!Xz*}DE;7bW8nI*If*~KrKKQt31>=(`p?tPbmy2I>c5^3Yi%l;s{@xTyEP@wy<$h&sv@~K<D", "{-EGt!~akdIALz1#wK7KrvV?`^cz((cUX|ye3|7Q&CSH)%-aC9to6NOw%|Bp;FrAcn_7*?oTcS?FFm}8EW^uhWn%kN!M~_Ps6<d7UR8wsJ1MhX", "xJF?NSSu(FRi<B>X#Qz|6E56<>hx3pN#8k+T@WPZHhSrN{A+U;Tz>@@&1VBN`GUdx*E!FgFb_Wv&OCfT1LGZ7Mb16^mREt{^?#8UfCQg%>Bg=#", "<Vor2=m(6Tbpp_}TI#s@rt#|W&)!*i8!%E0w*hB5OFfu36e4j1oi{fJEPZ;rb{SMo6Q6+6oJ;fA>``+7)pHxpHa4t50AY{uQgzp7mz=DQ_Ri`H", "VFUfGjauS<@FvCvnnD)Gy64IO+`N)k{}TU&on^hXAI_@(l}peK5`e5@e5`*HWSpFzL(C8|{G{Xn2f%kr^;}LT1mB8}F`roesy|=xVk804d*jK!", "mu~+s#90q)?ak`;p$xl9nO2rhK;CZ}esFhYkQf4p^#i68k&TYPwz6UWd$$2wjr;(S?gS}D_g#&`FQ+@5NXL(hsBN0Gn=bQf5CHHQ)75bS$%XA$", "ru=+%ptjR-qb}Ru@ee2d1k-y+;;<v2ek2p<mo@*?N8oSdBZm)-L0)HAf52=0xPJ>-2xY+d+Uopx;M7M;jUhbmdLg2ACKEdSqWrl2`p1j-g>beo", "^T6VHK69J}a1u}Ck6r_Tk>h)%cLYVe6xzMY!d_qIYhAgy{rStc*a)_BaC&sWv%SV%a@agwd8v*l`Tj@Ww}P=`!D5zs?Dpq$UHl6+&3BFG9m#ZS", "@%+|4etdH*mx1dkpcnwnotGZ#y`)+39&i(R=O)3w5ru7YaDg)~@b`aW4I7<MPq!cw;ch49=e@bV0G0d|Ax!Ap0{HV)h1d8IL@Xin-FR>FvW482", "*H6WU2oLZIT<2k?=ll79a|kow6lebw{U|L$ZOnatf6ON<bLuT`1pX)n%U!quTsE%@bH7sVAHVr3^1f{Dw{BW&viY^H;g94^>*?j}2A(p5FbRWI", "^v4u=`JmoCwQ{G=w@!>y{cd)yl-x6=xtluko;Ys2@srX!n5Uiti;VaV6V1yyJCNVta|~{ahN_Npv_R^HxyWM8;SD+uNnauGr}-ta{aN?6_qY7b", "2gcOG#%bRZ0Pl(qu3dxyHXq_OabTZCBm??h7fzRgMZv=eE+a5jufTr}$^ZkPKky&SXSa%@I6v}1V&714XAgde*^o3@00g63n+p&N|EEqHClwL8", "wGu#K{b_Z@-YxfPYh9}_s0IpmTRQN3GmK5F%{M1khYF-J_W@d|ohm1b&*8&P>D|bJ`Mmf{ocZI0MCXiqp#XS)Is3J^`<(<K`R1B}-^Dh{pw=1(", "n|(rw8BX4K!|nRwxVF*qCLT?BP?1HwYp?m7!7e@gcNQ<7(i!~v)^;$)?0y3JUd7{m();prS;Y?p27%J>z#S#X6&c%}{}FJa;03jVyZEHP0RIL(", "{5z&DkbY!)Mg9hVcbH%8Hx{|f8DXGP)A)vechp@*{~EpWoBx%j>+NU=aZ$*VeZ3B#6O`W^E@bg5D;uO<!pL1JQ2uiqzfI@J8!l%~N2f?m@zrnC", "Tw**!34VK3`IJF%ExefDoo6N(k!J+F;s1y@F8RE+=PsqSWO)8$|CwA#2V*3?Ab*0?Gm9GY)EswUFv{l>Tnn&o{FB`KFqh69`4hi@_5-9lerMza", "ckw`HTU>u57(sMiG+W;!lmkHE@U7}GkAGPid)VQ_pM&kSJx0$uXw$<!^4jzn0LNvQx<I!X`2J&9>pOn`b~eX%AG|r^wZ+z@AiFS3<=M!9BW3jK", "(XmqizB69|U>sraL98HHD|l`MM%&4|KO!<Q0w4IHq2c)dz5EZtfDOtU4SD1C$xX%a)2W4j|KAJ-|9jreiDj{;2$eFvSri2l0U((oeS!r7cbW4!", "MhXdq`56cjKmFMuo}TJWcRGCO&G&jw3f}Ym!4+3~z3-<!?yKALf)dMPds^?R-uAtv-JlM*D*gfO_ZVShaZ!H){xurI&=nBfLto9P0oY&%-{#U#", "3Fz9f|4u)MtqxG`^#H!9JO993a7u1%{s=eC^;cv%h>R82;ggTlTetB8pCJm?e{_GtV1LTHx2<|{2+7V`Q!AtQXUIL>hInU7__2J-dy(@%AuvO^", "8^PU&52*q$?(QGgf9NLSofJHp!t35uorRG=@J{BH@8T92cwaWt7D@V=kFsgcixn-R`bKI8nLadO4VOGnAVcbkz$Y<}6)RNNH~$d|VXwwrumll-", "n}#38Z87iQO*(r1TEGWI{K8pHhaEd~9pAb?HTfbeIlx7nV#+KB!JY=e{LMeb)Tx%eKx`EYH=aIFIQ<kS%^~9*&|croMO?Tlf_lG*rA}ZT{@bV1", "^6sUTA@lw^ZoH{3&p~Np1`poU*P!a%*Ft#qYj1~#-{5;FxKgIA%ia*0mRrnJIRB%vGs6UhqX<Vt!0FBa9Pi{0g#ug!mpW9}PA>foxk80T2bo}l", "%|SUp`Irjl3Y98&{wJWp@(UJmVzwJs{M-7HlMh7=(?tvb`IBj)!<Iuwn`C%jXuwTBKbhEIbO&X=mn6asTVttbPMAND75nOWUCN5|r$%_OCq_6K", "{M;0y!Y9S;>G*2_(P)yE`?OVIs{c*i2NFfC*~?&bdogb4p&g=|zrcsQyc^hey|u~#Zl3tP<>V$=MyiyZ8&o(FA-L61KeFTNRF{W1_>W}N$V2vn", "Ar~%Ff8klUd_2-nkMkZb!E<(nXY)M06A26N1FC;0@L;GPCUULVw8#cV|4_b-3L&FGbg<z+k*Hb#h@Ji<d0)F`!5#k*{rrpHf05rpnXQZpk*rBx", "Ql7eh36=ZO0PmC5^X267z`Cvr{ahf{&<t_n2dvu7R`Ar&iCK`^59YZ8H~yn{&+-uM5AnA0#ZFqY-Oo$#Fg-g|YL2}?kfB2+a8jmjmK5D@5IwL%", "4+~RnyBq%mu~ZO|;B~5_(sF)(hZfnFga0--6@N)=-#}Mq*?U7bn{$z%#)6L@H0@p|I~fc#e-}NSx^nF+|2F=pmcNUznbcCQ5W=YnRQve3`SoAH", "QQ^N0z}(UkSF%`N6zlZeP;Y{P1j^;34t0Wz{mIY#y?XENEtl7Y<8QCv)u1IWS}Ot3VH`iB_Uz&>BEtw~=wyi*>E?vgVmdZtjq*zVlU3>&q%T3e", "U*vShv}n7<kulM+=+XWqU;)iw#Aq~pCqFa|(`@y)$MEmQU4xs>BYf$Ptnpf-2vf+{W-v{ZLNXPPtEXh4Cw7Yiw9o1(QnRKiv`}g86tEe^EdV+I", "c*9}>tJPG-t-BM3{(}$kG5lQn+cg5V{L_!%uUsn~JbFG%sff5&|LB7}>#CmhNf}yR{vx0)aXQa&PGMvw-8rKTrm%y+LGCHjv-Q9_I&j7b<sY7z", "bpOgMi`4`Rj=g&H#qR83!wM-vDG(SMO4%&IuDAFYGk6u55PFY{od>{+6U|FE(NautKhz)1JjBWtV!w;3vAquEf7G687(C36TaJ)`@G(`lzX+#o", "22xKEHvO=Gx<A1i*Q+1OTc>K(U-(ruk*e>9KF+h2!dLJ`r_Y~$e>Z8W{2SzO>udulqx9DG&7^#(zre<T#WaEvivC7Bzs}!hgT&RG&;*iXT20`I", "j&=MBXzkA7sPrG$6o)%`u;I;ed0+g=qBIjs^M0(Ccw{F{Xq27vhw(E)`JQaSQ>z9y6!@;Yr96)<F<e-x5|G(HQj~fNUT@*iZi$0cfc+KTs%WSF", "#{wQPG4YXaWk_j~b7M2XAR1q^I2dvq@ay7o?N9;7n}5NiG~c);=E7XvCx7)XH&_mgMV7%iKh4uT&WlMLYg>A+9~aG>phCN?1^~M7(F}6vy}jy^", "yrcsKAfOHs6a-WF!CrLJi5qljc7xkQXF{atT?h5{Xa>*bIy~NZ4gPbCtK2vSsaL8-#{m(LD)ovje+vKWw)_8Slz%aHzG30&NfazpJbCl~!dR+D", "&sjf3U&EZMhdQoRvrZn}nEb)!uxh`|l>Pz9d<hwdQ#dI9PoV7h{v)sO9e)P&vU(S51bN1jiS|V+{2Q7IVkZ)5!$<y+CxiIgzyiII^!jA~0Hovb", "JfU!ze7t#oba0;wy>B~vH+f$+M&Q@^8&?6?r6NS>F!O+@4io2(jMCg;M?)tD(xc6%<N!M%5<F%Ph!ufP_)pAY&+{hpA5gGz9UX|=hUp5#^I&Ej", "AJ6g;*lD)oIzNzv0zN)I(C~ZyWtH_=4MT|!px(?QgX|CCKZ#NKQE92<kSgYUX?P%>VUdI*Q%~qH8g<3ie+tGFNXveMF@qpQqJC&o$zAL8m_No}", "N?5=EMhVW!SMzcn-_5AipHCcWcF!LcC{R5W^N*HJj-$&vFK%ycBzPZRp47_!$@2#EdesN~nn@8N-YEu(9zVWbxMIQgXA$H03{0QE7<C_3q5@>D", "7y}EU&7b=UxB$i1>i76{R@ZKco;-a2J60Vlp<O(E40^u|LOcP!=bDQ#wy9p%fzmnwZqbZCAJiXW`;ZRHkxuwR*(H6b$04ACKVjFkLwe<z{Hwnv", "D&qmkOqd8tr{O+`HiP^tOZbg{zylXm75rRM^?%BRhS@z%@)qhqA-E!>{eYowC2bFy-{?DZW!?jz?bhY|M!)b(MD+{#!)+U1Ei89C`wk!2zs=YH", "7a}%<`;Yq~3#r#4#z_(cCJtMVCJFvA;AjBk`X>dd4th7N%bBGARBQu*`ErHIEsTD+_$K|Xzi4~{A20CkS}b|*<Vc(40PnOTsDM1^zXx?kL{M%)", "49DOvq#e~i0Yyjpg`YGO6sHOxe~DE|zaC}Ogw<cfd-zu@>NNn^y-xOtxUlnas8&ELVVo|#U2T6D1N!vce^RgD&HtOIf(pZbN1k9<2}LRXW2b^c", "<EYevByic9Od6)ai=Q@j)(a0~BSY|@jTiAcM_<fRfMI$5uN=+>3&p4G)l?`q9c`ynA0PUm=r%%QKK@IefaxpWNPWkP)F7_e0xsg}Ff`#*cP&MG", "*x5(;$q{Lbq>|2GRDXiQDg50xn>#g<&|iK0(j9?+`M-xuAPyBugZ=`MKH-PEuY6bV`}1bc*H;hQ%l*lqy!Wry3KfT#aa)7OH~YlMN{VWhMUZto", "z-ee;6flEd$=aOmWy%0Ja&x$1(y$#K+JBi=Ei+Bf^e!LO1Rux?;kPz`lBTJw|5nd)*76lbvBs&kVRHi=;hn}Tx-tjCI7g2Gpvm&!>H(sw!`%47", "t_r6T>+^J15*PJuwvpaI?MF-DC$WIhDykq0SMXF;VbLaK&kF4CJ7YfT060Z|TljL*060Y+HsF8IVR)RH*R*<&g9qneH23S<TC0L5`!ts;n3vto", "Ew^5om$25cf{^}Yyb9W-hxvnJ$M}N{`44qXj_|Q3QRqqh4Wl%}m?!YL1dUICapVALXD+CAhGVfL-aQN~BJc1S4_(Me@^Sa}`h)O`(DZ_rbBR>}", "lT(Upg1X0=Q``@9vn|sE>7Zc~b|2)3AK>E0!vCn-6s<%b0^v@0H}elv@Kt{V7Zi@iU(LUNNe}aN%kG%|MDgV-1tfo%7bIc)J<!E8If9{DKQ+zN", "gs>hoS`{R_`^Q6a)%C&K*$EF-f{>&93{Vq+f8eK*;^ixlUKMJ%s`|u}A0PB3{Mj{5A)3a}c?Jm02GQgI{KN8b_le-C0#bf*RF#KM&lM}rRMYIc", "pu?mLohv&36tVmUpN2eLH~)Zz;$g(e6~P*?x@f7HMxdgdx;-FR2GHW#{26}!R=g@$NDL7bQm^LR1wR2Q0iqN0Kf>QoR6r8!87%`5@$}|(1pwJS", "2L3zSrmLfNK-EysUP}h~3Rlo#C-NeNewVlPBWyh4`VHt`$84oy10cduGY{}hUL+j<6Z8g(wc4Bs0#DqiyqT21YX|WyvAO((O}AY*_0O+rNx%|j", "aGu)}D&7Y2pUIGORw4cZsK0<CAIKUygFi4X+(r^X3_{!+#Z?ODQeh!Xdck&fKhC{4Y@*NzfaJmbRtZd#x(u0$=q9WA!%*6N!M?x5zvWq9T}Jnk", "-}(UAH?Qyr)qRD^ibDnP-5YjM_F<h0mkV|JGnUDcVn9AB#0}`#rIh7D0CXuBU~fA05=9OX3rrux2LpDl{tzw<MjeC2@a;HsApanbZP(B9pWrH!", "gtOIf@K-VXLD-adtNhn2gzWIa3`dRagmpD~(s)n&fTw9d1bUZ$JEw8MK9qLt5rABu1f}s6kojY?Q2?bsw9&Be)iE+=Ac^9%1RBTjxCmLih)*@A", "`8U`3Rs3B0-^scqhwKLe{)0^4*Bh`WUv+w?J<8EYT!Es;R~hagyIUJ7psBDl{Mo2C)<urBFzYfMftDzw!?QpF?ttmrkbe$q>`KW#SeMJ}F_w`s", "Ic=DT{iDV{^9RZx5=x-oP{9ji;{#PZqW)yltI!zg|4^pQQd3u6qLoOI?u0t?iu-h_zzPry^wGjFgoOVlM~%a#Mft%&CyEuiY<~{?JFY^-1^+WR", "0mnZ6;^<^RKn{{0Ykx3FZ3dYq>be>Bv%i2dZ=WZK8SWrdTkBf4uBZ&V^Cjs5fus8e^}<#YEgltmaWnkH@a4aUdfyz!$MCGBR%^f!_y9N(fKE<<", "q8V}jGHer>jk@=#RPt30ne1=FRKGzr`$O<7JvaUWuuqN1Fx#R*!Z>8qua^X}J6F=BgN;ATzlFLqX`v>+AW8qA#ELJ>KZKbx)T13p9lu0CK0k<6", "QT}$$&Z`02c3TJl6~LAT-{1inze@SWp!8K&MV;oUy<C|*9l5{Xt<%wuQyu=a=sUex1e<x~Jw^}Y`I}>m#Ol$9f<M6(<$S^3fBU4-`=bfvrTo}U", "jTxu_---YQX3jY~{-^*^hK)D97~wmDtFeIIf=5SM+8%&^dI$6q=A>BHrK&0Tr#>>mRn^QYRo=Qg5GA!367T*6fT+xN1&c}jZ4Ak%8-7ePf0=k&", "iet0b6=SYnBY*AGe&3&dhCnc5iOP)=OZ3wQAIv-c&BWdp@%>vv0LJK0S>n8p0!JID7x`Rypqqlodv1^chlT?v59Bq}0Hh4LXHYn?kewj@K!@<+", "iT)>EGCBOM4(h@<(?OZn)i;gvmfQ`u0{QborBz+N{LszQEt&E7TGRLihx0zLRV*p|=`~9eG*qjdtN=~D{~<dP34ffmnzCxEZz};7tN1VdvO1s0", "=Gon_9d?gj`~`~sqn+}@?tarzpXStbdjBJe!Te9aXy;J={z|IV2D!2Lw!?j`FDrrd&)@Y0^#H(R34_|Wh5<YP9ADTJ6s)C6byUC!b__fC7{(PK", "#n?+ob$ty$M~6cq4hiDK1EBDM>K_0W6WhvEo5uAm!V$Glb*VN@4SUQC{sMF4+|LWvLn&~!*Ep5mY5s20(%zrqwJ<AK>%Jm)pRVk0FKV)I$^+z$", "{)`b5|CtX}FQEQa_wJ`g9A^Fs9V{ioJU5TA3km_YS5I7D_bh%Bz1n{f(kHtfh`p+fo-#fViKqPm?pa<CgZ=+l&>-ea-YIqMS~}dv9JoO5(tn6i", ">z$&!e+RT6=pp=o%MfP=|Hxi3&3x=Mk@}wDjFT)_Ul?vU<lRTXtQJDWReCidocoSFP~XfbSAWz}?=TlG7fr`+a2Fo`j6$-aT<q%qZRyiRzw=-c", "U;YdeVdHjJ0+U%He+9-!wAMwQMsMVh^`~#;79ZVYOz}hfdHl!1Be6#Y@<(kThhOQ(sB6!^sNTQ86R-VB0-r?xlTYq`{1BN9JYi>Ghc^MxG2I{o", "71}?6-^5Sw2;u$${K(*M1UKukf*~p+j+!lE4@~(aDl{!T0U;0tCU{$LBEUk!+MA<ZTuG|43;c<UeZs|FU%>lp_#yr!w_UORIXyyileKjT+U0*r", "8fA&uC(^c8B{?-S0n3V+L)Z?07PyFg!=7vde$&%m@&2%%7%=8|4ULqhsz1$~%=0+yoB}}p+1$`Zx`X>kOnB_3{s?d2o;XN{do{>xnf8y6Ta3Sd", "Wd9*;knP*I7^`jr*f_%pq0jvxXaIx$aBbiarH+;T$e00Sr)`g){z*#r@N<aq!=5}rFEOs2Sl%>lG?goHh%bF~XwaYfkKiA}jGedc!=H7>+qtM8", "sXvLw{S&8urg;AnN0}vdSGSqtHjV#cjXS6Clz;%^rQ(*7<(50cnwn3<mSg;o0oJLN{1DiE%c0#dPn>p8ofG&>owZmrs32;c^N9{Zluap!<2Oj4", "!sI;3jrl{OWQIRzC~pAmx_5{kpcxLG*z;y8g`>XN+T4GE!Qr6^$^0Bbp%Bgd*x&(X{v4%D5Cw=<wByH#Sgr*g*kuh!x-}dTZah|3S9Iycs`&sI", "1^!~561orK{tNTk-WpE5Q7!A7E31ep0R{iU;s23DEuB@>e;u+?igny0pCG6C_^^gdZ8z@5$RptGktkpRS3kp`G2No;YBzPberaJUs31R>Xo-_n", "sEV4Wt@j_qr8=y^-Uf}DYDX$%6f}gHxGI=Z1RkruMvz_n{v($$UmH-#Iz<W@%Bu*SM2|;~pWtoc%pd{6wx8J#lPjkc(l34!z~lUuI4t7da^kWQ", "s+jBh@dUA$iof*-V!VGNx<LKG{~+%h!vJ#Q5AqbB_DI<UcK-n0Ab0s2?Ozq?t`L!2rF3fmIow~p--CbiZQ7+x6xG5Djk`f=G=R5Tu(zQx(i??!", "cknyg*ayB_Cy;M=a#`Wv&~)Ed5&?)s@K^qkDH12o5Co~Xm+(bM59EH*r8i31?bM)JB%P{G&?Zc^s}EGhyH(DeyH-ux+#%ZC$B*(2S!KV8it7%k", "99OZ0hxi-b02CoY)hM7DKg?2Bk7uNly*BMw^bR~pbP&LB_lq}psqBrQ`~)=~9Vz&$C6x8}NT0Z5bz(ikb;s_maDHG{HoSMWE)C}RQ$<P5pewj-", "+NBGQ!L@gokTb&lmaI|$0gE^E|B<$6ew6+WOfOC)Kgd&7;mO~JO{QSiGK8x3K2es{PX_Nq3oM5K9Rb+{Yb;ub=hCLEGFCg7O}B+zB6gz!{7!cX", "0+I<+6#=6*XSh~;5_Zc{Oq#u)Ad^v6=)Z)nfEjZJEVeH}aJVqkRo1FZ@A(Sqgb>Ie0l2B6;Hl^+`~xKQjikI6I&=e82W6Ipi`gAt@?Q?%!r4W_", "R@!uE;ZTk{1i#@!SLTC!(K2u#z&*nIKCZ719lT&7eL|n)0HgtD^YMys|1%lS?}ZNy{DXOs=kWFEEu;JuQSZfGl}tZ{|C>&t3TKK=F_;*l_!M}5", "^}Y^_2>uSv&&vegSnrk)q4?<dib*u6rhL(xd^p>1<Q4c*N}of&2w%qculTU7CufN^{zflO_k!C*d@HRt+20FN7Zd-&;)B2B_*j3V-$j-#=q2c|", "za%U$CgEqd0ZS%pniR4_lm;u1zXP8VzqEyO#(x8O+Ozm~3O+Mrc!2ogmG}SCQFvdtZC*<Ig8v2A6WineE1jM4#uiQae<6I1*--AGkmK+HkxHkB", "_(F-Rm;}<Iez-gO{NLOA{@>U7{cxA+{Xb{o_2WOu;{BhK;r-v+uk!y-{~!MUkNp4f{{Qj+&;Ebs|DXB){a=Ui{6EL!;rYMY=l6flf4BXA{-5*t", "{{OH1ulE1%Kj-rQzjyxrzg!Lde(&x5{y&HR{C`jB{eEx#`r)tb{a@Sm<6qnA{rche`|$oBAIpB<^#4!s1^qwIU)$uoKd1cu{~xFM{C|(*@R|5e", "_z}2b^?z@j3&Wp_PwD#cpY!&AiN1pW@7uf=Kl}fFzxV$9e=p7Z|G%U1oB6-n@9TxXfBX92{vU_<-T&XiKNrH^{U68r{6B~2^}s*j==~qV9}IsV", "{-2Zg|37E!hd*2eyea-S`2Rokf7|ef{6Ba558Zr`xJUZ&PwDtG_csZDYr>z41YQpQf8+S?*AO>`+xdUbzw7-!`TwKQ=k>&2t_lA?kMaIL`M;F-", "|8SS~@_Z!%r~Q5}KezjTKWF;=?JxQL{@+*YE5CQ<jm2JUKPA1(`uMZ{#frW!ZGZp5ecvj%D_yp=du<$NZr>NduQqI(?K9o4{?|#R319W*_kaIu", "@9<Mv|MLBfnI^T!ctA7nlK;ThtepSr;0Y4`Rrd5Y*|t|MY!OY0*OYvqk6f>(5JPM3C{To3rYd=E{d(LLOXY|c=m*!3*;UHfn(MY0S*rYBAb^zL", "@p)&@>C=*4EMG;`*Z%vX6oep#U3x!O?|US%Ex+~3*Pc2BFH8FQ&0Vc4^9p^Y_H&+C7bi&g<9XTR)*+rTid1<5gTA?6<MN}qpK5EB{HIE0_yWcK", "NESY{0Z?B6T)99J)?(eJbnXlI&k$wMVqJC9$9FL=j+0UUg6oDzR;^~Pa^)&J{b@x`OM;ZzE&Hq%t)?LC0FBn7O`kBXL=a;qKlyv>^xSb_>V34w", "$*&}EW>1#n>A~Ztc)VnQxF6sfpAGM?7QR>b$RgP@c$X>T(S3ogTXJ?zI;6*02abA5<9*{+azl$Po4dOChXzQDcEFQg1V^|*0h9!eCq7|G6`vrB", "H3`s=V(Z*X{dp!m-9Bu+8SO3p`h0f3bXd-U6Isnpv+xhVHeL}~hWGzX*>(E=S9$Wecb_ZunH?a0%R!T4bjhQKx~b<*bDmOeyJ`GO=0KEDm@lup", "`FcDf$2#q7B4D&d-JdU(sK<!f3`YkuLL2UGeKoP5uDo*CP26wX9{`cxkAnwHwQaul>N>v8xOfM?HLlz0_)nApXgmS&P~~FGJWG|U%vo*&J653M", "lAKWmN(sVA{u-w`MsPShH~yx_8fFafPbMt@3V)A7rj8%qZ$F}7VMl{l!J}Q%1Vu-YLuY5CKF}>Z`P*)p3ix!=3nzho2Dpy86Ff8*SneKuJb{1y", "h5di-v_4g9=tyhOef{<qVWo?|`;Ql&f>BP+kEqGhrikPN?>u7M@zIUrK({edVHFZkYBJpRhULQ&O;<#F>TT6d95c4Zc2IPaolCUBySZ&g{Wq|C", "4w`;>V(uvUTK%-K694CkxbOA&6QAHV4RZPX`K=cFYoPKzhK!pr9K(Ph>$ixX86ZMjzp);7iC84*03vIbAG=J0wyQbe!r}*+r%1n#y_`pixqD`O", "1xUe|)sYF4U`S5r61IMJ-)xmo`{;v5YMZ$Qj-7zd&(bfha-~b>f0~K2#gLpn=gJcK_QR0x_NL&M(YuS!J^>9WcIG$7o=7DLu(gGX%m{O9!tg=u", "%gfSXP!~oVqKtT_Q{nOigj!lU;zVLJGY>l1t{~>H+L$Jjf@s<1&rI(Jo!R`H{T;hY_&787U!`ta9s49%$JT$^T|8kJ{Qr_}^TI}b$$l@_fr@l&", ">CxfRZxnnv942+#d{IoA+VMU<DEQHRdXt`=R&Z)#X4@M%b|T`43s(J-LGdPgX9u%p#Tn065j-=RW#@=}MA#B=DRetaC2Lv#aX$M|7~eaM%8dKl", "@vp`v<DOf0dvIXZCdR?b+xQLaL6!0a#}Snv#%#mF<+A9f!*TQ$q5%DxT=6rf?(VbOP{a_j@o|}u$%&p!?d|-5SL(=k?il9AADHGIhGgnZ#E%RH", "9L6}PSjeA|wstkI=8+dC94~?Q(41KRePByy{}p@)n6{sB<63xp`TU~q>&5Xe7&owT!G^=<gWR@l<Ky7EOZC)BBFYnN<b-RmnI3@yzdtgI5lNDh", "<DD|#AWJY4nJwXlsChgt3-|QG`XaGh;=W>Yk5@0+@UGrY$Bj(F`MEC?S^>9zyc>_@%jN*0FUWS~I;%&kmBsK*T?^7XRo-XU!DqIL#UC2YdaKd-", "#dru+bq<KO*9$D(-*by>8G8<cla#E1ww*l)9B$a<KD1{C1ba?>hfkV+LS2&06`SxX)o~kJzf{-d9MlXVyj?%t+`Z@(Ua~~G%i$&4^X~uy?GBvu", "wikoI>zDbf`2+kT$c)-^Y*NAgI5&taORMP>awlo?jp`4i^c%;f<1wpkN3gC<;!@q^P;!x?53m9hh**ZLF?|BK>R?KS3L>q?Nw#>Q$JLvEOP6%_", "6noWeKmMKc_|dxooMZ&LLwp;AU?W7{{{^u2WEXeKqjl)TJC~&=llG%469sj@nkYlOyWn4ZI5KL2@%BIVn}Vv?j}b^c6b;pj$hLmK<wabunXvhn", "Gl;{(Q(8ml!)giqJ#p(<o*P@MpRGh<#)<MEA$Jn=t6kuJ`IsB}2d{^`0IcjmW~Nm?Xm{m{$3i{3l)O<bi<Ps56g-YiaKFiS@yQypfWE~Zu4z7t", "%JJM(_w12aG2mIj8hze+(ASPSX3h~bZr~}=m#q%)lZ;W(+0uiJ!j;kZ`(NN~=x%9Dv5th1zr~?;*@exWxN*LrJFn?h(ey2X@Ktm4a9cKR_{-!m", "^gu2tG*F|Q!#Qfwkj<XbWOW}_<LfB-arJG*J=nch31>1N!v0gZyQf7yb5^Z~W$ssRPXeAy0g2@Mo9*{o<nc~ku0eP?FO1cR;B2$cqQ<nZarWg1", "F~fPE%NI}TvF#DDfuBE{HGw9wKd*z+9!%ha&+!72uKE`9asVG`<>z$PlG46*Bke0Hh`Glby&@~4nQN9|DO|g}Q=*@BY<K%n!3ZWjWxX-rmoJ_&", "PHd%1tow212X-s2i<8(Zo^R0{vv&<sSs!7NNWY4@U<f6FHHyVXvD@?f$S9#$0ZShqIAc<f9ZPWYU;?Y`9jFxcIw-WCv+8*er8WLkc6q;G*utdN", "36=ahj;bD5`8Ha>^{qLT_xRgiWoyl9{X`F1@V{XQuK5+^%db50oV_CzsB=z^CnlNvF;a7HtiEt8e&>haKTW%w&XF-0P*`b!fTPZ6+<f+j{M(Rs", "VEd^_>^S+!>1{p5hJMoK3G#u@tCaQRt_-g~I^R=O$%m<16vpMUwf&Dj;6-?<a13bOMt1mRiBTc6H<ESOHI%*)@N(7R^2g1ZSeyg|h?L9lVnZDM", "PnKa><@P^n;CpS@BJ%qF9pWg*E?J>Fvd8;xJ13CZjxClhwN4La{NUXi-9d&HAH@8voMiLytzGdut^EQoTH7YGCGDgvSHLf8!B+fSz0*bVk<H;w", "t?(0qu;L@m>$bb%6PXgu!|kz#(C#t<?H5i3H8I@Cv&{HEl|O<yTQ45=E*1H!zQ+>%mDrxnB}rW^0)}h+>*Nsthui(fw+zLn(u$lg;Xf>@1}xy8", "=Cy0b(fSuMrwyN;xWUqo&P^W_ZKe8l<xVbLYbdtL(`yy8OWkZzQWTx*ny1@Bl;I7?41HSSbKswqXTDA9(%~Z9L)3A*S?4GZ1@Hh!7jseOs%^Y}", "wn5Nfq?6_InDO{emRJSIzTiqF<Pk!DpEJYF<=>7X>aiU2`FIk_aANL^Nxz1?5{X)ymLnMN2iQAjD_c7qJtE7*ZG4x`*yy}Me?EtEiNB`hK=a@p", "uj5`ol&s$LKp92+2z(xzB7Bst$%QU^>F|H}u+%5>N))UgIQ&B<*bDn<KP!UE&QFd{Y{|p>RU_%i^{#2r`==1_q!Vin;{f#iy=md&#M~v|)~{h_", "b4+je2W(VOtecQNF%Eqhaf}eCyWy9~%3Mg=kU^5)UrY02ekhY{Sw%jb!fYLzglf3<XZA#>m;DkxHQD0XXZXm!I21F(l2pUw^S~LPN}pl#S`nk#", "@}R6|uZ~76sE4f#s<}Pg&(BZn7stgbuHe`AA3c&Q)b_O!;f|MQ?AEs*X3ww=t>~JMGvMs;BhNWG&XHxoWV{oG(MCb3-IfA)`|^SV)eAFn);z=p", "XT7WVVPeHA)m&fu@Oc;5r~cHO#p%V-$Cg28l=Hw598pk5=RwRXUkbBE10D&J)@YIp+~rX4+It<vR-)v^Ra`C`rK;&iNspMf;M)uTij#BGblzTY", "rR_f{o@zYRNb>4Z$G}-0e4OWPw&UmkW3=L<+b4}XpPz!zm%=I8*RvmW<Vl#a-?TgHVLlh_Ae;|<i9BdG5dSBNo(ZtCn7dj^7=7K`JOLcdSc<k^", "pa7*yiMDcdC=5e?Ek)6S%Nx74dUQZtZpJA`d|5WEj06gCWdL^}EqJ8Ac<e2XoS*hnP7=KH+-;3Obn)}eCeB|uXkRA7s#At?Q;}fy#uU3I+!RW*", "p6SUnLH><=n?1z#CjlzESB+`xI8Pr{B5BT>AThfPT{QyFjP%pm0X=kozPP<Dwd2LE^S~5|a8k1J6iS_%EWWgsCvLa|3K4)Li&7V0%tm3{Cr)On", "Y`_#>zxYgeAB4ZiKXoR1&yI9=mmpn(w)pXLIVwZ0^6RprI3^-tyPPA&IhuZ?SW!MXo-B7DrOmXjn*W)9?Q`4!$^51Cz*9_ogw`{|LWles?1;XY", "6VGa$yS#3kzPr7so|@^-lOD)hay+m{;Cs!M<W1r8AKLT5#_OL=fQ=WA+V0-m&KsAtF@KhDYnIKM0mZliBKkT|g`9B%5-G>{b7xJSTa3jjq2W$v", "(*Z#V(%JG~a{CJp_FpIA?cHgWYPNAVxB(s9&Q2XWP@LdaTPAZ#wQ7#^G-C5w)NzHA$&plkxVkoCy5aEt>!F%$$ABSchX4b!=Qf4-gSbaZa`yQ7", "DvcX1vUpbVCR(QrhqsHPD~;W;QW(2aF}7_v(5$8cQeP~fiY=1D_)Mwu7k4i((}zxdx}O0DB;5Fa?PG}UT$yLL{|B?3tzG<Ufc!3@?H~jg6$Kg5", "-qBGM(}65&uF}bi7>6&P9KnDWd=y~~cx#CK{Q3|$)5czD;rUTz!1Nd|%6t_Ln2&gUimqc7I-DAXhq<<;LWUjL0Be|;4%Uh6;_YCNcHfP{YJ5+`", "_Iz~t8UQPGVl!QibUtNfrw(t?%3k$UB*gn8AAo(g6>neTUIxzpZ2493<lMF+?K)C_JYrin8Djk~?p&%v$~#%8j}H#zDWC*!z8qp$<na6eMlC*{", "i3S;?eclEzW#+jMV#o1@4<~Y9Pm7V<ET<y)XUqNJV$AMihah`Bx4XBy5+L`Ym%w%^IPUx|g%sZiz!O|Lp~_8)kGc`<zlGEW?Jb-+z6-L#lvocK", "!U&jx>stfU+!OEli)$>f-x9gE$3QJQVzGwU*a02mbgbw0fZUlriOs;Da5t>@YuDg1FHsnnJRyB5GGXlTFFaVhJBybe=OzD8l8=kWFL!YN1CcjF", "-7lKmzvQYj^#g}7IZ@uHeP9>P^0ygs3wK865Q22<YFuIqS$yOhX1PR6kD$@Q?gf?I5(z8;XR-yT#v3OLpFiD>ZwFLj!0m59bNx%Vm{NiAfS>k`", "(1M)RNJzNx^P|S~lD8>ljs%h0sA@y{Cq?!ev@m$jU%Oxh&0zj;$vRX=a*xu|G1a<@{G>fI^#cAB#R-I`0AN}$Q&k5}xV-t`!}0L@G`2J1#dkJ7", "(_1&^18U3VHNVY*UXXZwn=piq+TM-b96Q(&h8kooijpX^e0|#N;39W%R2v*O#WQC@^0ztpkB@WPo!5@1m|z>zT}kA<>Xd&MEm~M~gsX_<dm|5b", "Fr|%1!$)tB(dN_h;Cnt%>N><~<BDO^;AS0>EKV=RCfvIyq~XXQ!cgxIm;3=wr~6c3vEl$|;s2^Q;@!pJa{>YBPbRrY=3k%B+QYRMbBXN5yWGR2", ">}QLQc4wU_DwXhg`+E7~<R_X37@{(NJwL$%q^H2~0Jtsdv45moxh{4dmb&Mp^uz$RZ7I0YzPNTh9L+~8@3b!Xd3Yr*4LLNKz2KiXq6=MPh1%tS", "<!%S>gZ?Xg7EYMv8zARHw@hbT>f6lUNA_)>5SQz>z#Gee_G95U;hUpN&lXYn{vfEU>FMe5HP`q1a_9A`>di(uIjv=g9N!1--a*~n-ulr*5LnO$", "b~kjupe@aS;PG?g`GR#$DZ?sPgG;S9NHz(}@*3{oVdT+?`RU=k=6B#ln^c$VxCBSDS2q&L2oifz%0$v&l75x*^Lgc$CeJ$vufon8w!&f4hjtJH", "w$Cv-K;sAEumuZVGsVr6%-^@c&Mf{iX7b%m8@%G1(7}Nrx2KEkF7hL{nSR4(2{2vfj-H(!|9`*U*^@B#U|yM{R~dng8p$CepyDa9M(qz}{O|=1", ";Cr!n`EnO!sJT4oOaCDe(Q;Lsq8)7)f&7WZnB^MNR-aFqf}jf)Y4}|(=?S+Me%hKgdU-g1T;)P}d3oq<ovneHEK8QoVIHGoqRe_(&DdIedsU(h", "DgyoscdSz9AN-PdDbfEV>2MpZbCm18JaRwgy}$4>;FTZgG^fFB=7lGzr>Fa9qj&c=SGOVBA^S|@-f&D-IePB|^Kh8C6ek!X+U{Bda>cuc*#1Kn", "z}nO}0CofaZB2ZThFSUtyW1}x$8SFWh@xpvkW_hS0@9^DXTbUvo!GrU!Ta`VFJ{e0$Iw=;s71&}b(!l+ochfgVCidI@PU65=ANI=<4%&?w>eJ*", "T6BBWcxQxy;j=q?3vGZ?1#&cC|6%?9d`J=$6<Zl&Ao>u>)4Tir5v{YF=tmKRr?ZEJlZ%EW3Umv*-D%V?76&BG<irLD_2xHX`F^HRK1?TxVMNWZ", "TF)bsR!6yt3biky=HqcXv$>gC@MngE2k<`#i<QaaXWgQeTwWZ?{9w4PEF};t!1cyu8;Ae`VYyN3>G*=G3s0AZ_N7B<?nB?-JU;?FyD{OSj#Kb=", "d2=sA>i;}m1N@1&%e6ZJ+I6-<MhmmY{*n7q3$xfEATLCW=eUF<Y$C!A3CBk{?4L3B&lJXCyfb#iQR{ipPp+u6H!mUtY_UiGS$`l8uld^mzZkNY", "eKCLFeVlCCcwR4d8B^;<WAInb>3Q*234!Yimt>|ti1>qS4a+29VEgzNEPCYN5id{1L%5g%=a1wcK7D3>^CBO~@c#4jkF6Hw0l<50hto$lJ<J5z", "3$+Ah1TR-ed2T*_BZ0wjjdGUumBeEl*{5%gg~;ZKj2@Ift*x`t$Nx6s@t?=<4<-PE7v;-Oqshn{NKQ|W{B9Th{zImtgpP>lGpYC&dmf5)3(Kc&", "2k|ZXcPWCpyYWAXVG!^=m-Pq%;0P|MWbFL>%j9d{MpDGo(nn9@@^IbXWAF26o$C-aKN0p|z^r{(uG7gqzU)Nr8DHwh`R$)Cr~tPU1X1Y`ynQw>", "XO#k0VQJ1mtNw2IPXJl?)#Z-v$WID*kx~I_1r-Ve?3e8&&FR7VY}$XQ0Wc{Rhi!pRFQ2AZ2D_x6&#K@7t?_#&^~pmW2|p6Jvq{&0`_)hc5un-U", "Jbx3Z*-f3lPHD~Et3Joj7}pkD!+C++#svK0<5G=A{P9ITH&HcAtiSoN$>3NmopwjS>&^3zH2{&({v9q_D)1d!PyA_qc|WV2z%{yB+)4p0lvKh1", "3lA1R1TufY01^rxgLHedFVu5x06%eOkf~q7L+flDK*$pDVB!<3Tvje(!DzR`%m>Sat6Fnr8a#JS`}59?Z&^KF<WpW%^xya|Ek6+t`TilTDdwZ2", "e;|!cB)GUt1SOL(4PpQo6Hfuu^R7N!Fl+%QtbmbR&{&98sl`i)-^Jg+wFlqEcCZ2Em;x&YbB524<}NQJ&WxQiGW+P89FBd5*3~$NZ8M`noz1h+", "2VI@iv8}8Gp?cKlSRxM);ai?=m#`v_bTnck>F_>Q+ZlSHjQG*>1f%{1O{M4I4lrIhgQEZ<!Xuz%tXYbGKR(o~t3L>5isRfrCx_+fZceq&XLABo", ";$q_PL__Ik{&oBM-vmDr3n2&KxjjCZ!aJDl;lutVg^;mqxTN+FqLK%w?p&ku<N?p9#S94T&A=AmeVRpv!@t{~+8sa7)Q{$~mZH+>TWxGoyFY*7", "6EG2{Nx}C;Rp;M%rF_}rx`?S&>C^56_(ob<&@!Uok<roN`GE*1FgR*=6h>YE)AI=ey6rETaB{tZ?OHt4=bssZ`QztG5`pX1=Tfzt;8Xcmod;%5", "!7^;#FUzMzDFeSPixuHdxe;dvLKDy6IH62K!MVJIO>hLIe^Lc2S1xN_W2P^j?TdRkJD-e-S^V5ZhBkJV-;#UpW@-1|#Is8#zji;oW*x29FXny)", "i>86j9N2Kh%9#n>MDqBd*WQQoh?D=4AB1g?%-x}Cd3J%&>g~)q0aoU*3uiD;+PsP2RDcGT!GFYmX-jhL=~7m|98dgJ*gQTlXjwSf&cL~Mt%dns", "{%7GL<^kz*rFLtp+s{+>XeT4(Da;J6+4J;83s0YY$M=Szeh+{x6Lb$X7k8MMsP>2PFTvl%mAg=6#E)+G1gOj924mm?K3J?FBsuIY_`Q%?dg*0&", "#(8DQRZOn$Zl62b{@*Xb2dyqi&cDuaj%`+-nPLwnffdr=3iw=Y{A?C!LAa<KS0Cc7Jo>^4CnoiP!t>KiIh~x~Kaz-D>XKKOM(7b*?f2i}zsO>S", "Xk+i(O~;6NUV<bX?FtdE7rvV5ukvh5J5yGT)AGU;79izi*uTtku&%<`c>I4ooaG7?%ggMRRV^Qns$+9iKdNpwBZlGqcGSoGars=`LaF!oufT&M", "%yl6xWC~NV3T>T5<W6`%2Z#lae?}3UB`4=Bzlk&d4&^s#&wew<&FC`KHw56#f)C!Me*+<n`2>1$e3or3>hs`m<D@8BiF?T=Vg0uQ?!MyuLpRPu", "S$O<Mh#Vd%{;4qr^`eYox3X!*i?Q>y3i{;#&z|r2_k;L1a=)NmCjWpWR+=sc+qGagoczI85zLH2=brjM!6)%Au=UbVZ|%ooE|x2}t7-H8d>AQ6", "F%+uVxSPRTRcKcn00>aYH1os$E%*Rfo=m_L@AGcB2!1l3Kg8m2v^K||&o>54nyjZsqM_D!rDl=hB)(Fk#nI1g-PznoxO6Wa<=HN!YOYIVRAr2+", "n44TJhK`(qQ%D^v?WKSapc-u+MMz2qp|Q_S){MXq>d`wMm_Ib58#qoA^lZ98rJh^1fMdT45ydF%0n5F>sKIW`JUwE7YS_mt#*3@Vq6+5Job(WY", "Jl1eUx(4GrA|mcHS1UI}OE~2Jd{IZ+Q?t9zc8p*fsu}UniYW0%Na+s;v(Qgu{4kF-+(0bB9o_BP@8CVw#vftZxbEEjg~bGgV2DBgH-XW<xP9K8", "g|_8NbtNJ|T2Tz#+lkFQd7-XcNBqS3cQby&dV9J!E#0=})VQ<zcGBs8=fr_w#@ndTe&PQAP_9yZ`YvJJ(FF^{yt!VA^B)aG@*6l9BE=&{u?=!}", "i@7h#$DcUsI>b^_to_g;{shBl4}gLDOW=pkhnMV)XwjSFdG*l%sWP;G{EvTgY~@F9X!&9PyYC0{;Q$M8np>yM+*9W709$8qU<I(WBaSHt@jRQB", "AMqxX>KSwO>AvHazzHv>EMIA!vJd<mzwqGxt<Vg2C&wCy1nOfaZeDK04)LajGtU7|Nfjf*Ah+iLfUT9O1p0J_m9R3_$~@VpC<OikxtK*i+AgDf", "%&{|IN1d(#^60Pr^8LXmk*`=-y?kIaRdd{*WGG*?|B?@9cRFQ$W@UC}2HxH|(|ndp8yC+1GX&}?%88!BZYAUBmw7XE+|XT#zK>TN-8ldt>u=)e", "D|Ilv1|`4_xJQG?I&{qoB{F7gP`V$xmz|8P{mK3S_qx2WClJZY-x&KIrv-u>zks_v$8&JVCq71v*g6#Ug<k$gKcWZ@^ooIk{3|!vjuaaI1;jtC", "@%-_Hp&Rj%PD#w+4#Yp0{x-_xvW+owBsG7Ajkl?xTF&W3K6LrIlQPAt7T?2#J+srm&&Mdc`_uZWau?aNs=x+tVV%AslM{*HXBoS@KdKk03;`j5", "$G7)KxpIa3QMsRF!=vgtQ0DlBE3`0#GjPbhT~Sha;3pS;KBzyDI0`0&GNEALLVyW&jL4c-c59)l<p-$k=_UDx`0ls^Uu9z5HWBzWiGE(?oN|``", "ac2~p7leuK5#l*llw`nNo=nTzuCmV;<xbYUe=BqR<@MbO8oB_z2XRh{u9&mK0Z1M1Fafkc!#Oip<pcZegz`AD?>mDJT@O$9tj{DN>WhYODCB70", "X#`L1&|o2^xbd$+uxhGhPvKhJuK$2CM!MB4s-rO*XEtF}>c@lwHAhxWm~jo(SO1ZI+3Sn&j#=MD<IWj~+1AUa_it@!p4sW}I{tWAab1P~C$|%J", "ZKpR210pr0b=BHm5MQ=E=(g0G09zYq;Pp56<6*8o)X+DxZ|L)9|Hrm5VKQ{^ipL;)C(&u=6YyQ;OJKfmg-5@TQXVv5<+*=VeKrkbzSV!=oB42F", "4Uo?a-Y!1SAGkiQ?&5e4$Nyvma{q_l6;1$EoLoBrJS!?KM~MT`Pu2Sq4oxm;Y#a9g$5_9`{{-|;ar7<QcQ%mrzN1RR-Jk*s8{;dk{~WA&Nf;p7", "J`L;SuU{i@7wZ#OYq-<x$sB&rNzGnkFE;{%{sgyxMxw<Yln+x10xP%2|GZxiw*ryy>t08v9Fd$=j@hcb=vE(Box){<c(htMf7dVL4R)W26biSr", "I9kh#?8;t;l*Y#GUI4L+I?fC>-v7aU55afVH`1}CJFFve&#{Y^;ft3oySp+5TJ|Y4fC)dSfu`?%t0e`;-Cru5KF!^3GHv4%swz6Y>NUz4`~s`A", "bTH3gEBK$U>rWFNgG^;9j@>WaKN0_JnPgw20){TJ;l~rey1Lyjv%bE*0!SO@yBPn1_}f~q|Al@()BnS><Vv#YJG`VnQfnKwwWVouTR=BlcSob}", "=?^|B`e0OnF1_%E8asQNUBfuSs;Io)Z8*ETa6jq}1dJeG>}0uaWYw!Bzkw1g5E1Sg>)#N>#kn9gD0DvP_DA$qsxEj!Vg5j#6Cc$DZd=U+=;7^6", "Id7m!8^XX`!1Q9;RsbAR$Zb9Kczb3il9KdRt6B1u6<^p=0DFAEQ2O1p-rCmxzv5%u%LALY?r8=_;AMC4)OP%CIm#a?s7CP-?d{F|YlYF84M=);", "+yj}}jf(_%zjEdKq7#lUuD1%j3{tb88&*o^+c+5F0P%SC)h>)YAw=Ae2p-jfYyXgUEMlskwbj|0Id}3P9VR&@#u!xo!yM#fyEdyFaC^9a_W*zM", "!JG4ota5c2{w0PlxjzHnmHc(yF@0z$WVk)!jw`SHK$NfkfnK?`Z-GUB<li{N#Vt5L&hBaqzz__?@NVwj>)L-Hcx_4XxcybY`S3{JA_R^zcq+q@", "vDIpUIh1()H6B<duqXK`W+<cDHT;aeD!cx&>C4}`G`)W8Aq9gX9V6v{*?WF2InL!O<N3Cn-~Au}8%J^1g}|?`Aim03^JKbn(G9gT_|3j@_38GD", "AkG2vWgTq%QBfc=CLNIb3u*d{;ID`Nb;u95oFC`ogA8RK{vqpogaISj9~|*w^I***H?I8ke}khEc^O-9Pm&V^puu0#71S5saa;0*pFVYXi&gv<", "8TXy`G5xS{C=tF5c4p3BLsaP~z1&E6?RjvUv(Q5k8d|vN_*|7c+)yk<{{N8AzTm2^HhtbUoXC(xI*($XHlBt}t)Nw1Z}`dl1~3eqW^Fg~X8!g{", "`G3h3TY#kGKg6#b0$jM*j>q9}k9}SL&7j}Zdj~R+2wR=F$V$?W5hK6tl#h3>h=7b<$k)+*8Po6IMUN~0NJAm~G|dfXh^~08dY`pf9#!Dp68i8h", "CyT(#{^uHd4~u3&_}#S+5O_@mTzKODEk(>NaB|^y&j9Vnprw4gNdb5OZrjWbr-v(vX<VbtHP6E&{%xQBpY;u`xhK!U_R{N2o_`L<2drPkbC~Wv", "KjMB1{ho0UQOW+zk6HsM9WjCvz=og&PX8c4*od3A07tL88@G$UUITwW5wE9%_{AlEGwl?yhIpYu`>+@J3n5oR%asDqR=IoIlQJE`NL9!B{GxG!", "^RRM-&cRXP7E<hY{7rxGF6!h-L3nQlhUKON^JeqIH5oW`*73PB<FoVNztz`#apA@?ZrLf3JGMBvZS^FG?+m|TD8uY;Mj!=O2Ce;pUAa&sW-mbA", "ql9=Eh7Y2mi91zqq(&adZ3qA)WbSw(Hyv0|{vh3dx(DM1X~*&=5H@VEFLL4VNC7M?kyfK@C*ekyi<fBE^<GNZgKN7mz<o-E8cWuhqNOJQw&35G", "d^`K2uRpX-Pn9tXop9Fu9xh?;?I6K2xJOH7ojQ6J1ZZZQHcKU}SZp8vh-G5`xp&gNy`|aMp4`r#Y+8NpeFZ%U`@TO{DOKD+XYf`Gn-Lfx_39>g", "SmxR=c&Kv>)sJsvc0a)1_2iKGKqZTu!c@?bt5kTev)4|Vh~V7&-Gic~mE<PfmuX_f_?;vJb|z@gmd_nId7!e=0=v7vKVG7nAD*8rh0F2jc7^=P", "z6s{wtZVDLW_puRv{x!Z^QAL)&RyuyM;K93J&9gJa^{|!3-n63dw(VPrDCb0-3dE|momg%vxO(}Yk$L~UHH%JU0}^o!Y?=12Y0g{)j8txD;1nz", "%E|l$K0bqcPQC+)u45-S{=y&$4<Cb=9TeL*<M=C(u7S;ru~q=)wX>jfeOLm}{PSZVmyK*ZyD<cIe|x>XqA3R55qf$7FJ~?U6G!6Q(A9VUV-f-A", "AqP&fZMb+)mI=Y{F~#5P+8y2AhfFueIm1Usy2XrHCHF7@1O0{m5YRYzYS+zI<ec5HT@EN;=3fqN0HwIk_xV<Cd-SV%DQCVAp!i1?ciwp8UU{M;", "2Mrdf)lLt@1fWmv>wW}+2-Xl7;8-j8odm40AFzB(HTV3GYDt47S_O=We^ozgy+7X2X=5t1@<^%KEBpQaOg+M^i)Hi2M7&maOKzwAaQ}jwA8v-F", "9^8WFfDjy*GOd7q0?kq5O&O2}ExgBWIW}zE94;I>|HljdV)NksDpwsgvAYNR9_O9|IJGBF=RBJ&SUVW34sy?@+_ib;;_-Ye?K%m;{A>PP;B^S;", "@!g{z=g+SUCdp$flNI~{bio_(<M-`7AI3o+(z|R){egj$Lo_uZ;I9PHY1mW8L1NDL7Nc1A9fbpquFz_<IH!0?e7Sb-R8^i9UtB&R6&QbAVN;ij", "(DA8)ySyWA;F^?HFJK-I;qdFEz)d0E+qT}1>dXtdLT)8<CgcGDy0Infs%$~=ftUi0<e#6a);qv5aZX&EF9pjLIL*!x=l%jR3y+J>(v|=@Im62V", "`0EHjE4akPzV+$U>QALv*YzYHdc=6WHziJ)l4_8EB+3c-9EqGtLc32v;SvfyiGxcMABBOSj3TvFC-1vIbPSLIR(pEISJY-Ku?D|_+0c&{e7f9x", "p6KRzz!C>Sy^p{Lf6R~BDD3F?sQ3Z~Gq<#O7(ai(>%r682(%~aKKo2_Ug;3jCw<6i4(&{%t{wcG@$mlJfK0W`!|`hGhe@+q6EeoxJo)bI*g}QN", "`FuBXaaaZ<y3zddQr*Z}%NR(U3^)&JuL$<YR8@vc{3LEwmen_2{7V!k<%`e&_=r79r^0`kL^B=%CQeuQR7fXCTcMuDqD6e1m{ds75fktv2KL0m", "Fj@Yo#IXTgRj%9vyNecURImQ5)!OY%<>lGc0{`kGm(;&(Z}0b;*7I;r6#y8qr}Ge$S3VDMf0>QV#tY}bX7uVXqI74=%UEQ?%M>hO@43$8F>^5L", "MlMa6Kd;^3A+asAC}G3RM1#AOzX)RC9YDJh7rTCc`G|ws;}R)iVd+8QJV2#!v;Y18gT-=l{Ab)#mt}%>UjGDDsO!<AI?elPHU%L6zmol=E6@xd", "q;NbHL^5)|WN2+VW1z6B;8W<z^W`fCQz0Tonf*aAd#B!icYR_5WeO81CW6J9T}^+cr~Eld+!vp~@}@Z4wji+myy(O7vq5=P*ntTR3ZvmqGs7r@", "&!2v!VKX1U;?{!D^I^qOtt*DGBa5RaxP}5T@pir5^V8|_rm2<P5pamO389$^A0CO8%(ZuyLpzEG>IArZjL4Ju#mxtcL&vtqwoRi#?okU}gO+r~", "%Q&^)f}6j^C#vFztn1hC&NE#86Q}sP1_ent4m#o}uj)-DYHJu7rYU8Z3FN{^h~LP~FXD7ZioC~WFN63lQlXiMpO{~9nxVQ^;}01<tPc(*05UTD", "6r34-Xtvhm+|MiikLw_x^>l4_<6p1);hM<a9@aoFF~y78_lSp+dBl%`mY$k^ot^h6poe0{kB^Vi74U0|*CzPasHKqc_x8Cp_jq?M7q@u4<(^H-", "v>0y=9~Lg<enNmPoz1%gd0J2`8NqQ^6EgP`Bhn+lNby(TE1LXZMH1L!3FOI}yTYJ<G!*(@qqLDgsWj>Sg7QwkzQ+r6D%VLysz|VZIQ}9TDkx(^", "#&RGV_webOMO8uQ9H-c80TP`2{Rcb<-c=4hcwDsw)u0IN(2KI-Z~z>B{_h@}HC)v`8$V%x_1@J_qnixz{6=WnyD(g_OaUc08Pm0ge0a95Vpe4a", "x}fB^$~>}{KKV~BXJ0-(kobPy&ql=y5Vnr?{{fw~?LHetJnaMO$>=VO>mz&S-}a6QtBZ8=rGbYGbz{o%^Ii>|^DO=j_7C$ftW-oHAI;rlBxbxV", "l01I=0KjL=?G2pZhwxNS)fy};`2K&GV+T>VSMhL@DxXDiz-mM4Wnel`p#Hu3hrJIMxi)l2s&;X`>5epQJ<0(5kcbsqQC#kx!T0<hywV4Rx!R3h", "{z8R(-`;MolQNdzZW+6~rh7B}5$T1NlV*SynkUQIfm~l%cYVDAuUCsvmq(9GpPzq=Dz!5Xecb=3lz8EI{ziVg>#NkS6>TjA5S?%Q6?gJeIh}73", "B%XW#wb`!RekG^z{$L;AF7vT<l~$le_m&UM;i1176ajF7R8voZ8NiST1~@{5A^t+(6h5>(H1Z@*I|i8d{0Iz{iSDe~2l%-kI%p)-r7wGGaq@U|", "fp2%vw8k?{fQ&kS9pdBS1>7D7t3EjRc&U(?`k?x`e{$uETr2<3N>hO)e}2>bb*6hXXr_~>UBY_3%i~%B!gxo;`Lr$&T!PW?{<7Z9)q8?vFK^sH", "G_yrOpPo$1pmnIO05L%Q_`82M-r$4V{WH;hfH<;uvm<f?XMa-TU_iGkM-YF7v|ox!P)irL8=@!0#rk9rmKx~=PvA|Pf=7*q5hS0$ywWC5@Y-^X", "ff(9&kOzb2D;^n+X7}*#yc&4*Tduqks$4@=KOeMm@5yf)X<G*)@oOFx4A-Y?7`Z~s#`nbo#h>CWc)Nuy^zB)qtv}zQ&rc3zXNS{A{P$kmbpPO7", ";S8eL=R*pEd|fhPo{0$jpSmV`UOhh_Gj{f5dJ*?y?8*>xQi}QcQnv+ry6@oJoyqjvpTMg1#K!)1r{ik2*s{(I{1=>q>F09G{$b|4;yi@;kv)|K", "C)g~;;1A$M|1gW>$KQz2@hTw$)e-798{@9i{$ctX9b?a6<NQSWWGsy_F2ei{FjZzm&whhN;XDDo9-?daQXYE$d~4d@58W>~LGK<ZT0g52%zS>n", "zR}7DRb91O>ENHw02p(0HWAa)xB7!ViP&R!;@>O<NsthB!0~8@0!F&{lpV`B0t?+P+>48*n(6uC4_8}@{>6CQ_x;h=BK~!Q-^Ho+a0htyN@UC(", "7L70Nl<{;~O_=^2s`uG}9*U}J{6kBcz|ujddqfb5xnM4oBN1LmEi2_1A<{Sb^^5|=tHh?d9b&kNMSlhQL9_SQ7h!n6Lu98iT$WP|yZ2tAm>+}q", "UR%nlBK-bbLJmwPYaxF6^G)EYMPI;q<IuSJP$i16eB>`YqnUp=eNQj|k7lzOO3k2$6O4)K7MW?}m2Inh@!s2Lbj2%LatL^OSUk46WFIo!EQ874", ">;4n-joaRD5piN7_|<a9t~vSfR5m|I_>!8BS5qVH)*9>hT?xxT)9|@ZBziBop+(UhY{VPL=U8JIf165(wO{7c{K2y<X(DRPf17z))1mOhVgLgX", "I^r!58KNx&^<Tkh=BOZv705nO$%OWIM0^H80QA(vzz|=!dktynU&!-Nrzi5!;0%zb>Cx<Bl=1u!*2Ne$I10D&{M-kC##<ctJW|a{%(SSa%oSs5", "dE(|p#{GYJd!Biu28X{|adOT``t?%NA^a=7(U0`WPEY3bzi^I@&3GX7{0G>SAivGPZ;&VXK0pQnK@IqU(!1xM0}d%^zmR#`Y&w4nsNwtwQnHyO", "#2H5Ic9eOlIZacwNs__*38{yZs)wWY718Oo!TgFf0Agv#`j0fU=6CW@3O+Fl_<kZJf;OLf!ycR-Fm|X2$2>knQ(EfNIyoR*9_v%b_*|&z#uE$u", "Ieui|&Sc9zxibzfD5NY*jGb+zvTR(#Tpzf692HcjNEmzLAAw3s|1$0FUS*Z_8E^bK^f5L+XQIkaJP*4$$Mr6A1~&yX1_AgJ<YE&Y_!93q_^61D", "FmjWmzI}S^1$g;DuxdJg!fOxtDjGM*nd0y8+WBAx4(hlaKM;R^>@UEwasdU1#uI(_-_)H$`9xM9X|(Z8+};@n1iocuWRpo=AfokD(gypgplHQa", "QX4(tGIZMifKU7)^yAa-=JZiYhmJcCw}<J|ai^!J-9!o1y`}7(TpqC;gpflgg;a&T{N4RKUuudW@pakD7xOah6FADf;62^w`h*Bme#pe*lrQi>", "D%zOqUcO%14d<>u&I>Q1=>Do{L<BgY`k@6FFs@gpsjMIiRT`#k{u}xLLV}g*1IO`k0k#5VF@`BJ_0C<>X{yw~d-w0c%2)pc`H0EK?zSsW=zNd6", "gH5g5C?C!NoNw|vzyQ&n55htgaq{`Gc2z<7E@sV3pDvs?`@BBx9$Bg|3bK9GPoFh?r~P|kHz+hGc<#T0^|)DHu7PC*AaCADSFbRO<@#J_zbqL*", "-NzN|4iEMop%;)!%sr9$|EYc1N`iXj0UoLg*vaGpROV5G;1>xY={j~#f2|s7I)5Et6k+SC{s^XkcIn!>zWN-y^#368EI0TURS8;dO=wi>ywtBL", "cm%KD^()2cf@I|G;|QD^jyqrPGx#W}p^z(pJ>DNi3xYl!>ES+DY6r_={qq9wEy0vF^*Dz<`(yF;qb^0=$@fjDeB`(`FK+z#*Oza1$U++adf1t}", "zyHO=UE0cHE;(MECnt&o-hUTGUbyzSsZX(%N>Dq5nb%YE?(e3*yQJtwRAd<tnM%`r_UM+XIK`;CKaQ{^0#BL^fNcH%w@vdjku8S%ALm&|VNdgL", "C{z?#_3QYF^$J83)c`v*@tgM`XcioNk>&6fH->JDcrn(nf%bQ6d%<2tt$&H6P^XqPj@>-H)3*Rn;WT3T<+ENDRZ;PBQWHH*Jn$6r>F~WhKkir%", "Nob7B`n9V$7B6{99DBIVrEMU30=+V`EMLFs<Rxo6yG4?&7x<rpK0y8?O=)qWYL5{WIheav$Pp8#4OLAM7=-wVNBB3TLW)Q+{}F4}HtL$RuYvzq", "R)21~&MbHMKg?5NT~?`W+?@bAi23TTaSWrUH#Qx2JzwUUn<REoT>!}F{Kkq|^zpS*_&;n#`QsiiQ#Utt?D@X2-=8{c=>gHT@s2GSSg~}@Ez)P$", "U~x6#F`&)i0l=gf8=Bh7Xz@ySt=ZL$d%phiP~3{GA}mz8E_eKY_oe&;kogA9X{{_S)u7CLT83ijALQtbZ$o)8rouMLeLo>inj;R0PVK7>nG=q;", "0FvC4owcSql@8f|Mf$8vo~NQ{GOJduXlwHU^&VPgk1qcXXeF?pSJC>Pn@qp;13TP`bdd_c3wZ6jBc((4NttlA0z7{o`syw0qo+?E3V$3cLAas>", "_2cZ`_>~2R?-uUwvvvdG=sIK#x7R#*l{35#=rDT2(WGjaj5FA4_7!rFL#HdVbI#Xi;=~@${aaZFe=5d<V}M{t!;M>`S6Xlnw2iw_3uhjyn@=JD", "4Fm?iWRbgYx7jyJyS5IpYkmAHP*v;vm5Nuv1;NWsd;HP-fR+aRqgOl*!nQ8Jm5-Lq{X_18>hI*==Kj5V{KKbB2y14w`%Zr*+=uqg#}Yc&<A*nv", "**4Sjb}3B1?&+ojz}01=tG(aEs-@o6FAW7wR`&D7KS-K1?*p$}*+apk**%%=T3_d1*g9Y3=GYw#b2F$Xu}8m$q>Z|+O95WN+Io%Br)eQQ94VT<", "AOlLUz(%T_>T#KPUH)f3pT@C5l59AWZ94yke~2N7m>cJs_59Aix+@=7c~;2^6>NC8>-F_j|7O03FWz=XPQC7Gx}OG^XpS1!n-uSH|8M)c#SIA>", "=jY%?w9y6-1Ug!rvHx>p!{#WhLILLj#`RF~!*E!A9q&~1nWEJGZiD^?$ME60@yxfdveK?4!~08tFL!2F-><zZ9G}LJvF&{TIHa9AJww#;Y<FmF", "q7b(J2VxqUsTseF9T8G@_PIx-HkQ%ab#6+3;hDgHHLQ0@AL42L4<sYNL1X1q#VmAHPcI)$qiY2eAIiV41hur_AX``Q8AogY*9Y+rY9JoTOF2tA", "P?wr1*M}EM9{!;B!QBolnx^ZsxvM!^?xgabLJn5NwEpY=?XY}nW8g#SK0A^xHS`fGcEvCCj9}R_og@$iMO`q5{7RZ~_DXim?s1_87hk&wK!e$T", "G*MXdHKyQ1(N?I<K=Qp{f|TYOT(ACYU&A&0w}mp73+M51YLFZGQeA$$j6TKH2Cf3kSsZ+LYdo(W@3Ga-pd%OXU&I-$wEDNHjF8oj)+;;sZM&cE", "ANh_$^;P`d$Oqm1`|&)oy8fW|H$9lDW7>58H?Qz+<6<&gwc=89at}EF>s6%E&Q`>DD;b&f?)R8<h5$$=n66sNb40t?NL0AIy?@8x-;NtnG=7a;", "A^b^?S%jqYe+Q!%u_^9>kL@49V*J%lMf=etNBvcmu@_+euQE`!Vc2}0^C!dw5<A()GD@xm7*J8{W}@&vdJF=Y9}cEh7|R0+XxB4{j$DFB_=v=v", "O_fwz-Kq@U_9oZ&tN*=+ISR5+&UBKoRQty$TZjA9`>Qbb`3#g-(#d0^qjA(Ej*TOSsR%jWhG*AtY<8<u1}xR+$3hxEgezFS#F4O}WYtbyt$~L6", "$Y$16MSlY+zmZ1`7fYr=k5Q}E?#ccNar^#;bK<HopWrf^_?6yrVyBivy;z}f89{lT;42v+JRb+XrjXhm7hWr%KZghZ+OOV~kv@9Wfi^>IkCvXt", "LC1{wpPWfsK?C~;SMW|?y*D>PSkB}s+n0XOOmTE;QKPQvRW&~0^(1!eQ;>Ck@kyh_^+L`jBG2@Cpm@}tvy#kutXEoo8t~TtmJj3|E2W`BOtZ)y", "rtFd{0R4qEyA^Zj3#gQ`f1TZV%pu8P7knSJ?LEEW`GklD`CA)T{tG^Xr>Z{ua18$H4`c8EVf%ma)eY6?2!8{k@cwP!cFuVn|E<>LG~NI_r69?$", "0f<p3_6cJS#VdpMPI_{CJt1<K#vaR)-!%X!3;<vaIpDFrAVu!p9=O4Wgerr=aLuR>cI{!K?cBws1`l}Tn4<+g!+(Z7if=ezAP$dX0yxWgs`VAn", "fp$oj)d1Fi<M^>MD<M-c)z=>dbRnggE*sF;fwi>FG~G}m;mz$tLw^9T(QI$<=ik47UxXO(+*MXeLolsjS)>4-*+uJ>d|`X5(0B?J9h+U_?C=3V", "rJelS(+IMKO^;&hQE2qUI3V%JzVrbj;Jl47SkzY^tB;#5hT6E)8_^~}c(k#++5nGLtNe<Nqs>*8>h0q~p04K{N!QJ!jO_gXhfNj-4J0U1#P{+Y", "mMQ!>@ViIKw{E?0H}wabU3J?~6e|@~d2po)yN6DryfJC(zLE++09fd4!wB8T@@4!*2vw-2eQ1n~iKYL$A``_-ZeWJ|qMt6R!mKw5`CWNPHFzkn", "Mk;5`c6tw?w537wy0nHExkooI$m^HALFQWi2=Z(_sfa8_a8kY@r?mlEN3+)(DQ`o#Sd@BanopN5s$$L9*&xByTCL=TXcN=j>X+f~bw~&e063@i", "Tnj4(K8g6;)bJeDZ9|S)=k|j?L0z0xIQZ!C>=aSv5(mskzziZrTQDpv?GHmKIfzCXdA8C<k1pC1$Fb(>EI4oZDykd!28n<NU;~w1h$p{|LYlp8", "pGqY@a>`c%BT-+}FDxu<_AQ_Ch44fntd$x(r54u*8OR02qtq+*yW1XFX$!n6k0(J%B*CjKgS1y@?)>Rp$0G@c{scL}<;jtX*YFk-P;Yhtskq{;", "1;;w-91a1RilD2v8i#%j9J)yinSP3E$c7z0Qf2e3NQ`NJItPp8fxIyU-=yhMfjmO5NQvwGmCoA)4IC<V%3?aFSsdq=Q8szy&?g_7{M<Bcn!~r@", "$%b#_Px7vze#89RXTR64bydHzCrQ@vgxe#h1*I)x?8=1#DD9vrJ)jsmb>63Xi+hN?!Vn<F;X<JHeAHRQ)mkd0CJ7(m9UGv))EoGVCZQd^><&_`", "$eXghh42#OlzVSStec?j#NV#=@ZhX@9937Y22<RzuTW{<_G=x0f4bUv`BX&W2nsx7Kwk^#7hvH2|A^=KIBaGK{v*{ZwN+r~`wyZmi%oF2@!u9Y", "hW|FVE_NT_yk}3~)%YQ6yRY&vyRWxS{=ED6t^JBbRK{+q{6GUZ6#x)BfQR#1^G9cAZ}SS9D@T94-P8{gF48R`0_AQG9<OkEkMVHDkszuhqSeq2", "W}ww6gC<1z;z1KzVnytw`x0D<G1?%2q-xy;K}-hv&s!}x^cz@Gk2uM4A>F0?NC{{4@d!Ema^to0ae8>6ifqz)`!OFQ*g<;A=>DvSVvlqg<>)hh", "S*iU&JFoCZ1KY#=d;xY&lX`k=fN<nL3cvWDs|Vdh_;30<#85$fW*fgvD<i{^3cu09`K`(X_y=HZHP}K2J9g?s`v?9d44>Q;o$EXBrSw4G&mbXl", "tM<XLH7f{du{9_N-;Wb;uYf_wDU!d@F<%P!aU*nSUR68DD-Vc5{s<rV_HBmspC7)_pF17&YYyj&VR72kuGo7&HzVyeUd)-ZiNpXV4sMfwP4c3w", "BJWoZvSP5vlB3o(+||`TFWP5e){!B;T;~9}z{A5>TlgY1sS18kKkT~y4#)6>wkHi?i)?C*RFf}Is=RG%*{#dh75optv68}nfCvrjm2D3UR=62f", ";G0}J%y)$^8+7dxt`Yzo{E!oZmod0A$lU6wfe{3ngBw?!)L!@o4mzPC%-C#ylP=TNmQPwrdAtPXtBPMXuG+O`1=k?v)kJ#h9}XlR;~<7)p(S%s", "6o6>{l1`iJQAq>vkPLH0W(AfJFW<i#!z$th{6Gb{V4ui6ST27eKtLzpTmFb|=E~j;kL*z&zm8Ofwm?$=K=9tH_MhI=SU<?U_7f(rIenl2apSkj", "_iaL@E5ma3PRgxI5C9%tmODhj8o5Rq$r1pzjTcCG366=x4b)-$CM4<V@K{Rx`mx8)a9QQ$P<8+slzeh`V4ML*hUJOSw$ZpaP!45fgc_-``Et!U", "!V@8NfPp#XCP7uM5pQu#i6-<dWl%W#&2}6qZ(QOe|CPNs5+sI7tbaE!f%%c*LSa+yeDG~J?*0{tpoT|aH~B&^bNG;|U}BbkfmT_-bZDBt00vET", ";4-wg*0=Z=xxN-w2}Jj5{%4!6D{a2`2fo6ciyu1Cxi!k+PLVd4Jz5rNx+6M_@ruTYQ#mo`EPL33h8=(g@pI=K00b6nm{V!^f@8<H#2pW_w(K<a", "hyKSs3lCsI;6IwkZaKa)!Tm`#NcE+NimZ|~nw707VL=2w_=^nJfF{4n5nPe9h-@%Gf0RSoRB;9q)lsd6=!Swccb!-NrlY2cCcQl(B~7RKNQS5C", "``ANOm|=e4j8idSEe+oPKf?w8*kfN_sI5zr5Aa*>G^x|q%KDOqp1Eb}C6Rm?9X(FHvRA;i6KBc+oye`&sQ@7Qt~&K~GKY*_$DGch62y^V{hxRm", "Efz>!<$jC2>rcRSiIXvMQDndj4d~Wlk?8R1bhbN$>BIFEH-7#NCZ76#|66t<|MC1?I6s>qC}=8b1L6D|lEPy^g8WCnznS@Ep|zl;M^Y#7d}$&6", "uPZKZV~rTgW}rA6lIs5U0Z-&-pz%jgY$U-sAc{Ygffq&`gZU{RhljwZQ*kX(35V=E{MZ2skv~Aw3ygq(cRKma=lbB%N-i2#!Pc(80E2=6f05l+", "K<eCCByi7o?pCDj6zbR7x$!d>P$@_FiT+g4vG_TmZ^CDcbks>umlRj5`}w-`qeuFsZrz8fzxA}#+x!xfh8aEz^#tKRQtc)xkgxC~n4H1Uo81lT", "&46*$v`CSREge#0imPs&0&%jj02E<dn-y2`u%J3W0vYREC;2G@cOn6#COlM-8|TmQZmmC(8WIE!6shp7CRITKwcp77A;1X$5VrdN)16CmqO3p7", "juqEw93?ebYM<tn9Y4&~1KwP<@8-i*JrcL$-G`=g2&6P_X*<@5!E=w~_wZUuzNTrV;~z(AiFTP*>SF$)x$Ox9C3*MoiB|$mu!9w}%ZF^H02ar_", "`x|C_e}bb6$!S!|Xpb@{GPopqN2cTez%~dG)_(&h5%mU$7PbZ`q9LgyJ$vvR_;Kkn6Au*&{VHhc*hsED^g&<E&t)}XY=eXVM;dAV4?B18{MxVL", "ITQdvV=2OkOHGE4Kff#5Q02yuAb<#I6X?Zq<*KpMm@5AYakve3-*u-K(T!@T6H;h5(R9++p*z(8a&bK{DGK*(9VG~W{|;Zs{1@(s!?X2i+fScA", "!R+oEwtpaRWbR!)-kda2wQ!_p3*aSJfM-cM#)EQ;Sx*&;Z{hdWJpOLz*-jN%Ym75)ya0HUbr1&v|L{k(vMLmD0R|TU#(|9BEk{5CY#odS?0)<O", "<)cb9`!M>>db4A#IM7wc#j6%R1Q@|+k7XX7hmqsyhWY#ZM)g22WOT=sA^gSbPN?!B`|y*#yg35pN(Hte{wCiz&j^qS)v<SS|J7m);cvOG(n#b^", "7$mjrgD8XBJVpvAp_ZBMJqQGl<L*~l+yX&!L>iEi)RpX8-P;fH%<p;G#Qx*XWJF&ZexMdsHgnu~K?Bz9kr&ogq)5*3unvy2%j<F7IK^^g@qeE^", "mmlDz^wrre_D{eEGCyw%=`a8MMgu1e%?1A)^%8|K-|Ww|!6A7Vi)Y%#v2a89O3O+BjJq3&q$?Ny^B}$(Le;@PWVBIQ5()kY<9D(Gt_+cXyFdj(", "tpM$E#Og;XRB5O1?s*<-T-(PP&+w05;fNAMAV#py%u=)YB^t$7uI=dF-P3Vl)#*ozNj{JlW&d*{AK=|>Wo>px_uvEd;GKU2tiS5Ui}&!xF-)Le", "By4Zv3q|}Q_B3H=tNtog`SpEYSzaqTVuvCC#4<MCg<ON2_IQx9H%t9&pqy%y7Kwel)zz!O6x(fF<@tZq$#>Q-y8ZwK{wec~YpZ%sYh!pd=l=wL", "!<f$NQ>EiSjjI2G92_1=RwnG6%Hvx;*(&TZW)u7+7H93xb9*`e|ARC2aM&KahxaGokTqZN$tU<bGJeD=G>4hAD-pCY`v4Hg^frj)#H(lDF292R", "8x&OlTPU*Df-4jJ<Bk{qNYcA6;>m{UoN$S*J!Tx7_0D9!YN`GMGK^gVL1t5V8E#izm)z0;SGK#9269#N@_&S?&)n;0<~v)L_y7VUKLSd`o2ad?", "=??9NuCusot{(6B*xLrJ$33M%KN40~os0bY_(SnUzvGvuClIhvKY$=tHS_%c`SN)-4XWzQUNh$xIPwqHU-6op);Ii9%GvNEMSe+Hy0WtjS=`2&", "&)_X46-zA5{t1RuYwm-e8GWA5N~qB7z8Ygw!Vwe~O%SRIhez+BapPm89jQ{TVt*EemAm?X{2<QxuEctCCXAVB(-QjnfaxD4t7>u##GyzTwf`1Z", "y1!M`{sCB?^4sK9MP|xhNVH&j*3bF-WM0_6zOkbJ96{lW64q?~8ULPy2$OsfSA+5HH4t8s!TI$6f5rka_}}qGtN+2uNJLfDC#>1CwNW6~@Nt^5", "LCyFVw?CxM{}%JsspO0=&}r;e4|Gp~!fnU+T!Z>Qls^Xo20#$1E9|^~v;15EN7#w0XFGr^@^!_3r&<uM=%Wwyg^dlX5>+1UN~x=>KWk^{k5|ek", "DybTdKO>K!f#RV!Qd{eqim#c#`4v|OAm>W2W#K=LD#pMTtf`OV66q-7R#2=rC3HWDDqfOL*uFLyBRFnI>sQtB8VHFVnH#^te~vb6<(p#c>H!z>", "lL<()>_MsdKNkC{Texq!6&o!plw<)%&+r$W`_j316Ft}l`~tt>OpF>OUBs<%pSerNS+RcS^>Q)7?pG`->C2j|_p-}GlBrU+YF4Y5%C*T=2Up)7", "`QXf9;_W4DOKYvq4Np?`&jXc$?3xY5**}Y#DPDP~ELa?%-+gEAIr%>o7q2c3djkBvi2F${KhE9y?MmNuMg%{pWEtfEPw{u(zbNxcOOgKckQLgk", "iZ}dV&d~n`t<}z4QnhL|(~sbezT=a1W;sg%nF3m0gI2y|mFoY?&^7?8HrB?7hu;1ZAOsQ27x)O{ZGL?Gph)PWW0!UHx9EtmU-54si}QBCb%Ch@", ")Rq6>rSlf*fGQu4XrcX-WVF|9`;m!?yyVM}k^s9E3q)%xYYDF#S}4V_8xd(ll?Rib61SuGDKr8B>hKk(+dqq$W2!5QKl~!U{vdwKBvibm5lZ|P", "e+aZW7RwaYMW2d{qJ{Hp^}fI2a)0)2vGFYU7CDLl211ydfIy7BT<0wmmtprVq`X%0XL*HjqO0p10Qz6Tt9h_|xn1#CJ_M;*dcF|o@76$e1wNXg", "30kVO^cdx&hr!C<fg~T|i_r%Eev6xAe+;y~OFaN3B>o9y`+~lJNjAmxxnk|iPs}v(Rx|J8={z49K)eO}7w{I&_<{OqNzzv5nfr+o74T2u`v_3O", "$?#r&8`CY8{LS}$tJURm@mz&xYmo5pSxCro65$^~1@W*bgXy2yTylr(FYtwK+QI%1z`g`ZV6sl{yu6KU|3ndC&&%N8`|`rSW(1pJ=!1;455SU_", "9%Oo+(n&8F3(^t4n=%90LPVZ&OInZpOIfQcVm~wh`~WN4`}h<7z48)fI#Q?L^oDmM8UNUo>hXPj?ernVUb_}*@&j_9;=k8w^@AG3&X;T<s#M(~", "UuV1&Z;|*}<kfqX0)v$*jRN9nO4)6If|gmqtnh!bMz+4VGE4vJtxAJCH#^KgpP0S{%PLeYj)&eJqg|1wqy>KmY=sB1tJC+v3J4}%sS!qoT)Fpr", "Vtz`PNqOxhQL{gVwFUwVe~S1JKB6u3o_J2rn;_}fOYk^767U5PzxYi3hZ<MHJ*IC6t+FK)<TLPC2&dBFFO~4E98OEpV56mxxFi|L*xjG75Bvsr", "XJm1nf}g-6;vEYxhaFzme?Xvx=#(fu{sN5)QXn{9Tj)jbgrEc=Fm_0Pi7)?Y6|MR6DzQ+%Cood3A`fJr1Z(I5fu`ULKhJ3|W{UNAKz4ncrRWq8", "fDmQ^kcc2e@Km?SlDCH!Gy;Q7&I2zzgK$T|=YDY5aSXE`Aj`-WSRi;APrLf~gcaxF7D2`kOVLzK7o;-}v-H^tO0M)*6}}bY@H$t*Fe!Xtj--r&", "g@45ZFd%CcrMR<a;Bc^fkY6AU6|2tgLm>acXS4Ud{Ju5Y2ObhL>{Fo?&u7`=Ku<gPSuf*Wb$YyK{0h%b^&dH(AcB_#M}a6Q_=D*EU6$SygHD!x", "s_--d2tf9b_+P`Uka^!hI=yH$>ia&3U@l_+jK5M1he9*|n;`ifh45fLeqX>M!?~|B&mFHm5P@Z$75pQ8ujrnB|KH>O?f&2WHa-5|`2U6Y^Zu{Z", "&HlgFyZe7{5B~q(AH(>6|Ht_M{Xehz^8dg2_5Qz?`}==y|KI=L|KI!j{lB;N`G2qV`Tu{*)B1nUBlyvO#@>m)f3NYs-;9I&p;sRN{w32trGGE`", "3)o-_*6#`Y|69qo)B2ad<4pda#^f=-J9qK%!1Jd5<^uR-L$rT7^QUAc<-Zy`-;5ja(7z$t^Ur@@%IFNmIJk)Xzc=cAnt%2A=)r68-@kHqGk;;(", ";;Ya%ug|?@zn}eo_Kq&<KXhq7Xa4kXG(YZ-+K*2f4eB>fWV8fn!pJ8qjg}5mOSZPfniT)W9w0I-REIvlew1Nl<vS7bqr=Eqjv*51D8<G4^ha|V", "HGF9;5ioohPArj@F&_`yN?SPQ8F>hgdG;4|_}OO%HQ$J63p>Ibo<I=7Hoq`KSlspFd&`7!7Jgq*-BldMc0W;LXvW7}sd;&HPW9<j0vsI;N&i7C", "o(bQ~S~GF*vu4d>4kJ<V_5OjsQ{u_%1DFIlVd6diF)%Ut4#!`}hKK)NCFT-KKxjdb-USI*pkikyL~X%aF{i_Y>HF1QpTQ<rMS5RU=IZ1<jk1S{", "fBkiZ7k{{*`e!fa*k+&G@H7FHLMCnKGyw_yz;o-*odzQJv)vTvV;>$|Jubp$JI4{6qZFycCE0VL0qNU^BUe`uUO#&ycd)8c{@l71CW`v%Ie4XT", "5Pw8R#T}L{9$L*8<N=pjWB3x#G5SZyE(TDt2TOeV!Ad@P81Ii6oJfj%xaZxo_eDZqKNTZ@qwgAXymypM=VG=saQyfdL(cQb4Q3}1Kfsr?%bII1", "cq?`71co5M9~N28ESDZOmX~{%4vT;D2_pe{-k)dq4%&ZYp^vAY^2Q;M06`JcKjMp;{092Z{Ym=wR#o3V@+BUDmKmqR9&*wS(X5NY1)Yg^PF4nF", "OWpu|gG9MLzZFm|%4ZGq@waNZ3Wd6(E)!f6phHbq{0Qo5{yzZkN!;IZ@cr^z=yXR3zi_R{>ICxw=diGjS;~p@Z02*W*i1=?=5t}oh(z<VlQGl*", "MRGkLJDt5Z0-jN1&HtbTKoN)%6V7k&pmH%_e0z`F5?%0WkctGbBLEOw42o|@?;=x}l<%C@l>RD#C#jC2^t<R2Zlz=A-4+wwm~PGs2mqi6mit){", "!^~s?&9CQ#5sk3LZd;Q+fKUGh%)z2RKQkemp9Ya8sd0fVmw&mk@cdcw?97YOVy29$D#Cx!Mt<S>ZQr<>>lJD?R2f-yb?eouY|ut0h~eliME~~y", "FlE>RIkU*e@U7nnWrj)Ll+VAot<5>p<;{1e(Sj@ow@?UxME4*%fYbpHjI?r0%+-Jp%>GM1kY(cQ_0fcVl(5CVmQ~RPCD~)qS_hh*iHzR>{brp2", "Jc=cG#$tLb1q-Sy-%^LP%uo4f_3w}Wc#=LRBFZF7zQd;MIfCsB+w(Vn>EbIBiCo}W8a_L_8)yU;&?CGGgQz6N;wZfUOrAY()cgThnJ{n!8lRYZ", "pz+22G2NTT87O8#;Vzq;>CE@~LF4`{_~as2h~dCsu6-!a8mZuGv;$rcMs^?qzl8e&Kc>|Fh*txQ_b_NK{}`XQ^!<YegjZpS+TIT1YGZ`h;`_7C", "EPRJG&zqRw0)Po((Gdg7Fz@~#Ndh?hy`4diBz??V{5^y!?bwm?#ot(}-sV43`1|~GFr{*XmY$vF0#@fPdno509Rk=p#+<{uczRUMbBHd8&Pw#P", "_wV1>%_PswX3cv$STxSPZ|l<xa82va@Cs!Af9k}446qK$V;Gq~54zo29-l6t;7t$ttr$D4uumYVR50u8Tt&|K#_5yMY7pTl|9qKjK-9shlNR6;", ")rCqRg_}9FPWfjaejo1c48`m!vE$q$_G*#pkGl{13_tU*W;C3=@8}hotZDFJ=-8+RTrguhPeO(mfk3|_Wk=~fE=GU}yMK!nJ=~f<&Zflt$gTb3", "(D}<8`QVW++tr3tx6#YDb~!?_mOE?jbs7hQ_AM?t0RZfO6IIWe=l==JdVEJXdF%=QwXuM#h3s6Z4HZ8C$fe{ISjMB9OzH4uyk(^-?t2D{#>fBI", "s*3j>MquhJDgSbR+!hfSo2GM}d9Xlhf~=GG78~!kfq%w*Vht_=6j#txG2gHMu|G&+V*h}i&qP{GX>=#U#`GJP35Wi;W8gmUP{jTRPG8^O#CV^9", "{I{R*XwJ>+FpJOfe!_DsEZ^_~R&o{_{Q^&e+5jU@-=HtSKktkkNVDG=5h}xW%ryVoIU=6#@YSk+n%?dS>VIDwD67n2li<V}(Sg~`zOnf81Ec%T", "cy14mN&0dnboopbkNf+zwMBC?<UTSkvcXdNr>%(`Uxp{fKgKR><U2SrWA4uFx%-#V&=bO(-+70>r@}zu(?FR9U30aMIu{;^Og~DZ)zm0}312m8", ")vM%W$bn5y9AMzJjKEbNMc$r2kUl;LqIM{uOy|%sS@#DMAX-k8)0z7LvW(=&PDkQcUA$!A3e2XqM3dl=;QeSQn&rMQ515G6FOh+QE`IP6WhF|L", "tu?TuLVm7N9iF%n4GxFg_huQy4(eoX=b<@(-{5@l3l^s2yBua_@Q9e=lK(R$KcP0va&w*moq`ACN@g|aZoL9wY30+W<3r{4$G~n0gmF0~<cx6d", "=s?2<7VFEFPd^=aCoCc%3L<`_-T&Dbmc<-+N;daqr;l*;9eed3yUk>I^|*15bB;V?7YUUk)fCTKphgkGg()8ZnL94P!GAjR#{&d6Nd=`soR~p1", "jYR_3YH)XTS>jU^b<nGsDE)`Tme>W0pZ*3j!vC+Wr>$BZIU;^U(@W!I^B6ccsO?RyDbCIXRCol^{s6D3#7)WLZWgTn7No9kfhMkS(TL2K&iWI*", "6S4b=eu)CFcag$~pq{}~K3_ktrjiVphX@BI1T=O{2ryCb`uydz<rn^XEnDqHENvoxt9=9T=wBke*Sx}R-Ue{#LZYvtt~&sg=XH?got^UV$eE@c", "(GwO48?Fpk7R5|z7~(>jf6fSjN8>^MG4-><il6J_cs>dOl6UZ5lec#|yI(Mo1@vOsSAM?!>XI_~$9@K5^KI>n!+=v0Feu}LJ%V01<#a7!%iA(P", "`A2Z*0YN#YGfV!Qxs#-}moD6PB9GGX{~*V}>_FEe^@dvml8af*f4F!o?S?c!l3VBt-C$_>Jvy~&Z`vQm5168^8=2mg2a<mVU}>8jgnxlJ$HvtA", "V^<taoG63qhJ|9tZaIAc2Os$c7sPx`|8>IC{KpajyzNb0b&dQHkke5&8!<j*Gw{fxcMhHOq|@fQ7j}1dZv(fGUG?kPV`1U+JAq6Aaq-5#VZ*(8", "5zXk_`4kXEh2-d9Rs7E%{QIG4c~ZG~?h1^)`rf`rEnfn$hhBwFFvdQZvv1ZU_aI|dhCAJa68-@d;icWgJa-vDjU6lPZRpzB!H5?}AG#x7y$9Zm", "SC7f<#+-@G1O|-%0Fi4zZp*LH^gOk_v8PWdXnY4&-Aa+izgS03#z&&b68(f;bg(=8nH~~Qrnyr!yi8A`({zs)y9?O^SP3im{|tQYuh;oLut^=?", "5jt=1AQ1T9W+zUT8)C(1)Uih9P9GYXFyvdb_r)>iq5kOVa5DNBm(8!Wvk=NiiUrt@KX5uCG0ODs8lW}~=E3AJ|Ffq?iZ9rq)$8}xN{2D!H~5|D", "XA-+5y0K{I@edvh?5yky$NW(2$g^*nz@gnYgPxYe=$6*ycyC_UxIUdV>HqyhG!vP4%7o~z^Fu>&-hV=mF?TSwiJ{teegI8AdYzq&?T%Wt5s1Xi", "CNFPbeu~vnWsQdOH4ba$_?+*Vk2v0SVEeVdl=gSutgYGS%9{8KZn8OSe(+5Wo9Wb_on1BuhuiXy5g&v1K6|Y|1-Z2f;4$>Min7V?JEJv)+i2|U", "7|F3kn1V}f;n%GoTxVdg8J8O!5F*%)Z|o=nl%HUne<-OAVLBvhH`AD_DR|bX)(_y3do$bL-&c(m6Op4)g{+v+8q|V6I^J(H0497v?q$~eSfRZC", "nxF7q&D(1qJM0k`#AjRZZDB_YJu+*}?TSsgfeB|(JacK>6b{bVSl=)pjbGLHI(+>WaB3=lt$W;J7$D;B<cc6y(3cu9Xn!_GtoA2Mih(yG5o#5o", "l*7au`V~`m{0czxbmjn-)yBJ0YgqWqQe~)aMfFI-g)eXL7S)G;*M7ziZbHu87l$?AbBbhV0U@%5I%fgU?%9A8EO^~Wf(+$c9OrmnISx31UuKY$", "#~lo!70>Smax?H>47kHO#xCD)qUj%r>t6nY%lB0YA3lEw04l7rD<7ls^@3RU!;h?jf7x_D{5kv{yWlK$Zz%dM0&%{*xA%|h5oZEKF%Tw*5}NR&", "i-!wc?z)_@ltcc$m?FTVa0p7^XmkG>p!<&{OB|=JE5*!pLPI9+>8Q28FFg1}35{MyboaHN>}fs4YcnUmR=tW{4mDAv;UA$AJY0tyfT<37`SWM(", "$@|CVv_Thusx84(Cht*>cai`LA?Qv?vmR-JVh~0M64G|8IQ|42Czo&bWn-qc3adE&`Qw)O<<}g%JMoCpPx}-zioIR`;n24Q_i`6~nRGMfnW1*T", "@Ub)9-T_2dk#9Jy5l{i*e18@T^;G!yvH_u6mqeyp^`hq#nZNkQ!B1ZkwJmAi@9^ci8&L}~DavvbW#P;F@m4=Ax~genLVRCyJJ!cyuhDY+4`H`U", "n-63zk>8wT^&h=5&jq!cK!nMlf1ezV6W_)#bt7>(q?W7rEJQj-y~=u07Yra}pK@Q|q2mv?b_@L#-TfS<WblaWD{5^+Z_E1rdFRFp-_U1$1ZI4S", "puTW989$lpD&LxmvA4U)dEL=T|AdbB&}i-BNt@zai$}J${b8<v2L)xH#T-PmX2|^<UFj*1_xHrUoFD!bJn~^O!5FJFfwSM=zciA12O--m!co_+", "5c_>Qs)cu}Vmxv0vBT(rXE2Joc>t+NeVPQ0x2`6(1s8hP+wbA#`@|2vXL;O?Y~#hfmNx1#Qk%!Q@_;fZ7dcIsKvyvOH-C8WZZeRAb_5%*g~E+v", "1WShV)$9-dvOZ9nwGnq(1cy%FbPjocdy;4~D_qua=r%5lUT;)L-|$;qQgDvo&^n$Z+tjrX{Nlz>2&RY65-e8mAbw*TSX~-F6fL+KWY!j*yxI*3", "0-kYQh6p{n=wm?ZoXgcC!sonC4z^PT2Jg3p-GohgyUs9F8h#e)q0}hjNvZtN3H^fE?Q#cxSRam|?6nB+ySs;0-*!mJg^6<TDC396OYS%}>8Gev", "!HVg2tH>TZ0vSde5)O!c3|{@EWW<*L@X8lCVov_s|FO^N3&0(6h_xF4TmLQu-G=ZI{U)B)3YafQ_433Ik(ZH09wDy7-NLg8gIJL=-h3m6;%qvM", "HUGVR0WRzt4m<oHoefU@ys>93%AGL(1>mH-F-IyNYH<FJrf=e7XOL2)*ybdc6*oof-lh^OQFG|C2T-j9M?fZjg~H-Pe*=F8T%Y@l{nxh!+aj%Q", "umU613BJQx@Yx!Ubw}bE^Qu9#Ns5-<mpyM)+!Kp<{vRnceRFwphW=BX`_&`+a@V+Kzl@n8u?L`v>-b`PMu<tqhmhOs7|_^~)5s7VA{R<;kYAE4", "#<liaN>W5L=Qohl8eSu`T=7ToF~F2)&4M>WbLi9iv<ahqP9>sLuP(#}N)_>)Zf~wLYMS=vTkYitS<I?qrAF;RtA`fiuDtPCP9RGi-1C$rY^gVP", "HdZ6@W`Zq6PTaZWKGHe$q0c@jmnQy$k^C@Q>h%fX`}V!YbtkwcELN=wiDzC<qEg^EnIWghTSu6WPMQ5Xznh!JfQCZcS%MQ4K-LFlhxP6d5p@a3", "Q7w}n3SU{g0mPyo-QB};4ZnjMChOK>+@3IYB4%$)zWaE=fUMj_M>mO>zb0FP=%XEJ@H29<Be0HhTHQ+9u=vgLs!=F@Dpsvp3EoZR1_{ES55lUI", "AF{XR&VOK%LNSp(;!k@BX9$AFs5eK8=B<d2_4yWi@c#C?kU}bPwQqVS9<_ZK9NkYq!J*GcW!LRU-a`g@s0wq^nch6=jObEAufWq*vo0TQV|c}f", "?$6LRjZ56QkGIF^#Ao+QE&agP^`b!$&#hZ^0U>K~s^L(#e3qvT{wZ^FfHZD(6pTBXT97{v-}rf>GWX|>m>&L#1V=f-M7qEr(Fu}_j0`sKfG%d*", "o3Uz;TiTH|)U=AS;2|TTDtnE3D(StuH@8N$D3W}T0}vYu*c>JSm+(ey?%u7fIkv_O-jbwDL10n2-bF|i2l`{6R;dC+F5Mdozu@2qO^uFOd>A7u", "=}q!<6v^rE!t2+55i~U1+aJHjk{HHp3HJM;Wzc#Hi6H6m2!X1@O5noVvs5mAX!<M-1`$@3ySL!6S)1#F6MuFTCwfKOb$cu&-nfkGEeEqwyN40M", "&2u8iyE`c2L}~(@sg`2!bkn%y;#cqxLpLZ5d2-E~v=XUV8|WZ*m_GOdbw9$<&vXp3V*cYd4AmJbt*|t2b{E9k(NRh#5pSC<BEWv~J_VSZVVh7H", "0hX!{I_(FIcMk2#y!oo@59<v+gDDZNe;l{_PJ>~VY_4p)NC+o<PW(WS{M5TG5#xjD&E>jDxD*q^JqC`OH9W{tNz~7uG<r$_AB6*~w7zDd<&XnK", "@Toq4evBLw{$;uC{y3ZIw`>4VyY673jo)|i-=DJ0Z)Coj?fV%KVEDvJH-ko!C69yD59ljU>^z$|J2!km#*$=Yib~gO=pm(l=N`?o1Iw9z08Hik", "M+MH}=TJyV>zw4>s%eoXtKziuod(El<6g(TuG}tkK$3g$id2nYo_m3NmJ(&<@yqur{uq`L)}O_BdYWKOeil#S_gEl(JVYC~3zr3P=hWf77^dNq", "o2MxLBNdtq2w`e*%TfmvN(eSi%4Y7r4e_J=ac|$j{x%C}4X^wFx%4VRAK5jLWw_oRjeuqxpar7urp>ygdt`>O%JEIJoBZ(^GD@VrhYfqmO0(G0", "t^@`cX?>aVHw1|ps&$uU!bi{WUV6RA{$*Z%uJGf}RjA;AAi)M<fS3=Y@E!&yI)35q9F8YeT)?=~(c=HU_yW=GiF*CV)T)4w^S!6KG;-*{{WZC{", "ddj2}B!{vjYuI@6H<9S0E6@)F8V4e+Q789--@z$kDv0PUhsMY|o}7n&Y3!b<T!8_Z1?3HMUxOUs0W9Dt?L(hI;6-}%Bmz}m{xJYVnnn05KS?=n", "__zl)RV>;=8iX}9HgocT!BfQqVl7C+Ht#H-(UFHtKaY<IcVBt9@h!#!Hu~uCOLl*Pdze@7?LE7XfRj1#<<CJOahph{!|(ujfWSk(Se~vO$ZAmh", "?OjBX$r}7DW#%uMI7sQ1ixp|Yr+%{P#r5Xb&v@&_O4cRQP4w}AvBh*e&VL+Ug#QEZs6XN-1{YcIwTW2%WwhVIY^dxvDEbj?jkl=5$C7TFQ9vdf", "xB*81D?A*O^N$X-g}7gvwL2OHhk!~4s^r=GBl3q=ur$T1m$2r!JrZh&r4k=>8`v(LwmQ+RPFx_BDJkxZ8|#~j!xq);Mwank$o&Etu@Kj8YpwY%", "46IqGf-%q83~HZX{wKe-L+r~-GoTZX9!f@>j(w3)IdhiTzJPrr%a^Jz;K(FMnQ6$>^#U0k_HTz4J-vJP`Vc^k=0m@L$+6VDw#xvMCYpaFn1QT8", "jsDXc+v}T5hmCG~C4|i2EqkLzh8(l-@1IwXeu76LC5Gb6m^X_LPky5%Y*%eUU{9lBn)3Yj$+rP+e#G0^T9X$tx6T*>xg_yjUPC%<v2ox}Hz&M6", "w9G0Qh7S;Yw>%UDQ6Lq?BbtdRb(O_Ss5Cs)jgNguhnQ(;5nC(eh}Giu0z-Qo8x^m!OxM65+F2@?laqnn)3gaf28>mxsx+{6aB*eVA9ziBo}Qnd", "Mv})eNi-h43}%d4->T&Qxu76I0qSnkcIl=AI(x^r0+uWoe0y%9JY~=e-m|Yp<<xcML;nUX{1N=bo!g9v4fi4nL)F~=jM(+}GCbr{<?Va^`<e~A", "BAt^O3X;@aPG<72)0h}dxoSxCYW<A%Q#Se{r{3ubdd6rATh60j4(g>Gcq&$+1eXqoRHeL02tkXfq!8!c_t0w8H806p&CgGcnhf4E78~phk;ArM", "95z)jGYZkZ>DhDXVo18j&7=**>OBn5)1tU~t0d245n$@1vkGm0M6E@v%34I*grUq1cwk#kOJuqefG-}XZ43faWb0f!QqBJejeUiQ`T{@0u@Cyd", "1$dB3wI9PWyX^ptT*o``iABY@R1JFVK`V=?wYjC_lkOrxr{=jaOt8Qj5%Z1t(<1h7M$~5f#Ig<W^aH=3vtN&;YK2W9qss>Mj!V)=htXtW&?dPy", "DSvKeniPX25?c!jw7-cw684oUI(YfAq>qg@LfX;rMS+BMr_RdEk%XhBygWq={9|@$!6sa?wK<B4Ao_r^;rvfp-b!DsY>#D>8#+U_Kj6cQk)S%%", ")g_DR<PnhnmHsgMFF=2G6C?}K!Qc}Ht;1ZvXy<G7AOuetlV~xiWw)y^I`jai<g)h$eA3b0<sHVlbWGCP$<M(Q<fEvq&i1=Zxn#X!vmMs^5j~i{", "*Wl(2wl`XC!CWfC3rhIuSmR`#*#>=7?I#tD*a~2`nFbLIiZNKBy!0BsKeAeI?Dk`>_3@^FeToSqZOc>Ba<t?Q-ws%k2K49^ZEX{Mxn@L@`|J(M", "5(^un5!3t0h%W=y42iEnYTmU@@k8$s_2nYc69?wmFYL=NK8Smu-A8(f-=Dk0eNFsZE!QK$QNtyX9O%bt8*ltZ*iP`;Myc7E);WL|R-D1_tZeC3", "W=yH#_soWOMVM^&ak6L>Lo;wh{WcDRnE<+APNFE#pMh?hl%bjkwg7;0pTUaFUeMYTeWZBUfla&4Zy+(h_4uM`0z{745*iePiR+V`K=i5j5ui?W", "eu6vh+2Ip;x;MLeQpI2qdQOj0%VKf*kGr_^&iVRFH@8y2k$oN11mr)_wKrJ6usu0mM9pYfO!^Rq*i+ejaDs->H~si>>dlU^ja~Ga-^{BVZN^Ju", "M{Cr-GYLI8D}EK1cJasg-G3G<ME?tmL8D0<Yk+pEY&RwkRoZhiw_c140^J?ib_mXWnsyxPQR=me@Y)Ex@ULNmrhA7yQ&+XJ1Q(`OF^>#65Glt)", "226M1E(7LRS@1vuKj4>2wrU6T+-_|Vy4s2+!gQ$HoELT<b|0cWmVM)m2!nI*fYfo&A1S;rgTI4wX{2^2X>H>`3K_2LzW)q;F`=J|^2i26r>0HS", ";57!;K)kaB))B&kU^}fwXw(IR4Kn6dn3B=jrp2S5edElTc4KkWE=Q50&l-uGJ0?45Uc=3-Bd=?J8}Wx(N<y3sgGT$b!ydAj(rGjE)JzHtbSQ-!", "^d~jn>8cK7B&hH?9Xt47osN{v|DXn{VbVGLMau~`Y5*W0yW?U%rgB!fU+^5{h~5#gYgI~}NwLkgh#<sd(R2y`GRw3RbzT;Pp6|fZPl8kBi5Z?f", ";0wt5ZXjV{&@wd{f+3XzvzQPFnzhUbse=(5j_8*GRIDVdIT9)Kn=T0=lYx@tL|`C$CFNVw`@{-|ALYlNk0~XrucdQUat&mePibICVx@kB`;&j3", "Y80pz^g9>!k@Ol_-jZ)Qb#y5gG`~`%`ZA5zBfE2%OtC;Vb?Ju4O`p=7p+y^$D4t6I;X8K{joP9HV>8*nzu{l`QGrfzix9Xxe}+D+ycg9dDprkc", "5+g{r%$P+@UE^<Vq~PVcp-}A`rKVRUY;Dc`-i}3`yGqKPHCt9uLpCLhZyJDeX9CVg8_J`7*eSoo`11!2z<F8sfb)jopF%2%vZH#$%3Fun9QN!P", "Y)66wQ6=~Dig31Q3I)Yyb-b_=U6>!vOc|QfghwN^jMpRopc{*6u|0V|%4cPbFg=i`cajmM%#um=nmOl%S6Ewcj>g=ijpN~rf4G9oqwMXpxU(T{", "nFQg|I*3iQtZv$VG~0fJ7Yvn6TMpCQ={FUBQ1`A|07$fSrdz%B$c6xn0;eaanjDstJ%H{eE2#_K;beI%EjKWtRLK6MWQB=1^U@hQQjG>oNSHRR", "0+$lY@G<hn(LH{@)b4&0GkzjyvoS~T8s$kA`}6}dOS#<R*&fvZ-Am`DX@H(aIu2slYkW;&#s3Ah#6)6-S8=iTU3TYuui#tQLq(-GxkFc<D*ozX", "LhokP3L7iV!}#J6|Ffu3UYL=<Y*}8r8!^m4(W9i8$ZJHUhwOybCAb(Kb0jU#E$^R+8oHU2lcza^DwMlX#_go_vaXavS53zKrhmm{tx1_=_zA09", "{~8a+mn=$!;N`a2<Kz9p(MgfQg!XNLvbRw$BMHpbM89LPfs)Zynv>RjR4cO*x{xb2VNLWCi7$f%+d%qLXpR67p336yrqGAjk8gjAEn1W-?gDUa", "T>xlbjtaVye}_8YJESG_a-y~BCJQn}`c4lI)g`9a8VwvwwpUWQw%OkZ@bh<LDH8yLGZ(zg;x&9}5*;0_(T!62Sgx#=^gt$8L~cJAko<nc_XAxu", "2eI^#`*-oLg@LQCaR!P#+sQontyU<q@Tk-)gC(<=e<Psb51<%F@JC<xcjyGW@QgsDkfq9Rr{nc$d(nbr6E?B#*X;DTpu|<9-_c{UY67AkIH$p`", "4Jda_wD+dw0TIS(Y&Y;0JB12}BX)nmo%{0py}->qZrs`#e?5P*F53nO>(&1Xh`W&JB4sKBUI*v=DQW7yM6lMIB9bgc{X5qyVOeRB+j)Y@CeV2K", "yiA}U^?%GyfAL~^Vg^mk);c5jX4cn&Z>a<L!@*gslgJ)o%lI+qL(D>{mdk#V^ctdWL5a2@osfUv8KfFcWDVm<zv1WEj8NJ$Hh;l&h_dZ5F;d3M", "rB>!Ld|<&0haC`$liFhI6dvE1Al7#|^TPlrBK$da(0UNFI?N6@RAT@`-9!7f9?>}36@|9wM5;H+H|`;x$VHf$b$oSFr}D5d2&vVj0=jesT=mbt", "<ha!pgYF9p>}B55=v${$F1Jb6vYc|&Hy0>}Sgs0J;$cS4p6{$_vfgR4yl(=(;(u5#ntw}eU#A1<O4NO)cdO!(0XG52?G{_ojPAy_&h_u$k$LPc", "D%=lN|AL>T^dJc}<kr!E+n9E4OC|Ob7EhvUL8R$_aBq12<A9zut-;PG@GvK@_3iqN;KO&gBqh#5T$wZYU285L#L}V8)NkM&{0^78lLJy?qfz_Y", "eD1DNmYx5-nvppH9?_uL10U^?KqnY|o6`i07{?o%M{oQW_}xAVhLI~?t?;RJxzI;<xFV7_Ob#(ozvQfM+qLMp@_PObuQL^<?VrY<q>y$Wr5>`n", "G5{qb+Mn`vr{GK4Yy($+;SrIrc4oIv9LM7lA}>bTQVUan$R<pwNwuNpmYusDm1|EfRG2+er<{f}xpG$O)}yj2-}tnQ-5S@PSl!v{75pTHfjx50", "4mR}v-B{N@MBdGf@Jq#0B4pt=hq^SXK`e!3w!G?O&tzVL`%cc;=E&h<PqV@J-%d~A(}!u;HTLRhe*|=~jit^bK*$xwjG4FuKj2Fzz1f}X^OSuE", "7Z-*MQMZ4Bz>_7(?qiA{%ge)9sd24t3JuDBj&0hH&wMn5obL~-8j-3VVRr7kO1_$(Qc03h{sjN6HY^iUkCsFD97!VvF!H4uP#I(1W{#e3iZ?OP", "vp##j6TrKEuJr8h8F=}WSF{o64gZ24h9tRrD0Os9Y~tqgQ1)NOB2mg~v;Z8J=!{R;Ui1m4-&*b>lxZsAG*0nT7ha#pGF~jDD)|THSu>Brx=~5-", "m#62K44g&A*0WtmzG}5?RZnV{i6j{Aav@j+9yAnSz5W;sUQXUUMTbZ43BRSpbU$f?Bf7rU`C@*Wk=l0i^!IQu)LZ-fK_rfq`WYL1_*r@8T%7Fh", "2rZ7h{O}BOq*AyV0S&IM2mw$g7uSjS;f%Z0p#EV>aHk&6$bgfy^Oq}>T-|Z)RjX9Wc3eBFcp3hJ(sCyqwEhSm>-Zv<jB#?L_|L;0Tm@lYxZ-G=", "b!D{IV9K%dzpf8<hG}nOCd6^_n8<u*vPD^(gQ63RwW@+X_rrkpCD-yC{{>$_w4IuGsP$NgW)E(iI!-)4ABn;+ykF1HoPWN!ZV#VbCbHAjwf8X&", "|FJkcE0x*FgPbpbr{b@eDZ(3?;YO_fg({<B{RVxb71Z$&AD|`g114Md?*GqbQ7i#5UiIWf4nfEgmb0Dme#;ikH=BO&bm@53$M$2|uwyk2>CAos", "ygYQ$!>#-yPBd>@awuVMdm2T|(?YQzOhB8xsaA&}NGAKWH(DXy*6iB*#=;0`A9ig2qlDkXq3yA+CXa7k0p|{*`O(9N`1Wk8rQLRR_7gdUm%}a>", "BTLK6So~pd_~I{&@DYDUUKgCNdXJPtcDN30)XUSjzeU@gLA(OPmmbo!CgHZK<+7W%i?h+D{Tx?|qm$e1=6qKgK&5%|xGE>RV*2AzK6GUdFzdgw", "uQyNfudmN9hr9n7FzvqSTH@8P2s^lB120IUxPlpM!JeArl}cNv8+ZfSZP4pl>e?yGdQeU<&7EXU3A@OgPX!`T!yBGjm8KlPJRxM))!E<r@B86&", "m%EQoTUh)?{QTnoX5o_jQmn6>CpX}Bhs9r!12{4((hRk%_B)oLU4U31F7I#zX|E`He}H#32A{zj0a%m*{Rsmqy)GS-u25&m{t(NOac{Srolf2v", "OUg)OqbL(4oz-jeVkeN^9F8-L3^xA03ni~l4{9AU6I}Q@-dI>Qfh2wb!sIBLe}XyAO1$w<&4Zs;mAW}8AKHDxol;MiOD!k40PXXMsW@7N-J%nc", "4o;(buW`7qvsYJE8;?#eZ+@)jPKDcE_;Y{o`taQ1u70tF@VQ@J;BYiYp^addT+TfVRQgQBkl=)oySsrAZ{{Uk{{Wut9jdKHbL`rjj!zBno#yF6", "i~xYiQa}*DpOX2se&7=GC$>-EA|`FSHedLnzPv9y@3Fe)cul&7VqzRfoSc&F^XeC16t?s7pponfu7;Co9JccvBIKXJ6LyoyR(Pm(7s#@(k9WPj", "CGLkMI!wFZnZ64Y+JsP!pF;(wU06Rn93M?t$mK7D8v`5Z3kf|S*8*dO!=ZCwj%WNlKQVeio2+66gd{v>6H`}Y_lPwyf)lf=wryI!{|JwFE1!WA", "d;po5&)<bxtB%0PkzYP)tMU-KC7*fo&0pX@E^<}+eR(vleSh(5l@cT#$nX|xQ2YpjFr8YO1W4^7)y?C8qNCD6gOD6QyLjc`-<UEGdf@Ovu#i$D", "g>#D<hc(ckwtpFr_#5cBbmiS1Ds=WQsNB*O_&~Jr;Js$AFB~=W?}Dw>dEimWuuEr$rKXcUv)14zIlga`T`E&K??oyY)8Frc$FobSwWGI{)(NB}", "LN49j9`5gyvo8=~8VLt%dXQ*G*oWvsIs4+}Mt@JBzH0kd{0qxcmnnSZr2HsKU;ANx7JB|kjBDS=fDF<mKefNv2`Sx##ctceuS}HZNR+KvKFH;o", "-?sB73YOU>YI1xUFNP7j$Sx4Eb?&&p+J(IPHy@c49JdFKK0iA)ppwTu8>72do-g84ntBZVUU76j`x)g}7_VxlGX{d$!tkG=<0Z3`_$6M17n6WN", "--m~Xm>n&gJIG-y+n0%Cm6It=hyqqZ?#cT#5q9?OZ*OimpFuT;kby4-_uc|2Q!B8uM%F(JQWfMi^EdnxtZ8|o{e%2K@rmk99&$Ywhm-~S^oe}}", "HL(rvbkbhn<d0pqzh2AJl<b;=Jir7;;dR*i+rNPOD~Q)_?#sr*Uf-9?zQ12wZzpr;uCLW{$i=Zw|ASm_;rMUAkDk=2GSeDH_FI*a3!^3z<~d)&", "_4WGrF8>5ockppQx8n7hUFrxOIypIf4i983k6@OM6F>#_<PxOf;%^#*io2U2Ne;5oyJA{)v0wzdz^@$0dBcV0ZsCLpk58;fUeV>uVk&<Ur218I", "{8nG!YX1ro?$AIwS5MtWH=bPnp8b1{L$&bjRufoqPj7kfN{@82b3?bgE7<$Y1=u!3@Po65B0JZ#_oN^Laj=7==;-qNE>ALBoRna=<@M2=$SOc_", "ohe`+SpPg1tk(?^DqIJi@K50GG828DGJgQqv_!9v+kEi%Eq3C?IG*ekzCoMt=sx);^m25-$<sih#4%zXxb^SAtZ*VB?~CYE0rlGZv;P5z5t7*+", "47`f!X&?l%40C9LpYTuPhjM#x{tnCknntf_q~^+fO|c$L^7{RD*3#3oKu6ewd{q5DyZ#y8iwR^M4eCu)crX#M9s`#N^!VXN127}o{J;<47-7-I", "t^pGs?ut~nCptZF-BQ;$=Iq_c)BN|`4l~qCy(ZGw&_~>HTdT~PS_bRf6c|PA-m9MI24oXUKLXqQKZiE%+P5W|zDRTE(GKqCv&Y0B5y-@clij`k", "Q61froY@A8%9RXk+x0{y0ld|_dOktg9(<*VAGnt~I7l;l#cloo3sI>5{wx73qd_e6+1#8n$BoTn>f+K!8)Lh&xpP%pC*EI5rIMisZ2<662(Z!x", "AF&?t5*l`Nj*kv0vksu3;dx?g1MpZ;dmsfwdy%DJ`OJd-ojhk;!Tu9m_2v2LXQ5lDkI!`N5HX;`(sh}4Pz|@$2!uQ{hO2!_78grDMNW7L8h5Z&", "ME(fVAl;pc$7}e_&1Dn(7%#wGq-TRFAQT+JC9(q337w$t_!#H-C6J8yr5fqwzYGVDa>-H-z!MC-@AePi#O`m85h1w>RpMoRS?FivH9#OV-yKMo", "`45oTlqUUNdH2eEj-;d>d3)p}eiHCnKp+H2AQJ+@S%+*9089kZ*H<sm62K&v%Lr$F?LOd!lkZ`YPIqq-<SB%SHh+06Vhf{e9u}aVnj|>B>Q`s^", "Vf}#SLG=_`6-w1v)92H$8TC~Df;VuQDZjwQGeN2zL>3)~RK9$GejS_=c?ymPc_2=H+uDB$w2Bv?J^Ujy==tj}3q`&5Z2xUQ)*<N7hz9k@?t@tP", "<cnE?H+V13PL(xT%Z?L=LF4`~V69%Okt$y^lgmO#{vXVR6WUT1bc?tA7{A6>fX(QVEj6!1etms-E;ae!A0F?Y5}uzQgi@!|<ecFDtw+Lizu*nU", "sy{ructQRVJQ4!*+9<(*<M79~6aEE3{$M+n+HSpOb@m8xBF#6<1;N{MKLOY9ts__pW|{m-$}$cXJNS$2aI%$yU%;yWcQ)9>mfhak*SzmtdCpqB", "GFg|*dTRQ9-}meOf7B13VLE<+vg=O4<FEyaT(_nZNB974pX@#TK)I7Fku7{eeOebGRcJyF^Y|z5QJNVWk{%m6!Y4@NT)_z=Lj{stYa}QFw`Lv_", ";sX48OA&x2wIaXx!R){7_8dTOHd_$ecQz1%`pC;jRsO<P{ze~#Vtoq<K9#2bTsQ4?U~*S2+jU%)wl=^e{c>(0mrvrbK-VYB#LwR;bO#WJ6kmaf", "5@UJ%LHXtOiQb1%oJ0n`IiMGWq#T`2Hex+2&~#~A`Z8(||G!`UW%Tss5*eLOzY5zOp(Eem93?7#;?uu?TU+_YI{?+&R@E}mIX~cEumk*JWY<xD", "o3kg@j3Pl)CFS1qgXi1=uYYjSE<HZoA#A;5dSpxRu!o*sb?v^Ir<a#|i_iZr5&p14>#Py8pK%kTCJO#6QPKW!wr^lVrxZB(5vMTO=1)I!tZLQD", "%hxDP{MGymT`)a5`~y2~_*c>A!uu&R2%mw5jU>sCFX3b5#=&<+I||Z0e}g@pHK<!QsvX>WE7jurPcH$Ic_aQ58-K<y8&CK6JU`#Z4DH>ZVUk)Q", "!<0OkCrjRTavk|nvVRn@6puW4uD0&*9uT0~AOh0vmv?o~UvG|0F8n0E;!*}LzMkyR4Vs~V=*<d(u8{olQT)b9EIjPvCIctX)`++#axPI+!mqSu", "qbp<I!v;1%DvKshPTX)}Iq0)p@>?^K)qaB^`zz0s+j8kw&+vjlIvOl&TA4Zc*S$Z2!Ym)ce3q?W9___AQRScGcTYJ82MY_)#qfjKAs7@9&E??8", "*6KKPs7H3|jF^1apD-r4Wsn9;BvJsh&;6DDvt<BSXz=D<#FMDI4>O46xI%>s^3?=;%Y1AyCjpk>)7{#I3W^d}oT7*-BD6z&z>*dL!9u+E!VL@e", "#vJXR79%X*lk437ot?|fDqV*Li*4u}JG0O(Q)P6xe*_vz&!Yh$_>K;>ixsP(qjCaCzXo5J`vJc~nHw51G4G(H{4;O+k1<8Nhw|L3Xy2if8~hx1", "W6)<OY`6n26Y?xshYC_eKY_X=N1sa}B;Bjl5AEqg-a~hfB+XV~7E55gr*pjkgehWYO>80mhd)1pC<I7<7Z-FAm$hpz5!W7sJ<{4E*lQ3z?E%%V", "3@IVWEIvf~555v4+B!K#D6>NreN0}`$1F2#^~u#Qr)c`jh&8KIfJ;392r-tXs{aPg#lk(D`TP+k2(yv^TM8Mm-GYo~DbcgY8=PN!JbfY?j2s`q", "SRsaa_H*ope}r<sC-G&ojO7304s3PfOJtUj?jz<2GbR8>3wA$@^yHbN!6<Iw^U8dP0a||rn|*@B0wFu+6#PgOj}*5pJ=hu8w$#uptiS!?3Cdp7", "?^zrt;<7g$9BQYGY3LvvUK{=preWbCwOzPj44;m=bFSv5y-w2dZ$w;1Qk5(9LVyH7Kkzwd6$LEcM;y8VVS!FxT%<GnixuKYLJg2%hIy=21gyhj", "i)CW|Pw=0Cl-#qV+2p_@nFXQ$#TWMnjS=<zK5N%$NoaqIe}ecGC(rSLe}e_mSwR!R^~#scbm6_NGtd#(I1pT^tAn6LOVlRUzix;tQNQ6Ed%5Lg", "enWtSCFJP$8%fI~sG1)g!qjYZ%F62W!a>{$#Taa#kubQQtz8_DMH?9E>W(1@YuEThm<-RMfTyoR?1^vicvtW@eS@yc%)h&pCccls@Qi}ldjJSf", "|3x2Dp%KT4K$GxKWE4|Cdprwt*$;TEwSR*xaxl@#KUjQa{30>13r!x$7@O1onLqk}B-}#qS3c5DYE%40WavoW9?o3+yVbYR{b%rs1S9bc3OOc7", ";VJGyBm_>MB5Gib8xlpkQln26Xnz1H+Yy=oX~!fvNr6~0xc%q$t{i8z2Hsj-CkGn-DO`!tWoW18+1>85NIWGm;M&u6?wtjLC^R)RvT68HWrPu&", "i~xh;I)VoN+6u=hQ0MLt6F-ZnOb^ZgAwi}F2@tlykGUd<(iuO3`%C;}hwuW9NSBPw{s|oZ9#@drr7=(`wdr1HwYsTfD&O2c%_MW9?IlPyzO8*B", "b%>DU{L1-_1jLWe`H}08VTZ|`Ag~*rI#!FY2qjvTFh3B|rzF@pWRs@p1!)!snd&%Xkk9Hf8<MOcwj*eZqP@ZWHU9!@e4bmn07qnfMS4|#cvqfQ", "yQfJVB7yELPrN($|4^UI5J8uTwUWs|F;eoAFX@O&gJWmHll*7VAK^a?^aj#Gh^U?w-4dE9zXA8k<9NRKEV~KO(;B3^KSD4j31upWyetoYRX-aB", "*Vp_OdFJ9JfxZ70Vmsg9Agj2&B1}=TF$HXd0vNE=gj}P8y_^zURB)A>A1$*wdI{6?#FA~WbNxpFNdfteTvQ+&kcvSi4?cGaz5~O<gcFDY)Ns!)", "^Bk7K$xcXuQlacadYUrjpsESI*^NefoY&xAN%uCCGHh&n5I-rd-`8*X8$DXK@*jqIPoX0xya3p;#rzSMNqr`41fn365PpW9kvch$1Hu##;Pqsy", "J%~f+zYuX&Au>ei>Xb@Tt6{_Y!R1Pvv(I@$BkttK{(W|&U%|-o7zY4Io8ef25AcdiXpe^Smausd|B85NKv+J85Aa1RH#&cT68ZpVt8E|&9^6Ct", "f=;T?Psp^;!?~TH+MO?s{UCb~oe}&3Zht1gpK+$$;!@2F%RdbEr@5LT8D@o2qNu-vjg%~hrGE&G@F%_-586b@q7MoM3_Le{)<9X|73iU6$hWe7", "LHs3+;vG@|!Tggo8KBmM`&0pW8ndgzSHK0$0`A`efP?jbIylgNb;s~?W<Vf|J)l78{sK;s;loBuBbvzhL@<l|f)alqKq0#S{Q?A%!b{UkY~kKQ", "U^s^${}XJQ3$dJ^Y<uuY*gpB|vDK@{P06~I)p`OJS;&vzb^}||7B@7BLKurnXyek<F>;$IevOBlIa(jaI$rtd+a9<Y(gcE{LMyOC4NaAAsL3{R", "$07JuU{Ki-)%pAvBE04dOPL9l_3+-c6?y1IR;my5r<mp%>gdJZOfvH7<pU(8Beu50fZ1R-W|5FWHIcLYU#QHTcuF)+ei+RT<0}7y7R$ZA^v+o;", "hyijd5Z$pA)7-N7I6V~Elv7Z#?5mqH1agp9m7SCOZjuWm(R^j(gSKg-Gy#b?dNpYYc+;yK{1X{st7wBX2!L9eSL2^NXbk?u;;L2}z-_CKcl=W6", "JbndtRg8+?qzzV>_$j|Z>+fETDm0WGI}Z~4PSnaL8uRet!|^-FtmOf@uGE*4m~5sAY^lz**Vg{43Icx>Ca$meg&tHzOWsrj2cmA0Fyb=~g4jjn", "nLg5gGkl4%av%&!e2@x7GZhdBc2}r@568Inm5@+OgvNQL(J>WSc{47%JEJwpUckRRb%~MiM?tb5c+DW|xEZsi+@_J36Oh9o)F8!4EGdbXY_3H7", "pGXMdzdks<^yBUtTShTQUU<H}UEQR|dvLA%_*eycO{4*3&fWyz98cp0d8X8iIcB=oHMRc~NV^FZpL7Q7AGwZo9FBhhFhT}fbT&mTBCL;VH*`fg", "=7&clWB9APn}J_C070#pzqpYCOT~i#PK)Gi;M;WE<G>Q{ZfL2fH$^UzlyeQrDd?owqWSy#Pbh!l^I7~1Vkkm+pM|9Vi!w8OJE+Kxzdt)WXM(!C", "9GCcsn9-yx+xYO~_7ndIDr1nOgC*bQslu8xg18$IkPi>9YUFxz77ZatB(2JTDWXkbf(}U`f-g0naclIKFDX5PX)C{4g<Px<cqVK^RsIR+j#yQr", "B(7EG=g(TvTXG&U?(XA!5bxv8e-!h;e-3ick9SG-KZ?>emmC)P*2|Tlir*+^@q%Q<f3uF?2n;+n&gcYxs)V^w^fR;T2+MN$0((zRuF3BD5jg&>", "eQ}EhTdwIU)9@57x+(aP;6QcZ{1_{nkbjJmb|<jP;J>Cw12Hf!@J9a=rxN}X3Dfk7pg3a5I~@4C=1FX}kt%;9vdH;VHI_GffdzNa@KS$+C5S*z", "eG>&a;$4X1pNNdZ8?9PZa}0+Yg$#Ef`LSsCNnTM!=W>1r^n3_7HNYs6uYZL0o2ZaK<n~961_k2j7zj%Au6lW$H3I`f<>O@!6Q97J5Wk8}gi#3~", "B0o2re~Tn+m@bV`_;V|g^`iH0WE-}5uOUeA_I%+pmK%zufj^7_-rwMCzcwU|3%lzlmyhH?IMizqVg3#Z!Wqp{Yk`wL_!QqjC_llBvcb%9QYCCZ", "=uf^DBs~O!s?j+obzZ26(B&#S0<2&}c-DyO3P=PXqoj%cntvF!R4$2tdG-#A_$U|I3aa`m78<qkU)VPJ7`(3>rA0{QtxMq7h71ZsOYuBrEO|JN", "j5JM>!*8<BYLZlD-K%T{sGP(DF}B$c@>SXVu*j4lzzJ~MYeTIOt!ZTa@bi`N$GiC@S<fc#KLa3qT0@CvBrZWZXbl_uhr4!x5Q);{@0Tdx9Krk<", "AZpIL`~q}A3Ls<=c!E;oK#9x3)hI8gKP7umrtbU4{}r6%oa@3+2!*fp{D_B2g(Nqm)C954TGAz#XZWGxm4*BqE~4m3_D6^$0voDW%oaMZiW6rg", "LWH1I@*`-@UO#~g{8#=FBOq*x83rEuXYdl883O~sOJov-6ff$?x48}cQqn7VK7SG+!wfO^&ZAMr>r^R+ou9G@`y8o-P7b|Y<cFg`(1bGByHc2m", "5G7mO08~m<pNy&gx#9-naRF}>z)RT@)9L(YBmySuQC#&k=8J1XtN0n}GNcR8DPmJS&)}!_r6$4J8KQ>}Y5Z{nuo|+01QeJmB~1ppMU-5iI1v~@", "tt?`0+l^!RE`K4AzZ8K)@*e6zKa8OI4?KrTlA=E02^tPr%qkc`s#=_fsCtBj1Oic=?K|qP-$O5#=5ZWv*s+RRHsLww%S~ab0ER1ruzFs8JAt&P", "4fk+&6s`3B@LvHelJ)!#B%s<a0|;kDlzTbl<4Vt><kWn*6B$<B;bTBK6y#1vv0o-77uDPNp}6&sS0jR}t8Xney~$V6If8jBz}UI`YLSP>r3{P=", "M(iUS4MArtxP2e&*|Km7KY$2h0Cpqm1IKgO$;1+~60raY1y+#go11`*n!dHyeAx`Fa~nq>+}RZ)dgY)U{h-N-jJ|#IYNZd)637;oEF3HFGvasS", "Nl=odgaSco=-r9aKqRy-#y>7+l)xfTfXdLU2HL4+%_zEo^T$fC)%@@54Rg%?$gSA4h=TO*ffxY*^$-g2xxQ=w$x{J%KwsQwmyzq$d|B^@$S*D<", "VrnJzI=7ebz7_|_4Ts>0*)Dn9`ByC4-t!=E6fA9$1`Eho12J<<@67yx&_wl(5RcpYT;R_Bipj2?rJ0_caW9B;=n!XRg?878UIDQMpthPv&v=Lw", "th}~95&FuML{d26Kf$7=plFY4$`}`^B;`~Hucz^!_aMJnvPak~cK~&7JTuFlx>)&UGt88Dl$F2P{uupb4h75cxU=<@kcKH-Ui&Y5#JG>&pBUeF", "E6&Mv;aJts$bA%L53|MIL{y(0KN~|=SRx5)0tKVup1bl?lU|yEl|`DgAh`3u(6^VuG+C|}!FQH(497N=WE+#1f73l=k5R?ia|ba$h2QS@7b{t2", "JLLZ6ti8_oMK3yV7w|W43!SiBg8k+N=Ou5yup|4zF+w#3#y@vXa8CLFz>j^dSdZ~*Kag8E?zv<f9K_N`L0ZjcSLLPS%0byaYH*yhm>Uj4a77Lu", "(;fr{XkiUP!K}xrF6flx!+#|HM$~<+!`Xv6Kk4GUU*#OLrf7&(Ck^mlKQ?0Vl<0-|h)|%G^YiE7x00VmR5P%|h}rtiT_o)*?ZV<=eZsl&Kz`3a", "-+r4T@DX~*Lpp$JV>MV_M=2VCMr7IP%a)FMLS~xoMPYfQ^f0gt&aBThTVH3iu`vohS%^t%ui^#r?WYGT35EP0GeqYIM@o}037lk~KU@KFg?^g1", "Rkayk^^{m=$MlP<5+b_|`gm6hpM<f3c86y}pTDp3knSj);~6P;oS=<=;`S+jv+;Uros(th|HYo4^n<I_|N5>f00001", }} local function _tL(_tM, _tN, _tO, _tP) local _tQ =Inflate.open(_tM) assert(buffer.len(_tQ) ==_tN *_tO *_tP) local _tR =if _tP ==1 then buffer.readi8 else buffer.readi16 local _tS =table.create(_tN) local _tT =0 for _tU =1, _tN do local _tV =table.create(_tO) for _tW =1, _tO do _tV[_tW] =_tR(_tQ, _tT) _tT+=_tP
end _tS[_tU] =_tV
end return _tS
end local portalWobble ={speed =21.833, edge =_tL({size =9216, stored =6035, lines ={"oOha?#@E+P^lCoW5wu~9M4cN%??f_<qIaXw8jK+Xy%G|Pf+P_QMCg~`j3C|bA})wT<~oSF_q+G3|GbjDv+wV{x$b8__OhPmto5F=NSXGvrS&PP", "^(VZMm6V#Kl0}k&uDuh>Zl86hwfdFRj4`2pu8DOoTzZ|>O+D!^L?qYH$#zRJ&E&Z$IVH&8>7$$^mL#<$S$CWlu2$$z+EJpM6>1w%wI!=9J!(db", "bp4}k_0TT7)qhxe$*&r_$u?)Xw4_BN(mIw@0LZ#RWV0g~{giB}m3~Tcaf5Pe&&n=c%63e0pD0;s$7w*xePfDD=cl=1FSa1`sruQ~+FsEP9cY_Q", "8I`K7Hnz1@9UQjS=-*X_f2BPZ6qrb;rA?XQ&y@_jl&rpG9Is>_QgRcK?2zSRO0vzC8BEI-%8IkWLtOnWlE2zD9>4G~`sx!W+N}KB=y!|-o{RdA", "x<i`9(Z8e}j+y#7TiSut(0gjTrD(}&Crz2HAN_{yFy<iX40WSYt{o`b_JDPR{GR;fM=O`ww)`aO-*Wd#R3vJ<W=Tr&;2K+5S5k)YQaj43lx5Eh", "-lgQ%8Jug^@mu-Jzq~5Sy^^t<8?@l{`^KF=rls_EE#x<rx`&Rb8A$zuQ{)pb(jk_KV@Ntj@5d>A;40X~q4L(pB$Fb1BYj^6vUkegKFYRUE=m1x", "dAwD~IXKUi_yzI66xTbuiyvCSeJ$#4R$$4jUCU`jClAEFJf8nK7xE{T!r(WbFzNVDJ1yA^SzHTbb2!T_m-QAJ3cK)5n}g(*dS>An%MKlU9<sv<", "qY?YqYl8HjN`;86Qd~CpUHx;)TStO_VZ)7e8?SzaFd@?L9%Bf&Nn%2QGqC9)#LRai9eGgS0~06aoaF!ak97Ep_(j#OYd#2Jg0(fK*tgP_R>;CC", ">c>ago4oEkZRsyFD8Z^`mBok1`6p8G!{=-mTymYgpv#edCEFYI_ngZ)jPNGOv&?ak%Pjsq;ISEXs=odO-7)Jw8FcHVtU{R2qY;LU%+?%qF;}i3", "0KHh7a}&bG=prdg!zt-~_+Bz){=>Fj4bFI<*|#ORo)yS$#wV0{vHUkk>0W4)d;jt$s81jMGx2Zja2V&q*f`aWHpC2nY`}l%+Qd$lA^vzMRt@fa", "!Rf&teuRE-iZW*6KKLWQVEyBmy5eVj`qDPJb?k<Wb4Cgv_b}D(f)e@~g~ChM38FB%jKFOy_z6iXc|2a9!tht9WC8s?Uw;#pBE~}LJ&Ib8qrT7^", "`tQd?NrpBQom1F;t%bCEL8(xE8`1%cz9%(*!oA=sDRD|D!P?W$Dw$}oEA_#1>M3M2cN_+?@I$}gLF}OR`|?(82-tWS`-WsspJPBb#q48lE%58E", "i&YULgGKebQ&OYGJ|xue8S%O&ig}a!KKYX!iou3PiLkH_*h=(^swkdPNE@ueog-;8L=o4C5w<ArW<cKPl3GR5e-SDR9tx7-Pn$yBw0HsP_e-&Z", "Ijj-u!>_js{P275=hHrk_pqmoA3#2lVBgUGEc8X+$L_BVaX_oLj2p}*36i@nJ$axyIuWZ;T<fPny4S$6RIxmmVDHtxc06|M)V%wa1$1H83j@$*", "%O9erM78aSXZCW#v=G9Asj~y6=B&KK_yUm>&YmwOgL*zq`Ev?L5+u1OZ1H~Ob@w9b5h>14*Brn2+xtP*xD<Yamfqt{yyVCK@`se%c@XYM=PYEK", "S{c+m-T04G=KfUuciR{LJ@E7<b47a?=?8Fwkec(#ZDLDxfF$-9eW35<g7<_P*m7pTj>FVCM(`+gIx}M8u7(A?>XtJ{_KKZ+WFFEFOK3)i#jPzR", "U>1<HwB@cVZXmXXX6}N<6GwXPJbaw-txqDaMBp_kz!knl+u&)_+;%)YSaQYboA{4EQ^T0aP5;9d@<;J-BGd!<gB7?P*0UBPqZ6de25Ni*QIV>z", "?3DA0x+r2O$~_*Ef)#{Ditdrs2dr?mI|u7t6Z$X*Q^Fq|C|bqqfXRMXVkG{r!=A=}5Fzkrap~oWVuv{#>%#(Fl?!!Xtp5mmZf2(vvbl)4cRs4j", "ow^NbogI>R+TSCk_8p;O-8?sVgb%(CD#^n?%ZAw_kol}&yQ5q42=9qi<dli(FFbq2*a6F6SkI7r&0r#8_BqCRixN2E!9^TGY3pN-J3UyAJsT0h", "%R-<(IysZjB4Nsn44pIMWN~Nrbjp<uUZhRFso&2T{1U`OWDJk6_#Gf)&0oZobRS8W5MwB2n$ewmFt@N;&4XvZP(46dn?hAR14Dr7YW6)wc{O!$", "$r6m0!bEm&uN-RSaJ7byABpKcQ{q6PT<%VpLOmWqd{1?~nX+R^Q!VEF^)pn#+S3zEO}#dBW@{OgD$TE$V(i7Uk#AvanFeH;DTb!@7n{;-P$z3t", "{bW_Sc!x6iH!Vq>TvNY`Yee?sK5b%Z1`?9Em$qU)pwo>}AD;|%_={@-fR8=_13f9~d--S5$XjEAaY6ITPj4I;s*6`mwYe;^kvO9$pc`3Gb-@EO", "9QFAbLIz1p)rXD|=1qB-0U!BqzKN-JAL}r?GsVyTh_e_o(x^p*DDTu-f`z$v3SuIp)Ee`{Lz&G`Q)cojr6Nt2UPJW^zJ?I|Q$azbAYxieK}_?L", "*EFLdzvy&TUc#u$Hv2dQFE~Y4q^jU%>@(FUuntYVb@^&KfR5W5bkr`z7QgWm@8+#O1K4l|nQ?yemeDCGfU89Zmr?a?ExB+OM&R#^_d7;=%ULt6", "tW!Wn8#l*qqXi$2T|(B;;Kq}Qgt>}SP>+ogxL{xOnGayKY*ssP@ITXr?8qy3hzF~N`;McFk$aqR+JpW0_53m7GEzvWk)SlM>EMz=)zPRYnYpcC", "3WTuiV7VH2W9!R|Vod7r+p`5_5YIiuo>4dPh8^^$mvfWriko1RT&O9(;H9&Z6_TOu4}ve%9{Y`Kd6LrcXKZE!&F_ZZe65$6tOYx3lTok!R<jmk", "QHIJc%O%ZqTni;^CL;TkVGvO*#LAjVf%8j1nx<+Qb8gLVi7-6Qi!Ttp^=0lCyvcjgIkM&_$(mMZQqeD_sWRlw)HOU!Biw35xf`g|Y~nocgVk05", "M_~mIj7f7SjeuX@@pq!lZN@GB{-Nj8xLzLx{hameKTfW@lGY!F7op|_2mYwzsNDw;o%}kbX+b|-JKdw^?p56I%*Da#TzPI(?2~+crM?B2ST8*V", "X@*|0J-dh}W)-ts;qKpAdOS({!^UqN${p9RVI|9!FYGyPzDZ}tIlkf-AYc80_hZK2JQr6JnGgQrePF%UJ7|S)2>l}K4+q)Ilb^%(&NuyVA_+}Y", "g{qucu4kUW98TIA=w_!*k9)pFH72e;%hw}x{l2FS9A+uXQ|s8+ow;)n&LmbAweJvWpMtd+eL!G!3l#DgIoh@j?*?V%FnamGF{2rz^~=2HjUuoG", "@a6o7tXdthL3;$t!M%>gWz=w-;LJ0HpLnq{8CV;cTqAFa_8(c*`twG0*Rgsq;L1A!x^NJOc>}`-?PpLw+hXiwg}3!V+`!*>Eg4f*M!r%f+cFl9", "THoj;h=6oFk8OavW@=t}ON$eoL<;9{>&I0=s_jl%9EzJW^6!B!;B2ShERETlnj1dMcCC&U=93`g;1aCm4%};DI-ERM-Mk)iGy1heESP}ZWoeA2", "=H;12USxTM6?h8wLtfgv3ifSAm%JHzKsk!$A2m!Ia%E<7obx(J1WOQ{>YAV|QI*OKomgDH9U`ipBM(S^xH2*`Ms?xpmaI2AB!ou3ushE%+^h`e", "7_=2aJ4Da^E_d;!eOlPK0qm$9=Hye&2>qOE-&DL`@k1L8fJ_RmCYA;zBLY!Ie#77CQbz1cY0{C{*(exzYgdl-&)B&g@NkjA+g8I1TWERtocfVG", "QYAhoTiN0tPd^nwSHYbOHp}40HEd;<o2?Zvd6hQ6V+%tp4Ft1^T;+$wXU496hmTJL`0@Ky1xg)sdsWoku_`d{I(69BLdUryHWjisCiNcLYUY1W", ")Pp-+KV+nCiGEx$ml#ild^@&@ab)INm?dXDY!wjF<LlpwMMU!b2TOild;1m=o0|9B!n9e<s9)n|!!a*eUEtu~bgIu{29us5MB1&Z?nu{g5AFul", "mWaNhN9(B37!yE5(leY{Mn5spT)D34#(VE)@<G`}zBp#e&3>;EQG@2(EYh_MWg@#aoQ=}!eyf~wBY|xPe6>*-dtH$zv$&ghY?y81F5H6qDkG;a", "_z4CrCexYe8TU)8asIFm$9-u~65!;Gar1|YYs89&K;tqC;!FFKNuEw1498OrDa^|@^<>=hz4d!aUI*TG*SoJTmE)_%G`uGyGd9c@kXo~kB%87c", "^<6IJ&%k;Pi7mCsT7TP64_vg(oSFB5F=7So{H(p4(k<6&t|YzUY`}OjtWkn5ySFT>+9z=y;v@)hJXOr_5`FLyGSe5AC*L^IW#4H5JZ@)^+yOsl", "@l#CfD?AMR%Pj;P2<tHOSO}n0O&j=@@KI%pZxw)z4QKv3-F8@Z1M8*Zx6L@8rGvlhoKEqVq7Q?s+K9W)F<owTM;^@v``xmRhCNsyzl>fOWTL@O", "3K+NC(xdBU+@S<?f7dGcOg2SF)YsFy#ae3BA~oi%wm^Iv%@j!+rdijbUdDK9x(w{%v-q8OhEMbvxPPk6FT}iP=S{M|)#0;#iP^3ae_WT1gJs5(", "47SXoD(jS^8_!@PN(j#!{*i*IJYt9<d}6;y!OI>P^IQ?RnOm_oeMoK?|IHED9CjX<*JS#AZ_`JgDYf3%XELbSAg~(R_07$5U4-#j#g2VLFJwWN", "^itmyLLCZi8)lBQe6W+R8L$x%h@r$5uwFrTMNoAt{gfjEil6)t-SQRqM>!BZZwNY`-=Cm1MUIua#^ro&YqT&TXF#*QB=gk@`+TXkaaS{fi|}#P", "hU84wY=bh+(<w{f1pms5mF^HRop_q}&WxVCs;_fi@H~W9c53{>isXfu$*QJ~ms|`(o`|wNR{A}w9Yb6UH}O+H>^-xcfiq$6QK=2hUwZ)mca4QQ", "YPs$DYQN<$tN6m~0lxVXYz)%s?`NVLXB#wd3yjs--_4_FDaYZ5x+?3m*3b20qfmJZF{}6rdPiV2toWY97ipa*{mE?X6^Ehfv>|`FzU+42x-Z!4", "?T#dl9J-t=Fz-z4mx-ZnD(vCt|2PKR0h}HcZY6e}_kj+C${)4;D9@MO`66K=c8V!r4g3WVPvgeUV7;#o9<~Pm=fBP&$nmo-tY=~byC)Xw>DxEl", "H9QRB36y2o-`J}zFVyj7?i=d4D`AYi=_mz=!kVsZ>UcBxj<9$_8-<7nTV07ay>VtKzhKE^%8yrK4<RE2>D`d}qvs}43fb&T0S;EelMl${D{Hxn", "0@8fD??CsScKxD;e*$=|fNk?fyV^DD&VBsK4ax>;qGdqvU2tH&c8V_I!M;=odQ|b=1s32@eX!$x({x!rQh(zA6a;D4*SqG==p=}UpYK7NWt%VI", "qk+TD9eb5-Y!tKc*`ox$%mpzZ;YB8_mQ-$&`98GG^GYhUde>I2v{z2(9cU72!?Gzxkmb*m=#?=fUzk^V_2uV`_ulp1dIOQVM!X$(q>d$CqnPgS", "nx9G3$-1U)$*=zlP{?vFUP%^swzY!F4m`1sQEUozuvYEN;T;lk7clD%HNhbX&m1h3v0gWeP5n8&0A%zxU?=r`J4~883$9*-lN{QZ|7oq=>}}k^", "=2da;4m*%;i-WIgpmH@qa>x}xdT7?KeBQrvFTD?1`o;K-woeeHu21_J?8X`U12#8<TTuY*^M#+m<<7ak1#pozYjB?4)$nV8j%;|>9I)$K<JJ!y", "mK^-~qb?3wR2<#L{xFN~v|U@S7q*J)X8i8HuHC1r7KYv~`(-Kx%jXB}7IJtcY(Sh|BR9K56w-O)D7o>+K(>6?XM-^fdb4#}Gwgyo8B4vyxC?EM", "b>=qDTa2yI{KE=V+e=qSvCujii?2qPY*oL5TG>n6x^gfu@wsAmJ(qq?eQqsn?%p2ssr{Y;6iWtz>3>9ZQXj$#Z^QRpG5$FNO58nrt>SH1eS=%D", "GC!IQK3EmkS8G|x{E4H$lDgO#?{FWP$x&`)D5`fndp-$NtTq2H^orVM0`fzFJNq99*94XV8Fp;@YkT(zOJA5r%@J$Ml{Fcuj6~HYZ=xFHq9So<", "#IDE_W5FrY$B}G=HFVTcI$_OoJ=9ErUKYG{<a)MiXa78dBnsR9cm}2nYs3*<>g^kmFECYApcJBo7Pzq{gUX3Qn&9JUl1#L1mQb=ePO|sO_j<@S", "atr7NLUfdE6XQ#_*iGb%yK5O}x?ru_13gU_T7&OLgj}8)gF@E3H^1>-e+}RIksjc*@i#JfYAl4AR|M$e`68lkWvQvgRzB^QE`8v^G@&l4bM;);", ";cm_nY~W>=HyrCT3pLzg>zKAUwWa&)a#q}^b9@2C9c=5GKlT9kf=b<Ycc5tVNM>E}SIu<fF|XB|dpv`W0i1Uwu~DKoc;Sp;Q(LTbUs)@(3mP}N", "!=Hv-N{HKeB5|hsJ)jzlY|gh)G1ySOOAh@U47BjBZjoK!&?+goqM9rcXkqmQmQmLY$#T2>&v9H6n%Po}{BzJF1vAr=ob1hetZSc_)w`>Y!fRLB", "8@xb$FBH~F3;*K0#Rhh~F-`+owR&H!Ji{7x|HY#g8oN6I_z{M-n_}y<V1tHH`6V8Ipi;yW$(XsCo?KYl78I*`6sE!Ci#RT>&w$pC8*y?3ya>Lu", "^Iz$I{p<LTe>DC@kJ>++v-&6YUHxzUv|k1OhQhX>Cb!&Uc~0!TYfS|zoZ7xPB24!-Pn9h%H;>#1ts7InluffUAReE22SItOF{WO<$mE9Gf|X#L", "NE-Dl0HyBPDOvu<^hSyA69yYc^T3}iVpTE;qO7rGR_-{5ZApBlrd*pcief2%pr)dkGGx<vIU~)<i3?SaPeeA)pL=)?I{`nqO@+Jdls3lb^SKE0", "d+qRY$SG_F6}!vR!_L~12&+I<-vozO)dZc83Vp%v?I6rGmEGk-a`^%A7vQU~M~e5kP*)7exDG)7mOGT{KUf|taTSU`=ER+D=Xm>xnEqHVHNpGO", "@2E@9^B-WPQ!|7T3`4wiqhEL0ZIKFOr7t7jCJCH|yX9ehc#Jl9;+{6J-(6cdC7r8in@V@V!Go-cu5k$W9e_N)8fQ4$qojAXHTk0`W@$5A=q07i", "Wq>{`86&Y9`r)ZQUG9F@GiYUnL{}Zx*($7A1Fp!5r6BIu5_qLs<GaIL#l-jKtvc_pkUMy!LTc^jAgvT`tgN(5BZb!BZd>V@m@PV0Ytoh51$LFx", "J?uyLJ@(y>+JRkzxi=?+iHp<s_o(UT^%(sK(md|&fi|3n^_i>Vk(>NwnwM34$GtFp{*Re#BbuPb%tpJ2a8WZNhnkfRNY%7v>l0IbzkvS@f8d|Y", "tMfPL;{B!i4SuqW<sY@b_wV6<d4>3&6#Np_$)6q$p(VL?ZfT6BW-*!izHga^(>Kgw3+c2?{?Q}%oWAB1S2B&3)!m_n(Vzca52Wy|>wAyBSoWP?", "SJwrZI2QlA<>z(AfKQA%dg0mew8+yH*!cIS7`LYkhGiJTs~kR<P?$<<@)0NV8&H)k`3DUU{CMEI>fiid*n)8wkID+a^iogp1s(({u59o+gFy|q", "Qf?otNrCUlBmD3&ZF68UL9C8IjjOCS<r)uN^KZ8BUAAE3|L6FRUtGciFO=>d)&?2SyHM*T=En8ed)$p|5@2%L+dpdIivyI+yl(I|ShWBwQe6M$", "T=^lPo2D1EnMpGWE7^JJDmr8<zx~D0Cp_E3wcT60wAW(V^L4qB$OUc`Cf~rW00;iY", }}, 12, 384, 2), angle =_tL({size =4928, stored =3359, lines ={"lG#}8O_j#n?Lvj@#j$MNHpwj@4?Q+RaOC}x;rWEbJkJ=MQkyhNuWP%rp8E;{WC;LBp3!px$%vSr0d8KG=egtw^=fn6*PGSihUTv?ZmQGL9S<s+", "DpPXHtBa<N8l;u02rQA4S>{`P7Dbj(P19%EMD4nY=Qx&Gbyi(%sC4p8FLEs786_K*citN=21TPit$&bz_B`VPaLypTBi2$;mStz5E!3E#!;w{I", "f;jUBE*hyaHPE7nqVr26QQu7<BD$(V;nL4IBvwfFPBe>7*+=*?8%bq0BC?TM$`h7(g&2U5%QVy9xJyNF+!Zy30!yj6JH|8Hwi43by8B?Q80d$D", "8*444W2ko8n!-LD5*ezx#PD9>Rm0)}&s}A#8ELlLMd<z?!)@eQ%Xox3gf1TYb&Cv}mO*;3caXRRI)=}E?X`j2zM&a&7DXf%6$+ucZu)`v9O?tu", "qCx_R|L0ut@K_@%`q0(^{r{ic{=fVEu^YST{Ya3ge0=fKOBnR{yx*^@-*>nD`+2<IuP-<DneBR4x11PuynM@hgScVa`u(`NHB6Ysh?iCPdHOrE", "<?eYNx0`P1Z84lhR8`YHp+Ql_>7vpxdn1i_stLbyDpL+36WY4zn(_|c%8IIsz|u@O4BZ?$DcM<P#L_0Z)SSa}=tzvc<(6@{oPGk(Vrc!>I^uN*", "2}KZYiQ5vXt4Tcb#W>-Pg;f(30}MEms`H3HD>qE=(o~vBYOinznt|a;f;8Zg`kPQ|*DwM>su-PI8^yf<2<U8pE2fb`aF|*gRU;@UzR>{e2dt!_", "nL3aVDaNSkBqacDzzcm#gcPqrq`iOwOG+nC!zL)QC<ubCg!s_51dv?R4Nn<C!G}YIpyxyWL#QVKDyj<G^#Pj8-eWzU^}qCT`G4mM{bBpthTx6x", "nBz>nT7S$6wUJy0<^A5T?)ksZ`2TPBz2E!phZu0umhXP{TDH5Dagk_Ea?Selww*#Ycrv-XvT!99KJ6ND;TYH-*A`WxmL-)Fl1|Z`B1s<l|8=n=", "u^5-rWowVraN1TnGIO~9a)yTn*>Gl{EZuHBRjh*x_7x2b({OWsY(-PDAGQx}fuxwmO{QTVhq#`NM(p9;)+bqMuKD8WO{F83(4#2An__kJ;&RIu", "qr5JnYq2Nk=-l#WT}T|uNv8_X=^?x1K}VKFTZ~|sENbfgIaIQMB9r0)fYBN+8oL!o(V>Mz>kZg&=z{{A%5`jjs+zfEn(N4t<WddRnP|;H8cK1e", "Y}yIl5L-~SqKk|MO2`6aq}+pDV1RB3&RsU53Nen<bPAG)fYrze_A^1IVh7*~iUAuq5Nk(Dcp!eJ{Pcrc_-FU{eSD2>c2;F>OJ47*(|AjP*Z+Tx", ">iGS?e($&2Z~O813TVvVI(>5ND0bAIzfOgY1--q#)#^pzd%th%1Q_Q%{HiFlFWC9;$_bpus*y2dNr4T}8jgk2xs=Ze68%39gSIZBQW~C0cAxF#", "=a1fYd4cl=_iku$=a?K$MN9#p_MUBQMSHFur-!G+wC5L-c6E`b8#-wUJFwufR-7r?J-e8d(x+vBd(O#BakT9->x;ZkyY0A#&1^f;saU)qBIvz(", "rmN4}*H8<u(_F?lLk%*8Pn_bA9T?tU4hI6D*+@;&dg}TJ7%>Jhtejs|XsZflAE_4C>UM;t?d`?vP|`eV5utMhMXQ0e1?Fu9n@lhnJ$ZP&3U3YK", "3es}W$N?(?r2Gy%F-b-0pq4L|aW4X6N4Arm)G|fDs>_1I)wAlVnT*iV;W#VC7Q5@V{zaX*f4o08f$#VKTaUY3TckBAm%$p`88F3DALIVL+~1kL", "ow~l>DK_E3%aC!#d)*@|Z5z&_bWfbQUOo|cy?Vc1kf8AFew|Q)OsTLrU1h~^CCifUSu`rhNKG`T=HZmnEjCZ*=`r=pTadB!$==PoOO`gcYFc1x", "Yo^z4<~e;n@K-US54in#2#K0tK>P=vnVx#=jK{5;EXrKP3<bxSZ$2v8Yz?Ni+S68-t$5sgmRQif(x*7&e*UIN*AtF&3eEZ@+Dqq!W)`E0M#D@S", "niMad$pINBy<ey5k*OKbgE+I)qlwv>udmC+guH=)7mO(x$|<>1+cU4OPcCaqe!X6AjA~-_9MT7&3J)VFS>i}eH=P1b`u)DS1asbnyrT~P5-S2h", "vB;HZib>J~v3|ck<UxB-ZaJm|Mhd?G$$ScUM%77L*D-9yX++WGfX!KkjrcWw+l_D}ruO~cecjzZjUj0Kv7c6v+5G>98Hj^Pr*W%S!>MGBN^rwj", "dq^y*-2a&aQJH-d($h=0PMXLp3YAYB7;dXNpC7i%+e5;LGu`2h-8Z{ymShyDMJ5piem-sL{<Lv2ofdC&FPl10q^zD_t<MndeDcoiVBzWW{(kRn", "xY9M^e?FfN27z*Z_07q&UfF2o?%`HkLWj?n_=U`w(q2EbJKH)2b*6W1NbUJNeqZ~=rK6WU#xW$;9n0BSGi!Es6)SCy+t%Z!k17Kn;MEerqX?*J", "RHFp6)NTdUiVhUnVc=14NgQBI@EjSV!SJMb(AhB^)(eV7CuynG<>$b3V=Gtff+C}=*rH^Y;gCUQQJOi}bz>Bb>r&P8z~g~BsB(by!~$T+n7U=Y", "1wM+4FL;&t!U-gHk%G<)|6)!gR8%D5U^h)vmsuiy(o~RY>6W)ZIrs-q@&9%&K0m|Z6IAL)xuW@%H#@KY1aMpnuwxWO!TQdRm%58eZcW=zi+=BP", "L3|3kbtET}1K1Xh2R$n)I%y}va&O$fN6(L`V9PHjJaqqeffkZqD!PzlJU(Jc-#;YSlw~=8{ln(xhm6MKj-=5sccBF3%luqEQ-kyRHi`+OJn!DW", "Q)T2_J7uN@R#TW>T!-uch>YEtngkhp4qf_#Shz1I)TygscI~X$;nH&UlL%Y_mqt`IffQSli2C-E?lWhF43?{>-$BM|%Bi6ZwZSlY7UhqqVri&&", "55Sa^y1zViwg69>8ceT&mR2N<_Sj@x?98Yz#pdSf%9}QF1tk(y{Ncyop!t$>tLh8}NX6^xM4sdjEj}~;$djN3lcN2#K6LT5ljtNjoxy~@B!|FL", "o<y8c(Lqw5(A^_O#MEA;L24!%u$Lvl{q9T=hvLXN{5~HKG!r`aS-8AyDdX04OeZ}~T=c+_pZ9amm?G{z;xsM1bhPc&(2GnQ<eU@peQD|8h#6Wq", "z^#D^e(_02TAp$jxt9-T>-Ti?OYnPo0i;WC_GVs>7o73tC1Y;h4^B>`=hq%zVqpNNzI)<zR*#(T*B+nXEU3|Tu=@Pig*Y+y;A_khl$*9Y^{0fC", "QrbZw6N~N6?gMQU!i<mu1uNOhdrt|eI#(K-5-@Yi4?KI&uq-EC5+!+OB)-Jk%WpBA(_=;w)!Mp>TUb6|CnzZ-YNz-bEr$wXW}=Xa2T1X=v7QFk", "0}P_#6NqH2q?85^a^>?Gh9)&JFwv(}rI2Bt<Zw<&%RcxFkVo(zAqR}XeZJk8H(m$EM^ya;2^hm;JyHk^{11=w3><obKny!#BZ+zyd<LjRWmB++", "hojUn@yJK5{5~HaH^7Osmu_!ODIgj!I1qN&ED_D;eE55vB(jKiy)w8iz%-e@+W-trm-}z7)BXMJ5K|QT{{q}F+<IchUl~O@8wNK_&(HAk7dwv+", "*)jxI%hK?WrWo<&;5uo()APgf_zQaD)DGDV>l}5%*Icr61!Xb<arXYAK>PxIrKlkXkZn&8_czSp-nAfS`)QUZC4yCHW67h1V<Dy+UQaM2n@Sj^", "<&j0D5J}gRyO~);w$YQOFp^Y)1$AdtmnBu0Ruq1K06<5TX$69CY=H?yR7-IW!#E>HToWWA9zh(`nS&VyK!{)qbHoE68pMyJ_^T<7_X2$L$T0<)", "m=A#P0)Yr0<2@VT05IiKzIr&*<k8R`I)m^YA@ft<I0>a_kZ7!{tg<U4WQRg1OT#8qy~untIM{l_-aH*e7(JammV@AE!AP#-<WVI$v+E9Dco`?<", "@_>-Ro;;n^q6W3i$kI(&hL@~|+GOeWoun~As*(wcR{}IELl#Lz`(h}bd|x<l9*`0^2IAy8hlpMWvdfK(h0ju{h_MCS!O>SjT=3^$LnWShJD(F6", "gf+?*v_FV2L=!R^3HeBMHYMDFx{K&Am6*Y8cr~OI8oG{5A#MzkLX3(44g7-8X{@czHw-%qpjwW4MtDPv+90eDkmQJPcn4vsE$6TjIK(k{905S&", "p`1FR9PprwLIA<-3>fbWYkVR6R7W$~yd`oG^V!rC{J<gCaPsOFpajG@s>awYC;{>v)mK$fD1eplAuO`V;I#$#Ie!OB8mvEDCDc3uKLmxiQ|$v$", "a0%ZH(6Ar~)Bmsk004jM", }}, 11, 448, 1), radial =_tL({size =4928, stored =3359, lines ={"b7xrXMUvLzFbD*WndKTwx4&$$-GBe#J+<uckw_GIkU=J5_ne3T6Z_3v6t}foqd?VI^!umLB!cp3BZRWaK2IF-S6wU$(^XC-ipnPpK)5QZMHgTc", "8tC9rDk!4%UU_DUm4{)J*cM_ODapvXQo}oOxXB=_NoFUPoot21lbT7VE~;tUXNQJsdx__cO12pC?ZG(X{spWQM++=7)xyUd#u$4KbTdVH4q4`1", "(M1$LJh00Q^QVCcnoCM3%(_|Qyh5qr!KaN?fLDtPi{Y3955$Y7_9CLwMGwN76+m!vs!7EKACtf$KwK0cF-2AEtDsSchLjPS6nQc#R#9n0;Y~F-", "EQ_%ZhW6u49A&X8moYiTvhi)?$jdMA$SEMSNyJ+k<bEPnRO`mOvBc~Zjs)I7u}1_-QJ{nXpsX(wupBCASyC3r(?e0ht6mZtJeo?(JgR4&puF<S", "g;^JfTrfvn3dM3oK$TrQcnZlN_#SBHax5afs3IfC6HX|zR8dw0ptYu1gpdHJhcYQ6AEV++D6F9Za|$H$egINrnr>KtBB_B5B*)<Ajt(q<_#n8)", "PFRwl;!O?GoVLj7k=8>fenroHtw-XEB8H7gS>aqs1fwAP*Fr6knn?sYtbZisFT~=ARBpJFs$ES>>vH|Wil(T9w1)tcBKd@%?^ZGl*eVsYXRtRe", "s5v}HMOHx~rD@A5=-1M7j_lgdl%xJhO?bFjk~2>)Vsm&g=WfyR45<|+cpL|srWmIP(W*%%3u!$&6-Di_!@-V^6<6g+9s9PcW*SjlQx@N^Sy?SF", "1W-jmS*)u6)6#RbTGBy8v#wJexo9skO`C1iapVC78f8&hH4*N(pfXEd=+POkM25Td$KXj7d8~<LVS3|^`W*7XR`r*Fx<u65&M@Oh?Q3UZ3&HmH", "77##EH8f_tXmTtdd}j0^`**Kcf(&!Ll)Ur6lFJ*#(9pXA?TD&Gg7Vz?E{_T@^a~3vL$`wsU`1taj-JHo6`WqzZSCZF>(HMYxeHnp9YBDUL-QxB", "Dguc@9on~HITVEB&eiXlT(gC9He#i@OxxV~N<Vv-(B+!)Ms%pZ-oU94=sB!MdbgFTrYPH)$^?*-Nf|FXrXaK7H>=aMXD#IhprIFQ&lx1|VYV|1", "l8V?guJ2bnTECn+;EJQ|g$>Kf(S-eu7DGLI+w+|pY#6@l$|XS#MMZw3WiXSX6N}T0y_!)&ITNdk*99awI8;^85@pcCJd<1(^Ar?VsL*`mD~ddm", "Ht0R6xL5R5Fud&Fbj7T2Az4_q$v8Sg=s&G!IWo93<CfO$`HNQVU%Lu)D*z0!>1fGm-O$RYe$Mvq%)J~wj_s@FcqZgP#J@sgt^|@(K0ceX%je9!", "*}Hb_k(Au*JV;wel@#Zd=*@?E+R69pde+(6D~Rri0$L74!BrJ<>GXEN81D1)vwKH`R({&vA`L~BWlS6=JzRWAqi!93ZFfVOn0@Ov6G2&JzGau{", "oy^KELhX$`xbl=SPS?#_4;5yV(XRu#@zY6V+4i<}q%EM<d2H2(N-{$LiiSkfv3RK@O2_y1*FC>G-!*qDZ;ycb$*!H4$xv>^GfIU`*Y^9qTgDx?", ";f$TF_huZxhs7tP`}M73+7_NoJG+0k6OH^8Hm0gGY1xLF&>M+M8_mV$v$W@(R4(qHxgl5JkkHdcQVk|Ve|)^w*p#qop?7}0CK5?gsu`e_v%Y6Q", "tH%tP$IWAdqmPeIb@NY!3qqET`kgZA96EN+(eu{L=+ooF3h}XJF2VM?T*xhXljm>_F>LYY+u`*5EVQz4ZjW)>3lhIdX4W{BrcIu+J|7P+)5ee9", "7=VJsFeJQ`u~Ex3)rYw2@%UuROgw)d{Kd<cg>Gf#XmTeNv#*IA%eQnmf5Yhc#<2GNvb^}U3d|h+J#BpI_V;lrKd<TPJcF;kjq7#~gg`{?6b)qN", "7EH>Z{_@@i<tD?^wzJZO;{)3})3ajG%(@$GIgwcurOe^ed6b44iO${o&Xk%lUuoItr#RAQ-LU-Gyx_{G`YtESY4-y^o2&D^y>PvAGNjZ@_2$d)", "KC@NbOH5AMUY=sIHNU*x08_oQXuYIAH+ubCSVN)^bZLf4U!31gbGaB@x0hO^iIGZYa{oW4jQz;j_gWEBn`zKwTqF^4QttNW^STo&NwV(t0fJd)", "mlR^8j9a_0%X5YvqsL6%#b$WXO)>ziWtD=`-Q0|>d^r4aemuNco_v41tq|?4jRrA+9V%eK)A6&`dpdB#kN5NZ3k%QpF-PhY*ILPiSMCvY>Ezjq", "?fiN1bpL*Tm&}|$Dc04?0z*cG9TjW<{A$*A^Z0x;h4KGCHhl1ONELYBSq0`*p5M?Ge}_y3e}BjQ-R$q31=_i0aic3aa22F5mf96e<NSKHFAJ~t", "8qJ)JHGxUwHfu#C>62Y`W*$GpzWV-OQOs(JuvCAv?P(~YG1tF-vri^fn0|i5XVP=*Y6LO|a&en*-gS9#$KY}i3extZsN1tSBpB~Q^Q}v;zd!ez", "W5?9%!sRtC>C!|yhFYo3qP#blx68d~m+k#OYjAmfQKa<a?BPQkAw9RJHcB%KaeuQ+w)XXP+djEl2pze--uFOpfv$A@)um}4PR{pfR<7N<f6%Fi", "PDb~4{c(kl<jJD`LE(yd`5I-@_u;$fDU(m{cGaTkha8k2>_Hcq!yZ-DKiwF<9$!y97mPl?g%BH-LXd3&vytWFzYM%xJpTE8@cDfm9@{i^kW->u", "jDnsXY|Y(_{QtT#|9F1+;rHY5Z(O!`s>nmE;KWT$w|{b>eZG#I`1p8z<M*H2fWB<$%>_tyR|r%zTDJ$8%hBhv{@>^Ge1KSdhpnqu;2L1*@%RlN", "*KOu>`Sg0$0P^GG@)BMmO<J^SG-UK0=%~`6`-?f~Hw%w1#`Ww9%r*4IKi#utZF}??G?LAYCZ12(JUqo<uMh$p-t;x1&Gq%gF)2XRw{)0HCmA_d", "7Z6F(s;VOue|!Kw4TR<YrP5seN*>wVCGcylb(M*zy}dl$|KIidy5kM?C#3ULm|eD~V%l%#YMfGC)xoWpcTer@XVL7ZEtgk1{S&py$*kt`d<_*-", "H}m~ln@Pcgf3b4UePz>o;6YS7PDeB*ZV7MXJ7+!e(<h9dV#~|ftit!ZKDA$F7ztVA^Y|l!8#8Sg-Akk1L`W!*nrY-%ap)ms&Hq6$FNf1s?Uj@F", "s36e!id8aR6|HhCJ^Sz4_4fDx#<}znQB(AQAAmM%X2Zi%IQabb;r{-90^|l0D+qbrg0Jiq57>x-Y|F*$@c4f@*8B)*GZ5=*($%w404Gf~+i$tD", "|GPbo2ijaVh1#`iI(MM8fyBrFAmgog56`#sV)!4UanK8bAKkMpPW=W9BGSo&>Ejmn*bIfn6`I5C1k*+vT;E<jpTPVRvbBEMpw6<xrN|)Wt_)^|", "xcm{`O(ZBNJ6jIO$q7~FPuPDg{QuvshVuV!?^^x!-o(YV+qZHhVw&j`?B0gNy<K0Pg~ES(IJw&q9j;buIw#O6*aTHsy(cF-UUCK=OY8keq4)Na", "W_5aeMTK;T5?cEXcob1by>$zFVxg^GUMzyrFeO<u3N-WoZQ0)gdfmIWj6jAuMK$mUVJsVVKs<a|OXe(aY2@$FcV74mf42w(>^yhk%lWG|JXyJP", "4T~oazuFb(Dw-RTc~qf5O`>Ds_|>at+_GW*!QHKF4K({lBa0zjx2e|8-TPSEvSH!$pqz2GE(P|0DxZQ49pqK>jGEs=X9qT3FKAhB+-(7|0FWAN", "Y8sR%lNWU?4)NC6b`NIO%XZCG;CppwvY}HaYa^<xzPZ}5VR&Hg?%-?>#na|4KE_vhYlX1JJkp$jubw~&ecqm%J_~ho61dXj33EPGD7Xmns8O<N", "yY>fKjxK%o<lU`k;y%NZ63YX0YN!Vmo}3)j*>+xCr`zQu9z3;u=rgfm4nG8F;DMs6tg*OSsm0#qEN+EPy86!bmPOS-vN0s$>7ft}7RDZr)qatv", "F!fl|T#T~;dOn2_=UwzFZFBz^*!l^sYU~Qt9dptCAj*I*Fr;M2ui<P8+VN@IfP0?cdk^&{=%WwU?1Tk%MGea*8RANIG(hX5O1$TgJpL?OVK{-V", "#{^oj1{}s92rpQ&RyC8a0LAhAP&4e=?|B+I4eAm2(OZG#4G`qK3fv*g>m}MUsLOT<dPlH;)|$V-{S4l~czM@Z&Qb&P4f02zx~QUtOtos+!lLYG", "BmIf2gyeSC#aJb*b#GN=&aVBsGYLdjKl|)OM3Pq4+PtSkEUry^X%SIq%!H_@$Yp_L4N54=YH7Rhs&QFdhaaU5mfiy?O2oQ2uBu2cp4l?1T@%b{", "xTB${H9Q#x|L6bp0AKm^", }}, 11, 448, 1), } local colorBlendTables =Inflate.strings({size =67200, stored =23276, lines ={"TM50@#`0TQobK=Y+8PYR(h0$VAR-Kk0N^0Xi4;Z%oWwZBKmGkas<*AhXg9Fdz4ZEWx|eg$e#y>7+G|y**1LYY|L^{Pe{b*p|KHpDKgaoc|AnaJ", "A^(?_=>PK#|2zDD0>l3g)%x=dz;suu-~7A_5Bz8qMG^B(XcSF<>&j;Q{^Ru5)fHd(-yi;%DI3r5@&6U>Z(qVDBuYp45qRIinZVE}s2?g`FF^Uc", "1;z1ZlFNjD(72Z#34K|w=46}=@VS*wawv13Noi$t{{usQ=386aryR%hx4F5N&;Cp9xx5vXn!O5QXiLe9r+YuhAMCFMf4|;bkM2KD^AGm-^L;zk", "$gHq^{~@a{{&5`xJOAOg-}Zi7Ti#Yz=fqZvauuc@`I^3<ZYn%rF85MhHyaOGK+r8up?#YBbHh1I4HA>5x%1-|C}LK>&@7yC_5QtZ`hc<25s$~u", "&6zj%@TeERxxEX4hOoUbp|g?gQ-3NRzK_v${uk9DRI{SrbV!jW_&(uk`IMi}ud(`h7Z>N}Trq0#!ja!5f97u*%idyM-~23C!{^?({(FdyiAnfa", "NlN@I{1dPEGz)@vUlszmzMruu?qc_Wd3kJA2kE|%>xcV=u4bVG<M7rm>@9J7{S-CUo-|8k5Pc%#=%vvLx&MW8Ve^c<wZvbIJX*!z@NYDp+*j#|", "{Ejfwl9eTEjF~H=e1?YnGFrdD%a!>V9rQ9~iQ?tY7-$z9k^j^GzPOeMl9l+Mn4F{24Ll`&zvYFr*ZsC$HuwD7=Mx?mXx&!k=0B>xPOP;!>#NWE", "mNW~~{;i#;Ab+7!bnbd5%5H3?;MNy6^;=**Op>(Pdy7%Z8U+jW`G;(4i2FYX)b*(-@|@XZ+eH>${~7nLl9Wf(<WOcw4%k^ZXWZZVyZ)t%58BO=", "kkBd~%SrK8to;6pzYpkaLqM^9QGdt(@LnUK#>$uLY^8p`aA+^d>#DS?Y`K3MM#G^|w2O;+rpR(D%hm2F_+QH<MYAt06(WG^VvEQ+jA$AWi&|8v", "OQ-RDsYmc3pj_WXvAMai#KP}E{!4mv%a^T}l)L`VGFMk!Jl2@4GN+ZLeEBawX@^HPuqqk_uSu0D%j}u5zYmzD7tfM`{O=`$hawq)mnMa&C%=(k", "bLGz7*PkVmo*yLt5bgH=Jc!wInE%%7n=#7IbW)Z7a>dIp-=<u?(Se{`DifzeDxcNv_&Ym0A)r>73qgBxe+y(@wOdfWaMDVzqV2BBv`_sSbI?C+", "_NQ#0YSwQn_@s``xK!LCQ;TG^t@3_L(?1z<HkH>34wEuJ#9jJXCsEf6t@3$G4l>={c2ucehO#&-v0{rfn2*v_zX_kWP`{MuYB?1uj-6Mb_J)MK", "Iv9K*u=|v<c}r8f>6M%61Z)}w2k_p129M?5?*?(Rr%zKH>07%Wr9+`ojRNJ<$39VF9Uk7^<JzapFDafk^sguU_B0pePwYu;{k+dDE5=2u|5lh<", "vFoXFH(I6652os`W8AA&Ra&)bx8YoWe41W=!&p+7cTo_0qf14f;6tF%w77bmOHs(EcCG#06F95nBSk(J<NDfA5B><=DnpHj;lakedKAxbFCct%", "wD}Iz?HcK|_<oyqd<TbQ0ONMLj(?ctNskYY9c$O2PWK$2v}nud>FNfYw{AL_)vaxtt;JuqLVopW)%-_4B68w9J_d}x>{FdR^%|=XgO0#fzKcP|", "PDZH?wQrjI$0u8ktw$#(1nWuG==7+sGY$O}>JQ?EXey}bwI;jZv~MRSxOSa8e}fJ*^Xau8>1iAuf1Bv_gGfJ|l?`}5D>w2U#Pw;(hr7}^`46<N", "e1`{ofbM%r=U+8OgRmcuO61edML7!c#N&28j#su+9Fu=TYP)S8VKsKx?N@7yZ9|j8T2E-EY(dEmVOufB*e_MvcA=oIICewS9gPl4SBGRr`Dz19", "<K5w=p`#<C<SiBJU88dSjXHGh^uHNS&W$J-{|nNThKO&iDrm`>14eAa908_3x>Or6{nMorFYD<^w+HqVp!ca<cG@~4xOVlaT-&t);l`cA9HMVw", "A(f{0jE0Z*Bc;%m((OLKe<|trLr)wQYx;Sm;`HL>b{YcW&35muS5?$6xG_wpZTIF+pRao9pi=`YTA7Z)qx{d+!J{u<27)wbKNs|U{+Aih89=_7", "%O=hY`6GM8o_7re=kw+1ucP$O_e;>E^YeX&hHIkq{Yw|~XcaH~0jDTn@ynwcYDNk1J@m>9%}2(RXcaH-=DS^>S0B_li;KMAq1pk{^X2arep2$~", "k8#GcK29n>d1+-l<88rlFD^7f;#}YP^6<sQ8W_vhZLW~0XkWu_ggzsYjre8DV_6)r@|+#mr@*~uz6SedbM$A?uCA}e;7Xh5e}YpFFUuKGnC)<A", "hNu|NrQ1FMCGwQ{XeDre`)}zP#;B-9_M5ItpF=Mxm(|PoU&dcA7-$!!djGf+3h2ONy`*(rzPR6&FGA+JGU3-peGSg>u-xBWI!Njrg~V4U71i1C", "droD}YS*7l;l{6wZ;aiu9INF*mj<q-oJxF`#-|eVMqDwASG4%Qyldmv>>ma3{yb*pa{OmP<}aUvp|9hVtw%3%HEMh-Su!;jdvd`K+^$kBE2EK8", "H|6hNl)#KM=hyL5@}alS;&$fk=-+RxJhoqeXm80qFuWWb-QC>S{oY<(fd0az{anU3<^6`isT;={eSI;O{eCwQd#Ii|?|OHt+&rRw0#rY<lxIV=", "uZ#1ug+g}W62o5)-Z?gWU!ib6_R{+I%(0>Ke0#XQKgayuUGbn(he`ble0g5)S3mvcn;N@JbX7$z+)eHisIIjtRr*<={`U3%>EZU_6V24g)%6_;", "*zPnFK_|8yzE-Q_lblxctiC&1<$i-B!^EpI4=NASJ5g*uk<!=3J^-TvyI|Qd1Jt?zkGVYk)Av5?`uFeC`VY&SMK2-#O!Os#z0ox+<mkiD;ajNR", "XEUduTmJLssIN}XKlkC#>xIq!^;Ilt4?dbzw+T`-9up*Te5-7p@bTLS>Vxp~Q+xO4p-_K0<M_OTb@8JQd8MABc)Hu)D`4^Xa4wzMpC>(9;Qx>J", "SMv&65^6R9Kc#wZ{1o3l{T2-G$!-PXE&qfmf7IRn%Ri6#p6TgEpiRFo^k0EckEqyNMp3iRe&4s@_WkqY->dx5z!5VX6|tr%L@ZJaAC2@Pj4!?~", "O<T{GLc&sV*QnVAJjDP$1S+MJ3*W%2nTE5oZ}JK--ud%i&=q8O%(FMBiZ&Tn2uO_yPRxmPhKs@vGc#BMJ2iGbX9y2FW@dJFxt?}rdHMO9^CANw", ">yA<Lzd9ky>HJZ|c*}25EDHizvmXc67W;de+|1QzR$|4Hmgbh1)#%oi5XF3&i&|SZcW7+IQ5}74W)l-fl;&m&oU!t&y;s7win?K6RsxF3vv)po", "isvG_WpWce1iWPp3ua=zp7`i5LxU+vK)vhX-tTiy@zz$wj)i4KnU0<GMW7=y^G6d05jrwC6{k&3TEdSFk4mOt%Y}(TkgQLqhZC1x2~D^(9dySN", "R@_&k>E!3g6)>5Z&MP*u*!O;R8^<J%E&-C)Zz3dv!$|?8oC2Mm!gDFCUj)^3nYqUjXt6N?;XHpjve~3GUT5i#-jU3Id{>Kwpii$aaP#aUKV#a+", "ZG6F$IM<BF{h+AI>w?Re5Ihsv_o&DH;u<tg!&Y#8iv&4YtOG<|(>Gt5pm?iDA~7-#R3A*QUC1i9H2W$o$H?RdeE(vOj#??1aFkOqB##kHAi1u5", "=Qy=jKJz+JoL?1RZV2N7RM(-!c#|Va1~_<O5RoF<L~liF@G7(y$~P*CI;w0{?eD@+(0@DcED&n=EWL0#WBVJ<7m@mlvdT;OGyM{&h7xtg9942{", "E3Q?mdIb0O?qn`VRc&o*TIiFwm@X}R#X*OOV3%H#;i)4=an5AxhM<udz#OyR6=DRHvnOg#qPLbBVL~QzXEO<L^6`dpVQ)Kp$iLS)?N{QXHu!O7", "IdbX~E^LkOPtnhtXK^6DJ0HQ=H_xLM*Cf+9u9zCBeh`_8feIcXOiH-}*qeTd(@b=>6?P1DoeJ_7hAoMSSBi40jumY&sNRR5LM6{uG@7iWG-c(J", "V)BL=+iJ35!?vr36&ID{Rl;KTsKyf)z)m@ixz)L<be2pNW(~jKqp<3=@JWsJ17mY&dS>3Ug8&UPvp1!FA>jUQpB4lORpn-g>yoj-E<s%aCT%mw", "<r-zzekSJQj59Yjn!#k9@#1U<*K*nn3h*POHq6aqxh_IDn@WS~$O*V%7DJ}RchD_BV)BKKF1Q2-87*h%r^-)T0G5SLPD-^7nTo9evBM`Y^vPoE", "`ZV+p*3Fo}P^ih`kog%{W@P$wGEhU)iVzc<w2mWC1tfYXhT}ooL1bl4B}*ARDKnzElk4pHi8DGMxe66ph4)7+0vE_>O05Q5^1zi=D^I<!%HSdE", "rr^^nEk{kQE|j-162}%f0<Yj+WsC(UbNnk%GnrM(GsemVgR+m<Ty!{a*xcXKDjt@kBlYyuoF$ouMw9C+Fs{R74$8Yl$;P~5aqz*(D<B0jYSdDb", "*;g{dnTj7Q0Wrc5(}L`4U`h+f9wp%HX;SX3>U81b2rCi=TbZP}koYRudX>Hgm28d>h^_+10Y)bDHBb*3`%1-@w6Rst9G0_%wY9Zm@b%hPTeW%w", "gh8xvqpDibhEY`%o+fVE;2_SCtm8KoY?%q|cEhVac@)4daM2ZicGq?DInmWIP3r~MDoe0BfDm0@mox&cN^!z?p~8C{o+vRPNb+Pq(q;$JA%Qa&", "LSrzmvvrd?51&3yU>sMIQLSU-w76@_wNl}(VY-eZ)1r7gT(jr1J&uYofG#alsNipzeFn=R5)527Y33-C5a?i<WvbCj8^Zsar|G0P!luCBJ+~oF", "{1r5bU<|rH4h4od)|%#*J7#vpvt%umvaulBOgeOhG-%OUc9ma2xl-k8?J{xX!-&(iT#nWS$2)m$bEdza@Fkq5gUqX$er0hmhV;62G)iU-n}f5{", "n_|xuPSG^fA9)4Y?7pMgFFA4grtnEEyG_#~P-%I)x$*uM4NWMef6=QLwHjsNE}ilVr%tS5FQRD~^LLZeDnB0uGPIeMk&aT)Z>Xjk86=_nFlj$k", "<i(fA%}<b05+5Z3z)#KF9U4?u=S@y82AuTo1nY`wow*ct>B-y{A4|2k*=;_ZpG8>mtYQ-9V3t?1D_}&g)3<*8IBl`FRK2T%<M|fK8Vrsb%cf*>", "U&3O*Rc#HG@6+|MFDSfJPeZ#M0?D%@A%*oA-N)-IaEzmppGS!P*Vntc|0eq{yg9#txF6Pg&R;EfCRh9HCCsiM{!qTk_^}2#E`G%Q%yC$ZScU&|", "U@ktY9M!E?b&*qlUng#B)O^;huOt?#t$NjJ9aXDdEx|OxaOwdW*R$YsPda&W)b<vQh6AYAm}aaPSFYj@;2+rc`Yk5}%6fWzf+J^fBkHvASUmY<", "Fd15`O=3O>0K=2X51`ec={nGT_~-~3Y&WFjmaT^kgsTaQk))vx`D@w7Xy1)`AYe?$)1!8m%aHi)0kGpi_fw^As{{$48Y#njP-vR9^dHeJ%nkFg", "cWBTBH);q3L+yv!ivAGN$J-9Ss=8HR1@7k|f=1h8H99rM8b+dd?^9)7O|3(twPB23Ol#_?aV<4l?bLL2(bxF4kI9EA!Oe&`YC8$?D5?(PDG)=l", "b}gf}`$u6kW0^F_ljHxXw^81s97iJFi_wowp;J``YJls&PKxV|xf^pyALGosec={pgR5$2N=y=s*$%7d1f>Ac+pyuWgc$xck*aDmP-+bq<UgSK", "_VetNOhTc-HtN5Iy?0D{PTG&?4<q@(E>4Mhor%zP)xR_yO8`w<`L!wn4#0m1F&u(2XM+MTw9Qr8NAt3)?O2h=@+-8qSMwpm8oORcLPuvlpAp#Y", "iCt{hqqSunkm&4T!$Ykd9@({D;eLa%5ddA(*NW=X_Ok_I$C+WPZHPBM=Rw@1QUOwv$gQFluTH(^zfUZqhV&iRijnt@O%L_LsG=Bl?bP8lyYk6q", "3}!Bsbm)wQs^Uq_2frkL9d!l_ocrN^qq29g!K&@XW>L3ojH2*=njazkVe!@4R&(vI;DPSl0oBG<CZR*0GuAkuOG>^T#QCn6Fv@j!ljHRkh1LKm", "7bxev>)~OaFIFPafO6iuUEMC$+G($u6jko)v+3f=M=9XrJ@nB~nbiO=BL*a89vVQyY1!P4@=Y3cICw{43w?VksR`-0mdGY%3;wM$4h9OQHq0?<", "PcQ{9aItTb9>xWcv}6#URzNhq`o1UEQ2Aa;5(`k48)g;)ti^o_IzD<U9B<*A{;Y^6^Xo<wU0@HHfOYrNfWbn)-ClpY)nBLISA28xUaS18gEOx`", "J}bvno-Fu=o4@(Te;oZePn`L?O&c>$!Hhr+jT*NIa~6Y>awEN#V5SWXhK`Q|G|fEHT+<ioq2`${9<flv24*?+?iv-elfrc%1F6x?O8ZY5G<`8>", "l{0D>8QGM#CC>c%GqDSORa^}gyF%6RHXLl%Fipps=+Z;0e3lo{yvmR?{uKbGdJ*Wd$i?Nt(SRYniesJSd=#^onhg$+(Rg}p5}}5JICSkp8Bt_G", "_0{NlK^{D4AT(Oz<1#+c<@FKHjMS;#W`Dh$v>}x`*wcp2Z4XPP`F|O@rVAc2s&kD4I1EFn!S9^Bqx>|#_v7ShV84g$IUfyhn2n=A^uD<sNJcCG", "5kmy-hGvhhbmaacb1XX`Y?l3}!t9Pv`_lKhUl{FEE9&N11&krvLwc3hrMMpkFdiy*Y>tI>cM*(-@~;c&sq&wd3>}~$T}s>+hhd;KklG%$%Y8hK", "8*E{I&6F;Tki5RS$TSCY4{Mu_ZaZR>fYJ`dd)l-&wb}5P0uIWTi~JKJQaUVw&}jSB&I|a}TOSF1h_Odp(Fgm7S#UE@)CTY}urL@4Rgh_bRFF>_", "F=B^f)%>B_`)gs78%k(0l=*qZyF0*kbnkDb8K{FJ$cPJ0MT3p?+&qgw2a5hXbXkVGy;={~<q?2Ze{em1Ao4V0@#8Hd$%FsUG2XNz2K86-h1)s?", ">=&np?Mus#Yme*<y6O+>@f1PVt=l_>MI5q&xG30S6AkEmLumVGMlx5I27$(4MO<K0<_!TijRmNK<OPZyr<DPPczxj~dbMZ@Ppi7JnyA{2fSUO`", "%P4%bgaaQQqM*^1^NYkM1vR4p-_H8!2fsJr3w~h!$ga3AVG(8>*7{27f|k;mU0qTY2f<xy>+#w_aPuwg2f7IcNZte#814${uaS)!plL@TNZvrq", "4Q0MZaeiUrHZ=QxAB|>C1wrmVRcVH)EDnVN!oE4n!n%U;<8q^CCI&ERvn|*p_r~94{rbg@2lwgWs*=BtIyyFzGzF*|!;fgom7&85QpU^N_>CAn", "znj$jaDTgfnZMVJmHcw?|EZN!GZ^e4y@mF^R{A|4n)o0*2785cct1@-3*Q=g>lOy6OhX6v8pVGJxODSU8FFD8F9`z)JPnZC=zgO{H2BVo;o=(p", "ce?SIUNaUf{!+k(jpi@vlczp<{1IX1>a+#wJ!||od#4N4ewd%-xpaO$WrB=erF(v(VJpEWa0gzar^LvppCtT^7ywa>EA{d9$?;gn5drw=W3f72", "EOI_3eGwu*4x%ZgevsgpHAP=k%5T=kQUTE}vXU7em`v1c&Qe;9Mlxb5_ZdiWBZU3!4a7{!srjYjxy64R8z?@kW~P}X=9lMZnIC#3@fkA>3&C=D", "!8s>Yzn_bTz-A*-Rp8BE2hN^k0I7=prb3yd_$Z~Ri9_To-{K}kf=Xn`nc`Xx9As*Y5n#pR=>R@t^pTmG-maik&91DjEv+uCs{v8bmMnOsfau0d", "tpRnfbM#)~bGvsFBm+M#nVMY`v>1zf<}o-@MRE+U$E}a&@Mi2JO0=IFGlvu#g$kqt)b37HPK3T2W0m~OG0on*6j-Hy`q-$Lt%eo*;H1;mV<w-%", "k`K&5Jniez8ZaLxW4)1#G}(&&v2$Jky<0+ePhrIWtZ2D94Onli7d6%#R}eTtujk_MU&<fYeW*munev22Zffus3b9;;V%Eo>4PNdX=o$||?Awgq", "WsHa%iHxl{2>QQmC}>%Y#dd{%SD>D>a9Vt;c$dt3W86pV_I)-#1X<4`Z2&%8=<GmNA{mD8l47ssxYA16o}vZ_iNeQ@;-aW_k1Z}XpFHQ|`e$Iv", "kEuX8cnMp|f;jy}h=|RuXgX0)EKbi*MDOS%OZ57bUL+5^!!>?0WBP<+GG!7r{3N<3k^v-v0|MVLUxe{iBJdes0dbQ_UG{gmgXtaaLcof^u4%Eo", "kd+ta#TEmaRScYol5eHt<*`m26wj39tCr_&-rwN3Rs_BlW17GK!zIf83C=Hyp2D?r#U9h}3CY)mEXtK}z{8+3kh*x4xjh}jO6@F5c=3#q8+<Vu", "CYLsd%Z`i+f}a#v`*P)9sv@3#uCINk&Q}Lu{d4jhd8_zS+L(&1kdaKl6Or^ZkMzrnte|t3y|*jmsrsOumL*qi%+;+|gGR^GTpkk<1zcbwpw6U2", "lGcU!ILT}47utUfTx9X0A&iZ<gxRvLnwbCOmNY{zywb*uKU8`!uB~=L8p$;>;;ls)oSDSvn<QMH(FehBNHq62hC7LZ#bQ9OF=dqfwy0O(hZSEO", "UkB-Ldl2g2O}9R!6z#6gGKD(|%hwiehd&cFdZ}l_@$_`)GkMV?0QAyhmKlsvj?)}eVr=q$e35EOoTD?s=c+VoHI23|FBwEix7y0gQ%rQs;XEo2", "F!@#S>BUuicmVnna1}Qmh||l{fH75YwkzEwh;7WcqO}lO+Y{hrlEU=cmc!ImBE-R~6ZR+)b!#+oxd0EB@PRQ6)55o8>#0n))2(03{<^W;1zNx<", "P0ga1*)lkp)|jDmuc9uXOGU(ahJmWP8ixQ2nrNshlUCL!!CJqDT$MNZsX!#sMOHNwO%Wu12$7VrcQHpbK2qh2X@~SL(O?W$FZcjj5XM)vOmH#d", "Z>?X#AcbZs9y4Zm+$5HSg$%Qs046N}cO(ohYGiOgz#W|jvFS=o(_pd<&!V|zu!c^Zv0?(HmR0^a-cBr7;#ZtN#H$$RmL^q<Z1aFIY<LluF-VM+", "A2OA4IIY1t@GF4tt>HObInQD^Py*^}1)95PO*MsqW6C{p0g)Lhf@{TpGIK!<brr!jGJ}-20epqB`Epe$q|Bd!Oh{<b55Bls?S*eM!nLNBOn@Zc", "Udk(2rF1i`zq->X&b%=M<g0pSGNns%abX<@Dz4$EpE4zaX}smu-#D<PTT!zWHmreZa%82a>50(q@z-l-UUIZP)9`X)FakO!ie<HuhUWA>3>#t6", "PKU{4i`$WJKr(EBX)dyhJKRKzQ4~`i2AyxPTIlug_AB{}+QVdr<(2fX<ZVEGA&mDWit~1^e46Y$WycLNo;`v<15@)(zrou~0<;_3T#Pk@SCXpH", "t=;6ZL0^bWGt1kr?&(nNdwaWfb?jx#u26Cj_%9)k2`xQxs9vbIB!;LysTx)>b|p%&b(;Jt$!^y?`zeYf?C4+_g>`a})i{<*(?|dj*MZS?-&=-x", "D*ja5l?AQ^Swr&V&RnYC-Ud14fT*8FraP)B*w!V86Xr?JKZN#qvSxt5LS_%-DVmn@jxON^rcN2~j~O`Q1KHs(Z_N@@9ZwkXEs`X;hDQwMw`c9X", "pvqz@QzKR1^PeO`v><4#8uw_^CGJFZm0bh}0+y>X^NN<M*K{O&$3qroujkrk!OD=(^c{kVW?u8T)30ubJ9HiCV=NBF%glv!m}jgrQRd!{5|<lr", "y|wb&Hz`dmnRQ<YNg=XZBu@Rrlr-XG+j*oH+mP@)zl5hw^_Uz2&}k~$W~X3sxDuk6m@`_dC#d3QuBE>>m|~XD@$BhP2m#w1=WKQaQt^eilwXWa", "1)nvlJ{vWmE7(nUPc&<ZG&GM-V_5890sK&O$JY!yNV;WcEBG9<?nPQo%jM13DRK$<40NgAPbbs+_l|mWk7d(Al$NVARpSD>K&g&kt)!tNpu7R1", "m@QTOi=&D9AQy^_6vvE)P9%=OGG|JiIvkJegvYHLP2Qyi3VoOwm8!p%bpbTnJd@*u7l!>IwO~bIxZCVEIu%zlkcOIE6{^RSvYSlO1+6Z|_mzJf", "pQ$N9GU3}k$~G8k3iF`XIT}W*mn$QmkQ;+U&3USh01iT%&~`@kh&CHJz5yUIfbDNdbYMzEBT&iGpc?bd32ETWi_NLf+~wWX*GlDA?5R$rce}D7", "*QN>9vs>}7BSXa&L3N9g%04TYBQi}T1-(_7b$<TnD6PYvwR!5f@2_5ZMyj~GDsEk0TvtFNM?X063acle<SLpqaGJGqW%+tQsYy)oR*h@bcnYZV", "$W$q&)fDm(K{G6m3dq41$(TNfD7X@(x~sZk!RNmNv7rJ$waT!WzJhg1<%iy)1nJT3?O}88Is@oPSW<&xYT#)~rKMb=pb1TQlF-<;>q*A1q`nQL", "J?heRtAmr1L??$TK1QCh!bz=H<@;JeqfaL}7&WfeS#*$_0CoI_MRNxh35zHlkQmtgjMbgQi#v8q!J`XH2IdwN8Y!b+b-Q}?aB^^Ppm=<EP<Kq6", "OTzX)>2#_l@DA8C<*SNten$@tT%+-z78@ZbPVJh0HLY8_frzQej+;-@BlX?r5{F0xTwWa@fQtG^G(5Q->;!*&bu3x{380omAN5cjTDKn`>JG+#", "kbN0^^-(8=qwD5}nu9?FZtwRL06fvXs;MOt4#8i*hh$4YKTCdz{;<%WqG~koM_C-9=SbQ$q>0RRbL>ZYh#WDaoWA%SQQP6J8ZBJJ)HzTUIq*6Y", "o*iiH!L*$m)*X>x{0Cwm#o{1=D!XLm0atBIfub5a)%?YFS8K81hwxv$61!+>4%YHJAk{0ae;p1x<3jA!uy&|qgHUD0AzTv1W0}v98o+Be$$89H", "i_5rqffh2rxr3lIJ=*l^XNu*M1fvF~=g>jJ6-4{OPC`aRb0T=$>|?lgWxKy9_D)^+s{UbA6m+JEX^yYpD*zC&f5{StrPW=jS6a%hy)5P(N$o{;", "dUas3AJ$iBw<X7FmDG`|a4bOfT%GyyVLor3&cm~Dk${$NHDwufAn%$V;Y#orqlv+mF0L-G3EzjQitAwLbXr+vJjq>f)-$Xq?gu;^->p_TT?5N^", "*ZlFYgef@l40i_rJ6l|u;?le@)Fw{@H0y_itIWHa@73coM`gTJggdC?K<Dv)ui+O7q=Lf?(2{pO8Im+b5If+JAh!a=K(NT>&<d5n*OM<Sq3fqv", "2!(wojBLz?)=bW>uj8?p=ap?}W(=9UYEul8+?*At9=h2uw?QS4>rs(E=Xz)JE2)h7Uf$n){W))s`-9Glut4eN<HPjXdzE?a)M#Hkw>%bUoEste", "KVGX79zhcKh6T>_msQ4<2bsAj4I0mJVNrQY>NOiVqPs%NM%|j)6Gx!$O|VZz_`}y4hUK8uI?zjxxMM`f8F}?3Q@porooLi;=((m*be{>NM<RZ(", "#BDJj?wu1T3n!Q;hOVGFT3qLh?%Ibi<c-zU&@*B}`XvgKY|*Uv$A_9Unm~%p8poqX^GkDZ?1C9&x;b!SYWg}Fcmd)Jqaxr2cO{g;4P`KBU3w;-", "4#GNI_Jf69g9@JN5e6IB*MjgYdd*A2h%TgsTV3BQs;WvhYF!dWHlsAMR%B0^k8a%!t3tXpo#<Cd2Ey5T4_#nF<@J9p_{ca0D6KM143r0Rqej?k", "$U9e4E|sUZ4Hwb;hLuqoo?ab;39x~zgO7(~J>I{J`%8Sf8Cs6)QyW)|*`V`WpgWlH$Y-aDpb};EFHa4f2bnn}<c5)wgL0z5JL4-<!0y4P%e%j-", "Q?)DO*d1{2{mtHi{mTsRRN3uQd5pnVuheH(<tw9y+zLP|oS9v4sR{c|cQT5qi_!tA7|}b&BWonM2h?!zx=k)FHMq_!lPpq1K<!7aL8BO&a*Eh%", "_h!9)r-n6{A3^EtcQBO54V}ZvCEJB1#$zU@_WJ7U31X9y_ZmU0`}@b^ec>mEp-c|ouquMoRISUSsW7S<N`l35ieZqtf`AC@xY8r2b_ub*IWoVL", "cayk;Akw{n>RRXCzsCtG;HxzD)}UlyTjoR05H{#|k+<#K?epME)9uaM!dLS>N{}#@0h?U|MdfqziLGf5PK^N-*b^@OS`S;UBM9apM|gPD;aJo|", "k60i|g(S0%r+Pn-;)bZyIRh|{;c%{!S<X$s!Q3WB0Y}OoN<SIQ0M;MwS?1c5GmvV|@IRwih0(#-!Zm@q$Y~wSg%&~iW_~OA5a?=$oE%3FHEqO$", "$P+LQ{+%524XVH}X$(g1Agm~b6-36X@V(a65M26K$H^FG-1ra(UV1T32xNKs-R1s{T3odGvEiTJg7U7UT>EwpE3REvYRINs)z!@4jOf+XPk>vy", "-Cah!mAbmx{sC1)Mf7UQ0oS>M%QysUi5S*P@t`=y2x!Lj!wm(3G-3T;F9{bgqd@E0v8OCAOc#vfXL0q+eR0?bx9DKaZph_3X%-nJhxH~ff<>KS", "$Bxl?hne<^&(2On`an*8r!H5>Z|(M&_qVU({dmf^|9{S#v0+j}S5oI4>C_{*kTJB=S4*wy%QK@_UC6R0I|LpOMNB&go%(qFE#I|S2`xo`F<Twj", "K<Z4i%i&a+j@7TOcV7b$J>q;5Cj^LTUj6#W{CQ#WJc_}U(&!2{Y7?AqLer-rv6xll<%#YJ4oS@wHW};0dX47Flu$7pCm&02-}M+zS=rKxLPRw{", "G~cM$M$eTuA@KNp+4Y$c6OY-bau{U!?3_~Y-(j9xM+#T)xq!7vf@TeRhsdkJfK1C7C~iWCl@g`NKS?bw4OE|S30I>NGT=*)VMoR2sNPJY^RqLz", "z^tHi%aidfqA8OLjgXm`m}BrONNBu?#TzL_6r`7E>)s6_-0kjfPAc5e#$3-nGPM9&Uo4pl2L_9PF8g!n9}=#90DQ0j{LeLi9&}RG`K9|Ywbhlm", "4RmVQ8rbf^G*p0C0O5XgSsQ+EE<G5K5<^w&`+dD&(8&YgMW3I?3>d3|gp-<B$g67{RBWL@HuD}dQe{aaGsKXHLRDZcp6aAj0cC%20Cab(8>=-Y", "L0!Gfox~6hOvOe)I#i2#ws7Jeq{^rfdH&nH{qwH+EHaAVM*y$@eZ9@i#Vs>qVWID0%<G0?l_5bxX+E+JWo%!LG)?`s16rj@fd3K_@8{wMVl)Td", "CH&yfz%-j2gE)s6Wq$}}O(kuE@NQ6Y<6Q|hhxzpn;MbYiLXDKKHKnoA1zTCt00y-iW-C#SF%HZ>6BK^R1Q*k8p6AK71LIgfQ5AqRGt7#MH1ilC", "BoC3+hDn4b(D5=f2+%UVcQ`fW)>r3o-tGV)Q_s%Ki<(=PS8rp*U&>=qfRjt%l$qziJ7;Q_a+EEb9OvJ84SBZPlyJfRH<6GqE0d`ost+}P_N5Xm", "g+{?UQ;RRR=zHx&;Ja=HYV0CeIxiStjTO|nXpicBuu7p+6HgXub3tboEb+wj`}2}?j&9}T;ikLWS5hCd-k8vD#DmYw3i4QrR_3W0&=M(xVXd2r", "6iRZ6NL79z)vLEuSv;DZrlOeVoE%_iyEvE!_GbSyl}PiSlvVsEg0ix_#fuTHvedCNPcVPf$z%x;tz3y0SXh^qHLYB^)H}HA9$6k~{LVNI@DtBG", "iAUlDc4U(Hd=|x8JK)X&ge=RM7-NWb6S7}t;ggwF9z2BDYuAje7)6oCP)C}+bmiG~GV>kc8KBOLry+20w&#xzDcmj*G(Efc$GV2e80Emp=B~NS", "yoWF%vHqtWNh<ydQ+WgZWPbpX8#2r!?mF;gwC&U#(U&NHUC-3%6`Psd0M;ZmP>mJijVn<t3n8toFuLl`#$@p<qiOhQ%M~rS(E%rNg-Kdro4J@Y", "VC~nP@Z?J)m!Jn2t>3v<JWP^*wpHOa@|M65x(?ihEZ80$&EdfBZ7QA$37%clvM@OD7Bo`Wxuq7N;HzTZtB5kMCmA*)HcV6*@~`3_S0pQP+7WH#", "ez*&K<DaY8w#2NyORjNW&@Fhw?%<k?RVB!rxYcn3*Oj5oo_%KS(y>*~9_^RhYS<bM8q9vA)C}Kdn+oQYxVEkb9JLmRr>`x`=^8jp0An~h6zp}9", "RolxF?ehhWQOV6yZ~=)mdU>dKn7L}&=5uv0{PNzfaWCHi`sAv5pHZ@kY;r4@$Qe3Rgl3e5G*c^L8*p(+^Fp_ES1erzM%K#uyz<OGO0=}S0>79q", "l(dAmHm~7H0y8((B3prU{QczDB3Xz&Ir*&^V?@3@;JNU^uF|WCaV%%3Fu~%}U1|Ec(TuD3WVbRXnPlSgw}9fbik&QAt|~I+If6p%671NrU(954", "lgZMp!Lk*pBb-ZeT1OP8i|*YvV-O{|Lm9U@b=HpsU<VuyzEc3~kalAfNbHL0S(Se=mHe>ZI$Z&JZ=g+pJC$8aJ60wV*~d?C9LGN~gKP|0;F7Q7", ")j&3K%6mAa$p|F29gGwOcN=oG-|_g>wz*w4^~@cdi%!M~xwWOKPIa}F3=)>23|I2Y(mx>PCY2^uVN_ZvXG#N&FKc&e$sDO`xbakl!I;t|W0KGw", "^{*L=X@bBNuqXRDnj2eJD*=gu(v<98R`ji<dskq|Pma*VV?b{G!O@0xY)5QQrAX{ul-wE^C%|3|oT&v^Lt4}_?d^HH?g~NWlQK+I`NySx7nb@=", "T*q<+MER6o{gOxW<OG?q#zGjyIlDgc{3dKoA;sjCpv#{P%a3F$=jY3Sj@F!Fa<oy_v$k`N?R2)x@+PhgB}t+H%Gt>zg2GFA6CuO1P-ljFYOMec", "r`oU%rIL(KlWkX!3^wVSkQXG_N%$7VcXu@b?2yp65I|@a5I`9Adru3dp_i_61biCLiv9>ZyJ@Z(+ni*XZrW0A_**>@iMwhmjll0<Dy2&Fz9Z=|", "cIeVA3hlTLkbeO)4J%p%kv;)a3npJWm`kUB;@Ao{cwzia^vTC1l6~l_5uAZL4%kcN2r*=E@r&a`4DxjZk;)&<75k~BK5EK2X~!aXUQFs#c8=b0", "LOAS4?bof0WQO-1U}@0DNCy+8Wt_&g!nwgF%yqePkzc~F{$x2FlkW@3EJVA@Ds`vK+21<-y#_lG1P35N(M2#cYA6N81~S#uQm^Geoh?V4NDAaC", "Db2-wQM}VviNcO%>)lPO0k?NXCvsskdeD2I!GWKORIxjgc^4Ucp1HxQ6)nOFvfPSx_2yBaQtYrG^;d(Ld@H%8oHIY#hi940MndwWa`O1qk2x9w", "hIV5kion6M{fKVzyKG6Q*5Ed&9d4dKUJx9*(I!f}=5bR8p(%4LW(%n+kvt_!q^kY`oFjO{?_a7ndK@WubqC%-V!D+TQW^`!ZFs_0X^W+7=3FbS", "?lAK0`mUfWiH?nXU2G0{wi7&=7Dp*rhKwake+&sMRtv@j=+U8+4u(v0j@XvvOfQDM&f{Bb@JUrtajMFq#pcWhat7j#Sr+Z*z3eDMl@qfZwD4I@", "^&!}bJg2yXxa2zF6XVF|coi7&GB_msJM#vtgCmZc!WkJxGzyBy#6_0cTtUa&PF-%qF%Z#?JAl<;D<fzCd75VEf<s(5Bx6e>C4a<}=$*Mb29ss-", "zUZL@L(W({!m)|D>)bn(EA4ocpJu7P*>G3|#e9=`BH-5tpi_}DN8gtzs`HDsEzrAU68n1K^nJxzHyrO?mNt96B&dlBB15CQj#cA9Z&5^VjWlX!", "SBx<$znB-)Y4h(Yt-Ts+qwSm3t9kCDJk)Y|%SHH+BUCNL<|;@cIebLEuaJF5=i@++tSWf(x`6^vg=J);e-N22knmlT;QNR6P6A<x_m&q2`!u+@", "10w^`bE`?n<x3-vrpk`7v&o!`QPsQ3&R1=tR<6QbXg<-aBH~{%PH=-Ssz}ui+nWg;acqXLOQzB^XOY->?Hh;Q*dOmXi(qIzgs<g2XWmem%Z3`H", "`ataPO-E;52St^3Xqt^wP3zBeU&pO-<5q`t!yEu&BUOxPAH+3ke`AM^<@czRUk0_yTdB2(pK8B@bMQ|zA|h_oe<&Z?k=yab(W5@{4#IflAkizS", "Rb@Ck)~hl}+P03x{s3@spLvApaoNXaJ5;zi#+NxBKdd`cbgra!)+?gCnMd{=9bG`|U%`*I4vuu4#|Lbi1b-ySy}8_LtUElN(0_f;j5SA+xI;<L", "Cs*(#8iKFjIpao`jh5tpP*K{3M`~(2JUHw{)qg5%2WLNRjPqFU$aaE1sB+F-jz5uIAIT37N^BpJ^t-yd5<7e~3hGnKb)l;5J~-@U$CFONo}=w2", "`f_pD@uZCto_&%>WnD|jSi9%d@m*=LzJaikEvp6xQOyIS9EGmEeMVf6Jq$8F4i=G{GQ2k#7f3|B8b_^h>Dd}(CZ#+4>V4`D(l+fM=obOOc5(d5", "{1x~hh6QQCR`e2g#u^4rmOq@19jRS#*8;kMX#PZZJ|%w(aAXcwYBP+9YL(Q7$+xzo+M3)BleR|&#bEBQ>>rau-P0oIGs(A3*Absna>-Mp!5;0`", "(AKknLy#MzjTw&UlCHKd@$Fn0mQ;~_#dX0vBO?p@IKf>os_KnaI`;0~1A;!@>c`<sxL{-oFRqLp#J3#pICvm)I$Pk<7Y$tb;Ajo2Dl|z7q?Vc-", "U*vU|3kDh*Tx&G&ECAaG?R;|JNYE@ZOO3KJ`FAiS)l57cr$=)DTuIBP#z!ip$m4dC41#0wVeblH81`eOk6&FImo2XE{<IRIXH%lsMWa=O<-4bB", "`d18HWZ*Wmv;BKp$1-<b$l>SK{kenW_WJGoX(xPkj(p5tc{0K~U$z(^l}zX5GUw)}UVmoFd1g*bPN3zWcyDk6Qt=O7*SkZH)XuV&NoO3ed1|)}", "4#Qp1UoC#(YXhB$PgmX6(!O1Ko*mT~gAW=rmU9C<F5+Z4Qqe_Foa2_EB%1Yr+uhxD+V^y=wyyKySD91Yd39jHd$yupZPz|Y=j@Q`WsC9dYKLHo", "J0f#X4FRJ>lWXF-DIJ{#PP1hVG(4$l3#<4ALr5Hfui&^s?<{W~YN))U286Nz31;hcu@(1M*|2THG&{EE^<p9W-Cw~xklfx}H@NHu!Z{}_NoO!<", "G@D=JqxV=!(*}~^YP_eR`CUUk29h~@%}7gg75oMBoR2>9$kWMhCTcrb0&*nRGO*>+$SO#X+cg@jJ2_oIw%u&t_$%(~GCfW!DAEqqGPG(pZ17bp", "Qreyef)<YE$eI~_@n6FZEBHh@1_sRRb79!axF5j??#zy56|a$^Wp;AGNl9~0eZ^PH)^;CB4*-oIX%+m({sS{8PFysKXrr|!q#c+v-Pm;YMzD4@", "g;_3-U^_dxs?y*M@r_b3{0jCJTHJQ3MyhHyK0eu_5k6(zqhtkjQWCm{Ks9v(KX5j}>QRNHn+oby%KjPRA*?>}ia#n)z|KRq+>_Ky3CUfC>`)Pi", "Zb{*w%-CEZ0Z`y=uO4Yk#^1NEK0RJEsWT^GSHLK%lksdw45Bc%6G;vp5G<Vg!@!F-*Z}FByLen1Sn-~5`6zAsdcTy%1b@1E75pLu6h;HMZYobX", "Y1f>$XuK@}oc%$k=-;fWWAf7-^MdOrA5$<^?WsSle=6~!Rs17$Mmp`dI*YED^P%RQE{vuJJ{#6um#Whd{zPsba6gk6gpJ8=@DE7D7NcQ@O~mE|", "8ZksQ$>AmlC28KdQU(E_hLFCw$3t-N1ICefrWk%S4OQ02pY80=rOTODry**(K1ZWypy@fGwQ*o~LpXWC70IR64|R2>-tp@M%}y(;&QoWM!J_NW", "(W_P<lLP#~u-3zdREYNFH<!naEBN$2jF?wfrAdZzgZ;9)b*rlDwxTw5r4!~G+&?(3q$4&hg?6I4gnv%V>g75$7#RL@RDpnhKdg*@bd!ge%-!fr", "{yIHhC|_Y}E~gU6Saf!`*iKo4^3GS$Wyp363GPXliC@4wGB^Xq|9D1h-;ewF(%dcosX)H|E0pkvG0+8cEl7JBqGuY;gmTUS-=)YU4Lz?1y-3^a", "B=_I@>i!7x4H*BA748ApKb<#sGLHQ!7mjDCE>L!5&C_Kk(1WuPcB^*a0=nS*A6%t=5rT8>i?QP_fM}8C9kA?AiSmZN9`PMIgI3qM%VA-&L-^4{", "M#n4wd$KBl#R&=OxI|LiNtE6t28zP>0_df=g5;%Gh|Xn6x?0J+LK-fAsNQKVyqUjOm&OrMK4u>xptQFz`ZQALW_gCJ$pb-;&v_y(M#~J@sM+$p", "AN=?a@hujBp(b1Al-HjLNeuHSSevQ|;V<VXn&;Y^W+h8w=4&~EeD3f+rM#;%3$)pqV+6yyE=0-n_vFi&qK|G9=ii+?1g5wdM)P_3Mt`gLqhRwQ", "+thD3*rnB#h}0yi)S$v~CKB@k4kk@+a_FLFTrf0?q0uuiaB0r*d^#o0RNR=16jRAjwHpClXB2F%UPRb}&p#I&CQdH!(~OTs)-z;faL;-833Hlc", "%mhv>ouVwnwR}j6G6sVbY_8!?`M1d|4EiyHo4R8^&Sfe<E~eczeHfO|3n0_i^?x$nYz(=Yy^R<!6Czz*`o||YTDRnyoinIMJiMofAxzmUiKSOd", "y4QESy%>>EVpSl<cf0N8&CKG$kEw$~`^{CgjwHdcnBcRdHI*)KRzl%%XczQv`QWS2cjj6Y3|@!3?(v$^XfGH&Y_%E)T6~Lgp2%-cLIT@A_hpyG", ">RMV3(xu|#vIh{JyGDlYqd)D{x%h)IY02@g!6mn(vc#N3>K|>{smtBkz%}Ot#mhw1-_NY>{e{np4ts<^ocf3CZSe1Nvn<W>e#<!@Oy|{PWjZu9", "M?Mo1G-J3-IUy~8IoXHRlK4Ykq?gAPf@4N9=ff!dywW!s3^AexyY2k=ujW~q5ukyf_%*KJw0n1)E43PcGnA{zLY?#R6+44jb|X8D{Ck&Ii5`BT", "TpvNaERR1xRW~9mvbQ=k&B#R-tw!5yK5)Txaa{We&D4m#ChWTTewR7ZuTqPSn!kjuaD7PsszLO@)qH5HPE5h|1jLy+?<`VZ!hB@s-ltI2P|18V", "f{qw8UZSW!MU5f9u*#d0qh={lDvgzvxujDl)v309M5PMWfeY=`=j!ICE5WZWJ3BF_Uq3+?E@EaBPmKn)V<`)qSktmJ<Tk7vu8CXm=vqIK5|0|^", "=dlhR)`N06iQ<hF?M@}d<es{;6YdMx;i7P0r<^}&$6CgSEk7X1x%t)A`8LcXdcTCoi#0Zfe=3T)kUJL@V1q9y7s1;F7tY@Cs9YU%xXHnlr&?>h", "=Q^#Y%&@-9TUndk4R+jD{YtW5GE3*f+%n-Q<nl$<O!Nk)VLS^e<d-<uo9m9mG)^96_y(L7`vB4_G7lNSnq*s?+WxHu^KFR@;P*=9gX3$wzOV*t", "e+=(;EX8%DO6p2ZHf^i;$Iz6c2j?ZOz>-1rM`r$wAMGQbF?n55lKFK=W3XN_c#;N@coUgo);HE=j!mgEtR1V-=AC%KWA(uoA8%Tv8XIhKKhm@Z", "SVU?MofNhs$IOUdYdG`a_Cs033Bl6Az<$$Xj2(REd?(kN0e2eDoobH}P26X@z23!LMUS7GiHnP(18|8&s36PeXHMFe^y0sScHPt;9Grow+hQi=", "-wOY-Y(Y6gd4$E=<dLLIGxz)LmTz-Q_n7DA;8VqkAb&74X8O@ZX3j(kZZ4ZT3d*^~l<zG02>x4yFLjoFqRW>d(L}~?6^$ZTSMxdXz%(SWX2y|U", "WtjtdW@1}}ljZ9oQpn4pb~-hgm(2oyv<aADv$HqdKBeTyjTQX2EWBXtHdU0j@h!+IY87o}3_d2igRX*Rx{B?CmOB*SQzbbu?V3kyUQ28!z^+7`", "H|`R=(x4r($8PPa>(q(v=5Wsofg9D@iC@6HEBTa0M$8}S**^T)><N4+W<2NUiJ0%A+{bT`E{N89TJe;|?2cz%$UgHEc1^R8T4gcdkgH*?xD7KJ", "ZN$_^+}moEmoOX)YJ)tXZz7I>w?BWp9n2!O_#~ycf2*`B+7x*qnOE$UQzdOKQWtCm6-#jpdnx-o79Mdg61?Kae3OuNDp!p9D%0uxui;xYc2YMs", "%*H?$B~-+{ubr2^%<A$ORi8fb$m`YPZM%~PtUH)R6{#{r1v6r@!duci904I;3r;1tm3n)o1$S)l%MUgh(`sEA$7ip_OVltc*Aw7tdC?<QKe8vs", "@IS0JKJz`K`^R(Q)mvWh103m&m|RePF%^jkUoK6ttaeX%&gMGL2W(gH7g}5fw6F`ZHor5)bQex9ewG*%d82M$jT>BcPpht3YOn_6*GLrc1}FB+", "WCKMvtNB4gb3R@@bot?3Hzs1-u3ow~;A=3KX{e9&?Tm4|o<hHlJAPc56a&M%2lEQ*$kfYkO1pjYIyl<DU}OAJ)yA&d;Z{G49#GN`K2wt}IfMAo", "^m6okCvO^$Ai{g4?#B<m*VCpr>ow|!AI`}2?M#!BEQc^iS-@m=Rt5#q9fjMqQKT%OLrGPw^D3&h`Tm1FuTjy#>F4A-^toY_0Dpiq4H}8~jh3(G", "cEPM2DuhVv(V?CJvsL`IyGSu2Y>3NG7`i?f(!k6leg5_*7mle6r1e;1>KwtKrK*w!_()lis;jgsEUGt`)%vMfxDzs_gv_KnRUn<ojFgWxW?P4b", "M>A}HBG}rNBg8F@1&ISmZ$!MyJZ)>YS1#WQ&-G9+;8+~$qGy`hub`)a06RUdhnUC9la?imMVDHbyssETS4ab~U1qtCs=Kz_`?WmLoyM@5{B9{c", "+bw9ph?RDM$(tRi8+~w1RoVw?yrsE`##T{m!(~Gr5{Bt5mL#s)G5qa%>h~18Szu|({3Ug$2hcPX*``>LF4Z3fT!Ti-XOn$bXU^k-)r1E&Vq$!-", "D9~!zi9(G9Ke0&@qPr`0j*S-4U3KWuJZK9pXc|I}4#F$CqbU-`@*1qcB^`-)DA|Ly%WZm0sSII8MSjfpZHY6ZEA4o@Emt66AWE2@TCB~;gfwd=", "t0~(f$m7jMKh1`$c1?D01Ij(zkO89a7fQA)xrVFZ5DbnJjsUi2u~{e#9e5C2nYNW0d`vaF>gd*X3K$!nqu195!&BKi<|9R|#f5-b#jEZ(KrHeT", "fSiXSs?#rK4Er2RRP>o$)+uYe-IlGQqSlU!UD<Q>A{I46i06E>{Q+t!O?Q!FC8y?HV(vn6P=mEa{nr>3tND#;ii+<B2uG;<p$<y0hmhS<aIu*=", "^bhJXXll5@efdlucy=|Ae=_P)n6_@!Kx>k{UkS(Z4V-Z{9}LesS69ZbZhf)iC7{Y86C;E)lywUJD!+qIL7>KAZKRJXXwleRcn4aw=<xfz3&@F}", "m@Zxi9f=wD8muNR9gSY#g!4Q(Kh(X<9k71DCakg8G&%pM9vw!&I(8f$X9j)XVT1_h7|{^#qh>XSr#=r1&@}gvtn1F@rOrap=RBUn8aGyb*x=D4", ";5g0p$w<}@)R<_Psw^^$vm89Z;nuYuCqD3r=sE0d5O7>;3ApT9$TUOxOWZjh{e!ffZ<K5yQ>C~Eni<FPF>$sktQU24F&%)bBUrA}gZl?yu;;ec", "{Hd_xl<@aeE3K8=su9phy2te^UVD+JJ~-_|Om%+(Jbz&tBzB>zi}NE`9UPo?q>UN=uGAy?-H+n(b_(t33cF(b>g^%eI@NV&+O}>uF{($0f)(5F", "ZE5446!X|u@j2(SJod&pEzIqWRb5>b^BVPX{T}UCF<)eK=)KU<4QFg<8ZZjvE;!LkV=?$RAJjjZJQpF%59W);s`sMA%p2-8{b3zni|skt5WA-a", "it6XyedQ15og{xeT<%~U{=$`Atc_L>2sL)lS6Dpz%;N>pS-~eEO}=|F>I^jNjYn&F2^rw+9kCpCS@mDaMpA9V`C))|c@`LI)bPL-!@&obaP3`D", "mg3G{uw~Tn!AV`tn$T@otAvN7T~Wf!XIJ#mw>XS%_2u=<-Idify9~?EBuLgNn<H75VSJ4jShs6y=pDn_7*k4}6IS!Di}+2613+JMBgAOIVB*L}", "OXU_Az|{`ed1b?WJD5}k0P(5ihHsf#ONO;z$Df|2=fxZg$`haippM;NR9Q(OvkWAIz}t7tWTQiD(LL>$@Jxb09kjex-$-`g-1^w&JKUHXI5Wz(", "Ir9qs)bLA47{B>Q6M3EIv)rnQ^9i-0lFOU{7Wka6_lMi4ZGwKdfPfr)cXw3WPaN;VLW4DzRqv9J&y34Bs=I3Mq&~iL?W5{>1=~{|eEr3P_Db!*", "o;e%vCAe&1;#0!qb8N#8IpQtb>V0rAG7iIY;oVLGkpO83ePCz_zPSyKeq7&Nw@ZAHE+ba=trvzG>gD<3>2g6%SO?cJc5T_ak4uJ(dWL1$UmC4+", "oya9PtTJ@uG?CbW16d??BzGfs6XBm<ADbN;y;7Ery077$J33a(?b`3KXlRYy!?7eTehH%Rr#BivS}UmP_=RqP0bVdfsM(EHORdkd^IGGvGL3;P", "287SNFMGk+7>bnd*-@bhc7k+k8Z}sicnDgeo7cv(_piI#rM_NwMd1xeYcxCSVXVrOSyQ{1G&@^AWOAZkqhpsBKN_|%)R}`+mSkwOP}`F8>}XMW", "mWt~JnZv@JuDKzteB!^9w^vd^H6{+=YKLU9B7Zg1PP$ZS6N;yUv@m0_g`d|NZaZSXL*5R>kmHB!sW2%s)N2Bnhh(m#`r$43b1_{^hfXzTTV3}$", "HHPh0hvQZ59jZvvLq}%?acrpU7=A!bonli>vk%Du<A-c&Ar!!`@6*mh6z&F|azyxYy}_1EjdvFA<ra7bd^INFLidZtdVV(h)%<%JsaaD;GVk&<", "Yk4Y-SD&_vxQn2=dM^u~VPDBKRGAvQ=E!$B>7tnAQ<f0^`RB3xas2P2KZ~=0a@>2UvM;29<M|*@ETR2@jbv($n?>b@(Telzcz+q_1ekal<3xa&", "8?PaXG>-h)qwg%9+So4q(T8>n3!bXFx}e)z(OqcjS_7v->O?&4yPaKfaMWR3bH1*rH1PdZ%1T;*Flj30q5K7cV(%#4>i4M_(RwEb?GHFQwQ0zN", "haTO|YX)%lZFji*sM|2tmc7R-d9u4)Fs``=fr4CbwFdRX)V0y8)z-Du*8}mlH5<v55dNW|{A0GZD%M5OL+dQ%0XcBh)5haPKaFH~Khhe)-Hz63", "<(3_w$!9C9uaSH?ix};X(lR&(e*phL>B}GW-PqMnaztvyo%(iv9vXB0Pa4Ss;DhK-3N$9K7Ilwl3H}f}w7RJ?!4vs)AnbZ4$KSPBA09ss$n6Aw", "TL9Bd%Du@uU>J7NXb#07-?Pq0@t{A)@v0xkgo=eXDQ;pZif7vLMHIkRLI?|@{x3O4Zd=KMKJWl|spUe<PzN)`Rse7hylTc{rKPy>W=rfDSa7{_", "h_@ngedoy0V0J*(Z`J%Y8wfN4vl<5VojD<-XWsJOwEMxTA)Xp+?1MZZ%b&iUHwN?9dHB~js^{WQIRa(@T8)%zGAt~LxwRD=WU=CR$h$X=3p@BO", "mGD04MC7XdKLb25tb3?GMM2&F^ZiE5XFtNtAeotGD`P}Il(!t8+15kDnTSH-rsd_RZ>jbc^;sl#us(jU#;ZHelw{!tT(y`r>yk7ESY~mX7Rrp6", "o<Xbw`1P<fFx|a=V?pO}^SIDB%q8&1PGdmH#L2)kM#^(zH`gbv94|&BqZlbb=kxL}TwHzqe@S)84G=tVG;gQ978SnU+$;D;%$&3LORQ-sqZ11*", "8Tt9o%ip6AjcqzLsyuQ)h-eHqpS|8YYsM9s<(yfOD%Xw`Y$imvkvF!d28&^sE|wgeiq=k8)UlzY8wp9S#))~3K+J0lVl|Fq;Yfj`eSfF=B5mhd", "(rMdL&`YE!)bG=v7oCU-#2w`ex%R5=Xqmz7+^jC(tCttkv)9|ks>Yu4u9(=-UH-sPBs7<$=iN50pFBUlkcX}Fd*{SIpH_JL`vWbP<S6|dJVuc7", "XH1h3Xl+Q)6wHs_nVFZL+Bcu*;&-_{38QM_F#Ers!_ITzW}dOKwL4?>+uLGov8a5wbL{iawKqGCbLs}J?X$f5-*0n+`iI_FdHO<Nn8Eej_6gqR", "4d?DbNf_tqpuw*+Ny7IotE<lGin@Uhm25_mOsy32*(EY?64{R}b<Hi#guV~8`kf&A^QuOGdz!k*Flf&ER#=rA6l@CqqhTVLw~Q8$<kqWFHkWUQ", "-D>^2ok0cei~;jp@v6oyw!CT4l#l8f!&qc!%}#^*TXC#;#om2@^Vu4WO8~QlGd#}hW6JAlTd<bZD(WKK=MhY*uAs^(JefEqQ0c9nYaE?jrP%^(", "%;$$M>;>PY)^7KBWDz5`$;vW{U}X#BWp>DE*Cv@+%$y5VA0Wlh*v_2s+sPr>ZO@%%^bc77-K(w-Z&giw`cp^x2l^4mZNln5I;D%(kd0V>q)D3{", "k#0Z=LM_g1$<28hWHF&JJ6<mh($&`vzG|?Xp<$KJkJ#&Wny0I(=gEY`(|GbHZWY$RjXjPmG=sKT&}fd>S7}X-c}HT~n^T{6KSWj`Ojpr}e?8l5", "8hCcDmf_(MjeHm8ejsTiXP;4?!K-;|caA9W-hMT;m|A->;~BQ+(#~5S#nEc9iA9CQ{BW<)4z?5g`GD3FuBcM0|3@bzgvIKt{q%;f@}wJxKb@*v", "rvks2tu2Wd`H?ZXrqqp+yVy9eqL@o)soUL}TSxQDAIuy<&mO55XG`h$d}s&9F>Tz?j_c>oZf4qBz7kZa=7T&0guUSZ&f|kbuG(j3`PD2;VXXc9", "tG4{^GVd3R78z}{%JMSdIGKQDCVO;mz|n^%j?U*6mbJ`T+w)rS+=9REQ?c6;CHx(S9g6o4Xvb@PobMgF{o8&W<`3Cq_CL@|G%B@oImFBY;F~FK", "{@7}^S<H4JMbTnAEBHgTc1I(%x;bR*v4&hN9e~oKqY~$5YTI+iz3<-#iCGO%HN9P;vpU+W3wQ`>8eN39M7IsM@8+uQPrSv0B7kGHcZP9cy_dXa", "1d<NN5xlHv(N>GbWKM0FL^eAKt*F>Tb_PA&m>D0jrrcehy6;k>wAdotur!k4$7h3K_xsA+9Y=E>{!r{(FFwU8$e4-<rl9PHbnjMsG)_w8j*o|~", "D($cXEyeZ785+meQ2wE#arcMbdOwKhsTi4t00$gDY@DzSq_QkW$1+{a*i6qpsyiZ4GcvV1LoNX<^`(QJb#WOdD;gRl&mmnxt*mJs6Eg;={Kl(3", "T&t;-?op?0XO|h2F;4<!6P&x&2C&Ni*wT+2IjgCJb%h7p21x%#{Q*b&S8<G^Ki{s}Z*o^q<2Ij>YU5%4PmWho4IutBscpl@`#$i7SMe>%bmRHQ", "vAD~Uy{k+bbVA019KqSq2XBVi+6&}o9jNHh%<`wlgW^E&`u5u#h)A3H*Nk+tpyeHeg-(qf9gzpKH;`ge#dd)=i^dTCc*|iKkGu>0w6_4!O@2tH", "`)-Mdek-=rCJz}lg&gr;V^%bq=3TbdSzWluz-*0;?md+s7_VR-6l^j2+%w2)UD)8z@X`+0bj-MTUt?H1yU7pO40bWoJ=}JK=;zs91I-S_RM)v_", "2<+i9ytiZcviq0EE3~A)cR%RdxHb>Gwd3}<eEP#yeKxM5>Q`-6%IfW^bGk(^iIvoc5!g<1?0*IQ!;ZvOgFs>Cz2La*hKaD2Ja@R!ZH*N58d(Eh", "j?X0ujJ#!zkeRX_wc_E}og`|{3uAUhFQXh9543i9Xqwfr(v5<gjB2o$G;3Zpein6@WjmNx*;9Dcw!g;gA;ZdwRs1hT!rKt@n8Lw;tj~=I-4*+x", "!$V$PYcEGWt>*~Q{{XYacmT7+Z$8lQdR&RHSOs$#ZzOHRqej4MN!x;cWw{3ChC9BBd8@`n7^1Hp)LQJX&S@o#72_=oj*8hPqSN$O*MnxSsjcUt", "pP)p{jE0QIuG={!scrSZ?JLFx7R?8PI|JXfA9I|R2PD+I=E7&3LkIYP>s!dFWO8I{uxiRjJOw))EBIneCkG|)?!&DI$_(={w?pwp#oh6&prQYS", "YQ=12!wo#dXAL?h$>HJ0KJy{L2l|6f(|1ixyyF1uay9i59V9f<%PXy;WyXm6v7duTAchSVmODJ>P*m~bb~H<40PI6piv9y9xYk6+rz?#RNM-V2", "g6BnDj5LIH9Cm^~u(<684H(>Zu&c*wrswD#DD4GZw;Xo*>RXi$0asT)P9NAiD!RGjbaDKKs79jvlKstHe;>$3MeSo!X-@2aqfSRxea5W&#((G7", "j^6{0h7i+VP4nbFJ7WV+QO?8re=#l0j;o4w=hN(Szif0g1)lf6%Ma)9F-EH)--I-6TGg-JhU9IBr>g#A3)T@#ZkEO)vG<toU1>-Agw0jaRdo{`", ">@M5$V*L0Bb^@-l14zfrBeAV)+dF)xhE;XJ1ks!w81f99?Pf<RLL8L1%MQq2b$C3muy|ah-gShoSy|Q+^Q)>g*P!!SIQP?|pBljyTb5T*@bz`F", "rQ|teYuhs@n;pLE@t8DIemxz6p{OnX!z?X%T&sU_Xe%^^dGm67tn=qaA*9ssB(@#Qla9jd#Cxw^-?vwkPEhRi01XUg#-2|B`g-cxox<Uh4cw7N", "6Ayc4+ZSO+(>2l_g>#L0g6qavTc0JC3f(J%EBS`#_WF3zHwJi3KTEC;Zv!=_`OL768=G@?yN<ls7fR8%ui+JG>(7{4LD9yo>)fNW@O2VUHHi2;", "-uV5)wt{0lE4A*s8A}q}LD*kTVy~~0c^0eq(@Qu*mlsEN+$8D9k?eQUWNzBzuD%nA*lI5+;+Ak)+Ca+>aqHW*ocj&iPMm@K`YD!o==0fOHI!*D", "tG1ob%vos@;SE`l-s4!7T<M_KXb5Sa`6@3kj>Pv~<cDvj?1k$J-TT7$-;>6vgL(OO7o{yU$r_$KJ&x6uC&4V{(SK>;TbH8f<Fn0H-Z*Njo=WRS", "Mn-^Xp267dW)9BxJ?nWOzC%}2GwI&DxYia&A9(bC!KAurSZJuc=bJN@D0ZR#JSVqv$nfdhq!((k8ZtRyTa@lX)W`k$NIufKaEKck2l5SB_v`ED", "bxd)g9)8p{)5hbrpd<Qt-wjrg1GA!zoU)+o%!3DD$7m?s(T8U@t_@IFH5cWp8S?VvxYMzXY7BUP$A+9lyBd2TH3eQYLhK!wSAB8EpLjz~gs{UW", "gISg}N9<bJir2VrLrD7LNG`Z|UNXM2zPw>A@b%*g)%+)PUE5wCXO4c;m!X6Ku-}`uU9~8@w!xzCXEWamEBS7D=6l_=xPBge%ob#^jz{sfitF(0", "UK`mn<;v<*y1J9O4=8^o@%>fz1+5z$${MbG!t!RMxyv(C@24!KJuYyM#;~iY#73U)S5*3OMBM!QT&cFTYhkYVak)*~Etg(#>Xez=1shd?gX`+*", "2iq&H#Z5{Tm`6Yp&gIJS38q=AP$XMQqeM5Uzkuu0878%AykViQG(bu2U3~E%!HPezO8)A)hYvAb+$j6DsUN^ndHjD#?_b^xc|-Z$eMD#<;2-V{", "(;5SJIMs*x@s=91419WeH6}!8Ou?cGnFrshzU9P$gNH@o#$+Ere;hSSI0s=h|0A_z&!-)n<F%F5ANS+O$CcI3wnKwchNSbX#BrmSc-3PX7k2u1", "VVn5WeZJm`ec_oMC5Mo(X=tVjyvDjMnLK9CmMI+2as7}3Z=$rS`2LJY(HJMVyfAcN-5-7&x57q^)d$9_HHfAVI!X7K^F~ySBq!`;lTJj>&<7|@", "U5V~HKKp^BY3a@`1k8whk)sB9B0%3<>>9%v<IoKnCKD4?LywFN&izXpU&~_>HDtFbxuKwzwIfJ(69#zUgF~*{O!B0bq<3O9j{I|Bh3{dYMKXq~", "3i8IDpNS>7S(|KgO~BCuaUEK+gv7exC3MrJZ``uy;d_q%Y0Cd{62#1SMm1~48Y!{A?k_3ZYADaF8Y{94HGwuJ$!Ih+g>!Fsiwris#1Eq%KN2&~", "|DgDne~q@>^!NK5?~4C%-ZY1WV`17)jLn(C2CS57qY$LW)ra`k-@E&e<yXDk;TnQuAC~G^+UuoDtWVq>t+EVhr@2Tm{ZG6f{=90{(UOgIK7p*T", "t~G79XRXGZJ$TcH2^tIg?OR7<1)OLIg#I2hK9jT0=iK~nU8;Y#FX}XfjXPXv2$B7l@9q`Vd&|$V&f`=2VPhI6&jXL2=suZ81C~*-7@sPLE+OaW", "^K<pX*QLlT&-cd%`e*a@hx3l$zYXW@;%EG>uj}JjeqZDHKA0~*t*H$NyMFj`e*X*JFURl`F#dRGe;cnpv5CfrLVD`s2!93R<aVQrU`AgwIJ>M&", "r8sM6wEym|LfJbVyGLv}+U+>o&nb0wU&jtXpL-6-YVo=HvEAERKi8sTc$oewcMtXHYOnD>wk9fc(+1*g54C<ZY1X`Iy*UOTS5R)Q&#!tnx&4^a", "-27f0&f?+O*rlH4$80t6;1Q>sE*e5)@i$(68fnw>ecj)Wb1T2m<3e`#YSndT7XiL=>%2mb4)5=Rc9nd;@K;ea2lLCv*1OK)e#31aQJ73fIHR37", ";Q)v}dH0{gHqqJ1Lr-lQ;<udQ>D!z0=gj<e`om8}Y&BxMXqmm+-F|Po(W70C8>22%x9@|pd^-jI5BD~WhMv1=9f%u^9hLtNTSsRV4P`j&BUe{x", "?)WzoH-84=cQY0Mc1y1>wV}m?9TPJT?jZZaiFz?C)V_Z^;!X8-491?$t@Xe(QZ<FGeXRz*YYW#TkHbZD)V_ahH7Aj0*#?L{T|)M;Cmc%c9gs7~", "#)oG^m^CI1{BQfYguomjDdYHttoQTaBx~z2?xVGzVy7%K&Wgl`Z_kacdw$-(a+TKzYl{ng2-81n<4zy2jw`RqH$6N}t$#<hJRfL(#@B5$h7Yu(", "fSc~x<iDanq4tB1E<dPh=Ob595*mAtSnY&=$aXXOdNHC{gZ2k&2i$hBYyFt)G|mimjZ!yun17BNbqmyZL42OI37L@NHxQQLsdaXcQOrm&F#oJb", "U)he${y;d_gFtqY&R1&V*e`F6hPnR{K_?%u@(gS{1Uzdi_SS0ZAJ2Kgqxhf6tioe$F|hu@raKA9uB7~GS{lO+)X&#faif3L)wadpInF;017@z#", "X@ALM27^dPhI5TXzhf3Pi_LT9xNGEd(O2zw%xDUDa>^Qcsb?^*kbK1&YMVn<*giS84N(5E@t|15RI#M+H+>ejEGjL1HA{0RYsi^SWuto05Y3|3", "%M8R*=eKv`b06u8>UsLp*m3^FaX2|RjD^umuO4Gp)5fyCVEfPgkbNiWuS0`b_&&IQk%R6SnC)lTZW<2Gu*Bf$h7%eFaiTXJRnOT!<N48JW;k}I", "1=ZU^nZ32195E5Dab!aBzp}2fz#Jj0r#yB`<BruayuLMOH0;M@V?T|J*8j!FuBQKv|DSy3|M8^1|NcLb*zB&~!S&$2I+)R4v6$bsp{Ob3a6<cI", "o@Ge>tH~>?*WsZy^kOa5^tE>3llcEk;r!)w+R^dZtqh#Ov^zc9?I#uw5^}=;CGf+x9p8`l;L;G!p!0IN8bi-zXU)5kZaX}q^48-;M`phaqzov&", "Gm8MziJ5~%KaS3Cyrbv5K4<}FsxqgK%o;V3_D2hB(Y401Ul*=GdGcvv*wSr-wq*@uMKFe)!PqZH8p~Sot`9#vu-9?gOCiF}w4G|Z4~`BFvF^QE", "l`f-Y{P~iNN1r%84B7Q&f3~}7y!|)?S;vR*yJ<}xe)+|Y^1EFB={~-E;L)=4)X$9^p9$C1wVqx7elus}G;6W0bH`zhgk{1Sw8T}~GLfSzMv&PW", "#ymBJQysc%vb$_FNL-m3plR<T9bHLX@bRZTe&luwU-8FotoI|e$7fv~*~;<s8uR<{6DBkM)zsYmeIfi$qE}Ebv8tUBbZ87!=|4YBvcp9E<Y><y", "|H?Eb>BkKVvK;xZG=?bAe^*|92W%r=^k_u*Px#bdpGTj#aD{{E!Paj-p8cYWe|FTo*xdL`ZLF}dno-)<`7g(6)Gt5dtFO*gKddxoS606U4$gB+", "(=*!|&4jAz)pY`bp$)k+ecbb5vbvIehK#m3i~??b_l-6%Jd*kt4Q5aa)@Vtj+YfjTG+66iY=Nvs#IAT@<MI4z{z|&pe)U~i)LyQ&Dm8}4^Df%c", "=Ho_*^h|3n$NC<RsgBnFL^}Z*SAXH-`;g#QU2*@zu)`Yp3?1hN5C3rU", }}, 672) local ANGLES, LEVELS =portalTables.angles, portalTables.levels local _ub, _uc, _ud, _ue, _uf =math.floor, math.sin, math.cos, math.min, math.max local _ug =math.pi *2 local _uh ={} local _ui, _uj local _uk ={0, .060, .125, .205, .262, .335, .396, .485} local _ul ={.034, .068, .17, .37, .58, .85, .955, 1} local function _um(_un) _un =math.clamp(_un, 0, 1) return _un *_un *(3 -2 *_un)
end local function initColors() if _ui then return
end _uj, _ui ={}, {[0] =0} for _up, _uq in ipairs(portalTables.colors) do _ui[_up] =_uq +4278190080
end for _ur, _us in ipairs(portalTables.inks) do _uj[_ur] =Color3.fromRGB(_us%256, _ub(_us /256)%256, _ub(_us /65536))
end
end local function PortalRenderer_warm() if not portalPoseBlob then return
end initColors() local _uu =Inflate.open(portalPoseBlob) local _uv =ANGLES +ANGLES *LEVELS assert(buffer.len(_uu) ==#_uk *_uv) for _uw =1, #_uk do local _ux =(_uw -1) *_uv local _uy, _uz =buffer.create(ANGLES), buffer.create(ANGLES *LEVELS) buffer.copy(_uy, 0, _uu, _ux, ANGLES) buffer.copy(_uz, 0, _uu, _ux +ANGLES, ANGLES *LEVELS) portalTables.poses[_uw] ={edge =_uy, paint =_uz}
end portalPoseBlob =nil
end local function PortalRenderer_grid(_uB, _uC) local _uD =_uB *2048 +_uC if _uh[_uD] then return _uh[_uD]
end local _uE ={w =_uB, h =_uC, angle ={}, radius ={}} for _uF =0, _uC -1 do for _uG =0, _uB -1 do local _uH, _uI =(2 *(_uG +.5) /_uB -1) *1.22, (2 *(_uF +.5) /_uC -1) *1.22 local _uJ =_uF *_uB +_uG +1 _uE.radius[_uJ] =math.sqrt(_uH *_uH +_uI *_uI) *LEVELS _uE.angle[_uJ] =_ub(math.atan2(_uI, _uH) *ANGLES /_ug +.5)%ANGLES +1
end
end _uh[_uD] =_uE return _uE
end local function PortalRenderer_opening(_uL, _uM) if _uM then local _uN =if _uL<.079 then .055 elseif _uL<.148 then .055 +.70 *_um((_uL -.079) /.069) else .755 +.245 *_um((_uL -.148) /.060) return 8, 8, 1, _uN
end for _uO =1, #_uk -1 do if _uL<_uk[_uO +1] then local _uP =math.clamp((_uL -_uk[_uO]) /(_uk[_uO +1] -_uk[_uO]), 0, 1) return _uO, _uO +1, _uP, _ul[_uO] +(_ul[_uO +1] -_ul[_uO]) *_uP
end
end return 8, 8, 1, 1
end local function PortalRenderer_state(_uR, _uS, _uT, _uU, _uV) if portalPoseBlob then PortalRenderer_warm()
end local _uW, _uX, _uY, _uZ =PortalRenderer_opening(_uR, _uU) local _va, _vb =portalTables.poses[_uW], portalTables.poses[_uX] local _vc =if _uU then .073 else _uk[7] local _vd =_uf(0, _uR -_vc) local _ve =_um(_vd /.29) local function _vf(_vg, _vh, _vi) local _vj =(.5 +.38 *_uc(_vh +_vi) +.105 *_uc(_vh *1.517 +_uS *.37)) *(_vg -1) local _vk =math.clamp(_ub(_vj) +1, 1, _vg -1) return _vk, _vk +1, math.clamp(_vj -_vk +1, 0, 1)
end local _vl, _vm, _vn =_vf(#portalWobble.edge, 3.3 *_vd, _uS *.31) local _vo, _vp, _vq =_vf(#portalWobble.angle, 2.7 *_vd, _uS *.43) local _vr =portalWobble.speed *(_vd -.12 *(1 -math.exp( -_vd /.12))) +.65 *(_uc(.74 *_vd +_uS) -_uc(_uS)) local _vs =_uV or{edge ={}, angle ={}, radial ={}, seam ={}} _vs.p, _vs.q, _vs.mature, _vs.early, _vs.blend, _vs.scale, _vs.turn =_va.paint, _vb.paint, _uX ==8, _uW ~=8, _ub(_um(_uY) *8 +.5), _uZ, _vr for _vt =1, ANGLES do local _vu =(buffer.readu8(_va.edge, _vt -1) *(1 -_uY) +buffer.readu8(_vb.edge, _vt -1) *_uY) /170 _vu+=_ve *(portalWobble.edge[_vl][_vt] *(1 -_vn) +portalWobble.edge[_vm][_vt] *_vn) *.0001 _vu+=_uT *.022 *_ud((_vt -1) *_ug /ANGLES *2) _vs.edge[_vt] =1 /_uf(.25, _vu) local _vv =(_vt -1) *_ug /ANGLES _vs.seam[_vt] =_vs.seam[_vt] or .72 +.023 *_ud(_vv *3 +.35) +.014 *_uc(_vv *5 -.65)
end if _vs.mature then for _vw =0, 13 do for _vx =1, ANGLES do local _vy =(_vx -1) *32 /ANGLES;local _vz =_ub(_vy);local _vA =_vy -_vz local _vB, _vC =_vw *32 +_vz +1, _vw *32 +(_vz +1)%32 +1 local _vD =_vw *ANGLES +_vx _vs.angle[_vD] =(((1 -_vA) *portalWobble.angle[_vo][_vB] +_vA *portalWobble.angle[_vo][_vC]) *(1 -_vq) +((1 -_vA) *portalWobble.angle[_vp][_vB] +_vA *portalWobble.angle[_vp][_vC]) *_vq) *_ve /12 _vs.radial[_vD] =(((1 -_vA) *portalWobble.radial[_vo][_vB] +_vA *portalWobble.radial[_vo][_vC]) *(1 -_vq) +((1 -_vA) *portalWobble.radial[_vp][_vB] +_vA *portalWobble.radial[_vp][_vC]) *_vq) *_ve /12 +_uT *1.9 *_ud((_vx -1) *_ug /ANGLES *2) *_uc((_vw +.25) *math.pi /15)
end
end
end return _vs
end local function blendPaletteIndex(_vF, _vG, _vH, _vI) if _vF ==_vG or _vH <=0 then return _vF
end if _vH >=8 then return _vG
end if _vF ==0 or _vG ==0 then return if _vI<_vH then _vG else _vF
end return string.byte(colorBlendTables[(_vH -1) *#portalTables.colors +_vF], _vG)
end local function PortalRenderer_pixels(_vK, _vL, _vM, _vN, _vO, _vP) local _vQ =buffer.readu8 for _vR =_vO or 1, _vP or _vK.w *_vK.h do local _vS =_vK.angle[_vR] local _vT =_vK.radius[_vR] *_vL.edge[_vS] local _vU =_ub(_vT);local _vV =0 if _vU<LEVELS then local _vW =_vU *ANGLES +_vS -1 local _vX =(_vR +_ub((_vR -1) /_vK.w) *3)%8 if _vL.mature then local _vY =_vU *13 /(LEVELS -1);local _vZ =_ub(_vY);local _wa =_vY -_vZ local _wb =_vZ *ANGLES +_vS;local _wc =_ue(_vZ +1, 13) *ANGLES +_vS local _wd =_vL.angle[_wb] +(_vL.angle[_wc] -_vL.angle[_wb]) *_wa local _we =_vL.radial[_wb] +(_vL.radial[_wc] -_vL.radial[_wb]) *_wa local _wf =math.clamp(_ub(_vT -_we), 0, LEVELS -1) *ANGLES local _wg =_ub(_vS -1 -_wd)%ANGLES local _wh =_ub(_vS -1 -_wd -_vL.turn)%ANGLES local _wi =math.clamp(_ub((_vL.seam[_vS] +.072 -_vT /LEVELS) *8 /.144 +.5), 0, 8) if _wi ==0 then _vV =_vQ(_vL.q, _wf +_wg) elseif _wi ==8 then _vV =_vQ(_vL.q, _wf +_wh) else _vV =blendPaletteIndex(_vQ(_vL.q, _wf +_wg), _vQ(_vL.q, _wf +_wh), _wi, _vX)
end if _vL.early then _vV =blendPaletteIndex(_vQ(_vL.p, _vW), _vV, _vL.blend, _vX)
end else _vV =blendPaletteIndex(_vQ(_vL.p, _vW), _vQ(_vL.q, _vW), _vL.blend, _vX)
end
end if _vN then buffer.writeu32(_vM, (_vR -1) *4, _ui[_vV]) else buffer.writeu8(_vM, _vR -1, portalTables.nearestInk[_vV] or 0)
end
end
end return{warm =PortalRenderer_warm, grid =PortalRenderer_grid, state =PortalRenderer_state, opening =PortalRenderer_opening, pixels =PortalRenderer_pixels, ink =function(_wj) return _uj[_wj]
end}
end)()

local RickMod =(function() local _wl =Vector3.yAxis local _wm =Vector3.zero local _wn =Random.new() local _wo ={} local _wp, _wq, _wr =0, 2, -1 local _ws ={} local _wt local function _wu(_wv, _ww) local _wx =Instance.new("Folder") _wx.Name =_wv _wx.Parent =_ww return _wx
end local function _wy() if not _wt or not _wt.Parent then _wt =_wu("Проходы Рика", workspace)
end return _wt
end local function _wz(_wA, _wB, _wC, _wD, _wE, _wF) local _wG =Instance.new("Part") _wG.Name =_wA _wG.Anchored =true _wG.CanCollide =false _wG.CanTouch =false _wG.CanQuery =false _wG.CastShadow =false _wG.Material =_wE or Enum.Material.SmoothPlastic _wG.Color =_wD or Color3.new(1, 1, 1) _wG.Size =_wB _wG.CFrame =_wC _wG.Parent =_wF return _wG
end local function _wH(_wI, _wJ, _wK, _wL) local _wM =Instance.new("PointLight") _wM.Color =_wJ _wM.Brightness =_wK _wM.Range =_wL _wM.Shadows =false _wM.Parent =_wI return _wM
end local function _wN(_wO) _wO =math.clamp(_wO, 0, 1) return _wO *_wO *(3 -2 *_wO)
end local function _wP(_wQ, _wR) if _wQ.skin then _wQ.skin:Destroy() if _wQ.image then _wQ.image:Destroy()
end
end _wQ.skin =_wu("Мембрана", _wQ.model) _wQ.image =nil _wQ.bands ={} local _wS =UserInputService.TouchEnabled local _wT, _wU =if _wS then 148 else 202, if _wS then 180 else 244 local _wV if _wR then local _wX =pcall(function() _wQ.image =AssetService:CreateEditableImage({Size =Vector2.new(_wT, _wU)}) assert(_wQ.image) _wV =Content.fromObject(_wQ.image) local _wW =Instance.new("ImageLabel") _wW.ImageContent =_wV _wW:Destroy()
end) if not _wX then if _wQ.image then _wQ.image:Destroy()
end _wQ.image =nil
end
end if not _wQ.image then _wT, _wU =if _wS then 72 else 96, 96
end _wQ.grid =PortalRenderer.grid(_wT, _wU) _wQ.buffer =buffer.create(_wT *_wU *(_wQ.image and 4 or 1)) _wQ.lastPaint = -math.huge local _wY, _wZ =if _wS then 6 else 8, 4 _wQ.vertices ={};_wQ.cols =_wY;_wQ.rows =_wZ;_wQ.pending =nil;_wQ.state =nil;_wQ.geomAt =nil for _xa =0, _wZ -1 do local _xb, _xc =math.floor(_xa *_wU /_wZ), math.floor((_xa +1) *_wU /_wZ) for _xd =1, _wY do local _xe, _xf =math.floor((_xd -1) *_wT /_wY), math.floor(_xd *_wT /_wY) local _xg =_wz("Полотно", Vector3.new(.1, .1, .012), _wQ.cf, nil, nil, _wQ.skin) _xg.Transparency =1 local _xh =Instance.new("SurfaceGui") _xh.Name ="Рисунок" _xh.Face =Enum.NormalId.Back _xh.AlwaysOnTop =false _xh.Active =false _xh.LightInfluence =0 _xh.Brightness =1.0 _xh.SizingMode =Enum.SurfaceGuiSizingMode.FixedSize _xh.CanvasSize =Vector2.new(_xf -_xe, _xc -_xb) _xh.MaxDistance =1500 _xh.Adornee =_xg _xh.Parent =_xg local _xi ={part =_xg, face =_xh, x0 =_xe, x1 =_xf, y0 =_xb, y1 =_xc, pool ={}, used =0} _xi.j =_xd -1;_xi.row =_xa table.insert(_wQ.bands, _xi) if _wQ.image then local _xj =Instance.new("ImageLabel") _xj.BackgroundTransparency =1 _xj.Size =UDim2.fromScale(1, 1) _xj.ScaleType =Enum.ScaleType.Stretch _xj.ImageContent =_wV _xj.Parent =_xh _xi.label =_xj
end
end
end
end local _xk =12 local _xl, _xm, _xn ={}, {}, {} local function _xo() if _xl[1] then return
end for _xp =1, _xk do local _xq ={} _xl[_xp] =_xq local _xr =if _xp ==1 then 0 elseif _xp ==_xk then 1 else(_xp -.5) /_xk for _xs =1, 19 do local _xt =PortalRenderer.ink(_xs) _xq[_xs] =ColorSequenceKeypoint.new(_xr, _xt) if _xp ==1 then _xm[_xs] =ColorSequence.new(_xt)
end
end
end
end local function _xu(_xv) if _xn[_xv] then return _xn[_xv]
end local _xw ={} for _xx =1, _xk do local _xy =if _xx ==1 then 0 elseif _xx ==_xk then 1 else(_xx -.5) /_xk _xw[_xx] =NumberSequenceKeypoint.new(_xy, if bit32.btest(_xv, 2^(_xx -1)) then 0 else 1)
end local _xz =if _xv ==4095 then NumberSequence.new(0) else NumberSequence.new(_xw) _xn[_xv] =_xz return _xz
end local _xA, _xB ={}, 0 local function _xC(_xD, _xE) _xo() local _xF, _xG =_xD.grid.w, _xD.grid.h local _xH, _xI ={}, {} for _xJ =_xE.x0, _xE.x1 -1 do local _xK =if _xE.back then _xJ -_xE.x0 else _xE.x1 -1 -_xJ for _xL =_xE.y0, _xE.y1 -1, _xk do local _xM =(_xJ -_xE.x0) *_xG +_xL +1 local _xN =_xE.pool[_xM] local _xO, _xP, _xQ, _xR =0, 0, 0, nil for _xS =1, _xk do local _xT =buffer.readu8(_xD.buffer, (_xL +_xS -1) *_xF +_xJ) _xH[_xS] =_xT if _xT ~=0 then _xQ+=2^(_xS -1) _xR =_xR or _xT
end if _xS <=6 then _xO =_xO *32 +_xT else _xP =_xP *32 +_xT
end
end if _xQ ==0 then if _xN and _xN.on then _xN.frame.Visible =false;_xN.on =false
end else if not _xN then local _xU =Instance.new("Frame") _xU.BorderSizePixel =0 _xU.BackgroundColor3 =Color3.new(1, 1, 1) _xU.Size =UDim2.fromOffset(1, _xk) local _xV =Instance.new("UIGradient") _xV.Rotation =90 _xV.Parent =_xU _xU.Parent =_xE.face _xN ={frame =_xU, grad =_xV};_xE.pool[_xM] =_xN
end if _xN.x ~=_xK then _xN.frame.Position =UDim2.fromOffset(_xK, _xL -_xE.y0) _xN.x =_xK
end if not _xN.on then _xN.frame.Visible =true;_xN.on =true
end if _xN.mask ~=_xQ then _xN.grad.Transparency =_xu(_xQ);_xN.mask =_xQ
end if _xN.lo ~=_xO or _xN.hi ~=_xP then local _xW, _xX =_xR, true for _xY =1, _xk do if _xH[_xY] ~=0 then _xW =_xH[_xY]
end if _xW ~=_xR then _xX =false
end _xI[_xY] =_xl[_xY][_xW]
end local _xZ if _xX then _xZ =_xm[_xR] else local _ya =_xA[_xO];_xZ =_ya and _ya[_xP] if not _xZ then if _xB >=5000 then _xA ={};_xB =0;_ya =nil
end if not _ya then _ya ={};_xA[_xO] =_ya
end _xZ =ColorSequence.new(_xI);_ya[_xP] =_xZ;_xB+=1
end
end _xN.grad.Color =_xZ _xN.lo, _xN.hi =_xO, _xP
end
end
end
end
end local function createPortalSurface(_yc, _yd, _ye, _yf) local _yg =_wu("Портал", _wy()) local _yh ={model =_yg, cf =_yc, w =_yd, h =_ye, exit =_yf, born =os.clock(), seed =_wn:NextNumber(0, 6.28), impact =0, hitX =0} _yh.pivot =_wz("Отсвет", Vector3.one *.05, _yc, nil, nil, _yg) _yh.pivot.Transparency =1 _yh.light =_wH(_yh.pivot, Color3.fromRGB(144, 255, 48), 0, math.min(16, _ye *1.5)) _wP(_yh, true) table.insert(_wo, _yh) return _yh
end local function closePortal(_yj, _yk) if _yj and not _yj.closing then _yj.closing =_yk
end
end local function destroyPortal(_ym) if _ym.image then _ym.image:Destroy();_ym.image =nil
end _ym.model:Destroy()
end local function portalImpact(_yo, _yp, _yq, _yr, _ys) _yo.hitX =math.clamp(_yp /(_yo.w *.5), -.80, .80);_yo.hitY =math.clamp((_ys or 0) /(_yo.h *.5), -.78, .78) _yo.hitAt =_yr;_yo.impact =_yq
end local function _yt(_yu, _yv) local _yw =_yu.hitAt and _yv -_yu.hitAt or 5 local _yx =if _yw >=0 and _yw<1.7 then _yu.impact *math.exp( -3.7 *_yw) *math.sin(15.2 *_yw) *1.44 else 0 return _yx +(_yu.pressure or 0)
end local function _yy(_yz, _yA, _yB, _yC, _yD, _yE) local _yF =math.max(0, 1 -_yA *_yA) *math.max(0, 1 -_yB *_yB) local _yG, _yH =_yA -_yz.hitX, _yB -(_yz.hitY or 0) local _yI =_yG *_yG *3.0 +_yH *_yH *3.8 local _yJ =0 if _yz.hitAt then local _yK =_yC -(_yz.hitAt -(_yz.born or 0)) -.13 *math.sqrt(_yI) if _yK>0 and _yK<1.3 then _yJ =_yz.impact *.17 *math.exp( -4.3 *_yK) *math.sin(24 *_yK) *math.min(1, _yI) *math.exp( -_yI *.40)
end
end return _yD *_yF *(_yJ +.064 +.03 *math.sin(_yC *2.43 +_yA *3 -_yB *1.8 +_yz.seed) +_yE *math.exp( -_yI))
end local function _yL(_yM, _yN, _yO, _yP) local _yQ =_yN -_yM.born local _yR =_yM.closing and math.max(0, _yN -_yM.closing) or 0 if _yR >=.31 then return false
end if not _yO then return true
end local _yS =(_yM.cf.Position -_yO.CFrame.Position).Magnitude if _yS>1500 then return true
end if _yO.CFrame.LookVector:Dot(_yM.cf.Position -_yO.CFrame.Position)< -_yM.h then _yM.pending =nil;return true
end local _yT, _yU =_yO:WorldToViewportPoint(_yM.cf.Position) local _yV =_yO.ViewportSize if not _yU and _yS>_yM.h *1.65 then local _yW =_yV.Y *_yM.h /math.max(1, _yS) *1.4 if _yT.Z <=0 or _yT.X< -_yW or _yT.Y< -_yW or _yT.X>_yV.X +_yW or _yT.Y>_yV.Y +_yW then _yM.pending =nil;return true
end
end local _yX, _yY, _yZ, _za =PortalRenderer.opening(_yQ, _yM.exit) local _zb =_za *(1 -_wN(_yR /.31)) local _zc =_yt(_yM, _yN) local _zd =_yQ<.56 or _yR>0 or(_yM.hitAt and _yN -_yM.hitAt<1.0) or math.abs(_zc)>.05 local _ze =if _yM.image then(UserInputService.TouchEnabled and 19 or 25) else 15 if _yS>100 or _yP>.044 then _ze =math.min(_ze, 12)
end if _yS>280 then _ze =7
end if _wq>0 and not _yM.pending and _yN -_yM.lastPaint >=1 /_ze then _yM.state =PortalRenderer.state(_yQ, _yM.seed, _zc, _yM.exit, _yM.state) _yM.pending ={row =0, at =_yN};_yM.lastPaint =_yN
end local _zf =_yM.pending if _zf and _wq>0 then _wq-=1 local _zg, _zh =_yM.grid.w, _yM.grid.h local _zi =if _zd and _yQ<.51 then _zh elseif _yP>.050 then math.ceil(_zh /4) else math.ceil(_zh /2) local _zj =math.min(_zh, _zf.row +_zi) PortalRenderer.pixels(_yM.grid, _yM.state, _yM.buffer, _yM.image ~=nil, _zf.row *_zg +1, _zj *_zg) if not _yM.image then for _zk, _zl in ipairs(_yM.bands) do if _zl.y1>_zf.row and _zl.y1 <=_zj then _xC(_yM, _zl)
end
end
end _zf.row =_zj if _zj ==_zh and( not _yM.image or _wr ~=_wp) then if _yM.image then _wr =_wp
end if _yM.image and not pcall(_yM.image.WritePixelsBuffer, _yM.image, Vector2.zero, Vector2.new(_zg, _zh), _yM.buffer) then _wP(_yM, false);return true
end _yM.pending =nil
end
end local _zm =_yM.cf:PointToObjectSpace(_yO.CFrame.Position).Z >=0 if _yM.geomAt and _yN -_yM.geomAt<1 /(if _zd then 40 else(if _yS>100 then 7 else 12)) and _zm ==_yM.side then return true
end _yM.geomAt, _yM.side =_yN, _zm _yM.light.Brightness =_zb *(.55 +.22 *math.abs(_zc)) local _zn, _zo =_yM.w *1.22 *_zb, _yM.h *1.22 *_zb local _zp, _zq =_yM.cols, _yM.rows for _zr =0, _zq do for _zs =0, _zp do local _zt =2 *math.floor(_zs *_yM.grid.w /_zp) /_yM.grid.w -1 local _zu =1 -2 *math.floor(_zr *_yM.grid.h /_zq) /_yM.grid.h _yM.vertices[_zr *(_zp +1) +_zs +1] =Vector3.new(_zt *_zn *.5, _zu *_zo *.5, _yy(_yM, _zt, _zu, _yQ, _zb, _zc))
end
end for _zv, _zw in ipairs(_yM.bands) do local _zx =_zw.row *(_zp +1) +_zw.j +1 local _zy, _zz, _zA, _zB =_yM.vertices[_zx], _yM.vertices[_zx +1], _yM.vertices[_zx +_zp +1], _yM.vertices[_zx +_zp +2] local _zC, _zD =(_zB +_zz -_zA -_zy) *.5, (_zy +_zz -_zA -_zB) *.5 local _zE, _zF =_zC.Magnitude, _zD.Magnitude if _zE>.001 and _zF>.001 then local _zG =_zC /_zE;local _zH =_zG:Cross(_zD).Unit local _zI =_yM.cf *CFrame.fromMatrix((_zy +_zz +_zA +_zB) *.25, _zG, _zH:Cross(_zG), _zH) if not _zw.grow or math.abs(_zb -_zw.grow)>.001 or _zd or math.abs(_zE -(_zw.dx or 0))>.006 or math.abs(_zF -(_zw.dy or 0))>.006 then _zw.part.Size =Vector3.new(math.max(.003, _zE +.004), math.max(.003, _zF +.004), .007);_zw.grow, _zw.dx, _zw.dy =_zb, _zE, _zF
end _zw.part.CFrame =_zI local _zJ =(_yO.CFrame.Position -_zI.Position):Dot( -_zI.LookVector) >=0 if _zw.back ~=_zJ then _zw.back =_zJ;_zw.face.Face =if _zJ then Enum.NormalId.Back else Enum.NormalId.Front if _zw.label then local _zK =_zw.x1 -_zw.x0 _zw.label.ImageRectOffset =Vector2.new(if _zJ then _zw.x0 else _zw.x1, _zw.y0) _zw.label.ImageRectSize =Vector2.new(if _zJ then _zK else -_zK, _zw.y1 -_zw.y0) elseif _zf ==nil or _yQ>.1 then _xC(_yM, _zw)
end
end
end
end return true
end

local function RickStep(now, cam, dt)
	local n = #_wo
	if n == 0 then
		return
	end
	_wp += 1
	if n > 1 then
		_wq = 1
	else
		_wq = 2
	end
	local start = _wp % n
	for i = 1, n do
		local P = _wo[(i + start - 1) % n + 1]
		if not _yL(P, now, cam, dt) then
			P.retired = true
		end
	end
	for i = n, 1, -1 do
		if _wo[i].retired then
			destroyPortal(_wo[i])
			table.remove(_wo, i)
		end
	end
end
return {
	create = createPortalSurface,
	close = closePortal,
	destroy = destroyPortal,
	impact = portalImpact,
	step = RickStep,
	warm = PortalRenderer.warm,
	setRoot = function(f)
		_wt = f
	end,
	count = function()
		return #_wo
	end,
	cleanup = function()
		for i = #_wo, 1, -1 do
			pcall(destroyPortal, _wo[i])
		end
		table.clear(_wo)
	end,
}
end)()

		Shared.RickPortal = RickMod
	end)

	if not okRick then
		warn("[PISTOLA-PORTALES] No cargo el portal de Rick Portal (se usa un disco verde de respaldo): " .. tostring(errRick))
	end
end

--##########################################################################
-- MODULO: PORTAL GUN DE RICK PRIME + MENU (portales, modos, jugadores, juegos, agarre)
--##########################################################################
local function MODULO_PORTALES()
print("=== RICK C-137 PORTAL GUN + MENU ===")

-- Limpia la version anterior si se vuelve a ejecutar
local env = (getgenv and getgenv()) or _G
if env.PORTALES_LIMPIAR then
	pcall(env.PORTALES_LIMPIAR)
end

local Conns = {}
local Alive = true

local function Con(signal, fn)
	local c = signal:Connect(fn)
	table.insert(Conns, c)
	return c
end

-- PALETA: verde oscuro + azul oscuro
local GREEN = Color3.fromRGB(44, 160, 102)
local PANEL_BG = Color3.fromRGB(10, 24, 48)
local BTN_BG = Color3.fromRGB(16, 70, 56)
local ROW_BG = Color3.fromRGB(14, 36, 72)
local RED = Color3.fromRGB(22, 58, 124)
local DARK_RED = Color3.fromRGB(14, 34, 72)

--------------------------------------------------
-- SERVICIOS
--------------------------------------------------

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local InsertService = game:GetService("InsertService")
local AssetService = game:GetService("AssetService")
local TeleportService = game:GetService("TeleportService")

local Player = Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()

--------------------------------------------------
-- CONFIGURACION
--------------------------------------------------

-- PISTOLA (modelo real de Rick, se descarga y se clona)
local GUN = {
	asset = 13392984071,
	modelName = "5-2 v61",
	main = "Body28",                       -- pieza principal
	emitters = { "Body8", "Body9", "Body10" },
	longest = 1.65,                        -- el lado mas largo mide esto (studs): la escala original es enorme
	tilt = -7,                             -- inclinacion (grados) para que no se vea torcida
	-- agarre (mismo que el original): posicion y giro respecto a la mano
	grip = CFrame.new(-0.40, -0.25, -0.05) * CFrame.Angles(0, math.rad(-90), 0),
	styleEmitters = true,                  -- emisores en verde neon con luz
	glass = false,                         -- true = cuerpo Body28 de vidrio (como el original)
	printParts = false,                    -- true = imprime las piezas del modelo
}

-- PORTALES
local PORTAL_MESH = "rbxassetid://113206648303948"
local PORTAL_TEXTURE = "rbxassetid://84300011755527"
local BALL_COLOR = Color3.fromRGB(20, 150, 20)
local PORTAL_COLOR = Color3.fromRGB(57, 255, 20)

local AUTO_ALIGN = true
local PLACE_EXACT = true

-- Tecla para alternar portal parado / acostado en PC
local STAND_KEY = Enum.KeyCode.F

-- RECONOCIMIENTO DE TERRENO
local TERRAIN_FIT = true
local TERRAIN_GRID = 6
local TERRAIN_MAX_RISE = 4

local PORTAL_SIZE = 1.8
local ROT_X = 0
local ROT_Y = 40.3
local ROT_Z = 90

-- Estos 4 valores los controla el menu (Boton 1 / Boton 2)
local SPIN_SPEED = 150
local MAX_PORTALS = 2
local BALL_SPEED = 450
local FIRE_COOLDOWN = 0.35

local MAX_DIST = 5000

local ENTER_RADIUS = 4
local ENTER_COOLDOWN = 1

-- SALIDA
local EXIT_SPEED = 55
local EXIT_FORWARD_SPEED = 25
local EXIT_UP_SPEED = 20

-- SONIDOS
local SOUND_OPEN = "rbxassetid://1013378689"
local SOUND_ENTER = "rbxassetid://1013378689"
local SOUND_CLOSE = "rbxassetid://1013378689"

--------------------------------------------------
-- ESTADO
--------------------------------------------------

local PortalGun = nil
local GunTool = nil
local ToolEquipped = false
local CanShoot = true
local LastEnter = 0
local Inside = false

local Portals = {}

-- ===== NUEVO (v20): tabla con todo lo agregado (evita el limite de 200 locales) =====
local NX = {
	Extras = {},              -- portales de salida (los que salen DETRAS del jugador objetivo)
	behindDist = 9,           -- distancia del portal de salida detras del jugador (studs)
	behindGap = 3,            -- studs delante del portal de salida donde apareces
	wallDepth = 1.4,          -- que tan adentro de un portal de pared debes estar para cruzar
	openTime = 0.18,          -- v10: el portal nace chiquito y llega a normal RAPIDO
	closeTime = 0.28,         -- duracion de la animacion de cierre
	recoilAngle = 0.42,       -- retroceso del brazo al disparar (radianes)
	muzzle = 1.5,             -- studs delante de la mano donde nace el rayo
	aimArm = true,            -- la mano/brazo sigue el cursor
	turnBody = false,         -- el cuerpo gira hacia donde apuntas
	anims = true,             -- animaciones del brazo y del disparo ON/OFF
	portalAnims = true,       -- v8: REACTIVADAS (apertura estilo Rick y Morty, cierre por colapso, pulso)
	seeThrough = false,       -- v5: copia de la mano por el otro portal ELIMINADA
	sizeMin = 0.4,
	sizeMax = 12,
	rot180 = CFrame.Angles(0, math.pi, 0),
	renderName = "RickPortalGunHand",
	pieces = {},              -- partes reales de la mano (brazo + pistola)
	ghosts = {},              -- copias que salen por el otro portal
	hiddenLTM = {},
	arm = nil,
	aimDir = nil,
	aimWeight = 0,
	shotT = nil,
	bodyTurned = false,
	lastArmSearch = 0,
	aimTouch = nil,
	aimTouchUntil = 0,
	widthMul = 1,             -- ANCHO del portal (multiplicador)
	heightMul = 1,            -- ALTO del portal (multiplicador)
	gunScale = 1.5,           -- v16: TAMANO de la pistola (x1.5 por defecto; Menu > Agarre)
	stepIn = 0.8,             -- v16: duracion de la ENTRADA con pasos (s)
	gunRec = nil,             -- v16: partes de la pistola para escalarla en vivo
	structExit = true,        -- v13: con los 2 portales en la misma estructura sales de FRENTE (false = salida de la v12)
	emerge = true,            -- v8: salida animada REACTIVADA (asoma una pata, luego la otra y sales)
	emergeTime = 0.75,        -- v16: salida con pasos (pata, pata, cuerpo); Config la cambia
	em = nil,                 -- estado de la animacion de salida en curso
	-- v3
	closeMode = "collapse",   -- "v2" = cierre original | "collapse" = cierre por colapso (nuevo)
	collapseTime = 0.2,       -- v9: cierre medido en los videos (~0.13-0.17 s)
	hideStore = {},           -- partes reales ocultas con Transparency (sin tocar LocalTransparencyModifier)
	ghostModel = nil,         -- copia visual del personaje (con ropa y accesorios)
	ghostMap = {},            -- pieza real -> pieza de la copia
	ghostOn = {},             -- piezas de la copia visibles ahora
	ghostKey = nil,
	equipT = nil,             -- animacion de equipar (s)
	-- v5: animaciones leidas del script original (equipar con giro de mano / disparo con el brazo arriba)
	vmEquipT = nil,           -- tiempo desde que equipaste (s)
	vmShotT = nil,            -- tiempo desde el ultimo disparo (s)
	vm = {
		-- v6: CORREGIDO (estaban cambiadas). EQUIPAR = pose "up"; DISPARAR = poses A -> B.
		up = { rot = Vector3.new(-70, 20, -30), off = Vector3.new(0, 0.25, 0.10), t = 0.22 },  -- EQUIPAR: pose final sostenida (Back Out)
		A = { rot = Vector3.new(40, -15, -20), off = Vector3.new(0, -0.15, -0.15), t = 0.12 }, -- DISPARAR: primer golpe
		B = { rot = Vector3.new(35, -10, -15), off = Vector3.new(0, -0.10, -0.10), t = 0.15 }, -- DISPARAR: segundo tramo
		kick = 40,            -- v12: cuanto SUBE la mano al disparar (grados)
		kickT = 0.1,          -- v12: tiempo de subida (s)
		twist = 110,          -- giro de la mano al equipar (grados)
		twistT = 0.14,        -- duracion del giro (s)
		backT = 0.15,         -- regreso del disparo a la pose de equipado (s)
	},
}
local StandMode = true  -- v15: el portal nace PARADO
local FlyMode = false
local PlaceMode = 2 -- 1 = Acostado, 2 = Parado, 3 = Volando (v15: arranca en PARADO)
local SkyDistance = 80
local PortalTemplate = nil
local LastToolChange = 0
local StandGui = nil
local MenuGui = nil

-- Destino de otro juego (pestana Juegos). nil = portales normales
local DestPlaceId = nil

-- Jugador marcado como OBJETIVO (pestana Jugadores > TP). Los portales que crees
-- mientras haya objetivo te llevan a la posicion de ese jugador.
local TargetPlayer = nil
local TargetNotify = nil -- se asigna mas abajo (aviso en pantalla)
local ClearTargetFn = nil -- se asigna mas abajo (quita el objetivo)

-- El objetivo es de UN solo uso: se marca, el siguiente portal que crees te lleva al
-- jugador, y despues los portales vuelven a funcionar normal. Tras teletransportarte
-- a un jugador hay un cooldown antes de poder volver a hacerlo.
local PLAYER_TP_COOLDOWN = 1.3
local LastPlayerTP = 0

-- Ajuste de agarre (pestana Agarre)
local GripState = { px = 0, py = 0, pz = 0, rx = 0, ry = 0, rz = 0 }

local function ApplyGrip()
	if GunTool and GunTool.Parent then
		GunTool.Grip = CFrame.new(GUN.grip.Position * (NX.gunScale or 1)) * GUN.grip.Rotation
			* CFrame.new(GripState.px, GripState.py, GripState.pz)
			* CFrame.Angles(
				math.rad(GripState.rx),
				math.rad(GripState.ry),
				math.rad(GripState.rz)
			)
	end
end

-- v16: tamano de la pistola (multiplicador). Se cambia en Menu > Agarre y se aplica en vivo.
function NX.SetGunScale(s)

	NX.gunScale = s

	local rec = NX.gunRec

	if rec then
		for part, r in pairs(rec) do
			if part.Parent and r.weld.Parent then
				part.Size = r.size * s
				r.weld.C0 = CFrame.new(r.pos * s) * r.rot
			end
		end
	end

	ApplyGrip()
end

local PortalFolder = Instance.new("Folder")
PortalFolder.Name = "RickPrimePortals"
PortalFolder.Parent = workspace

-- v16: los dibujos del portal real viven dentro de esta misma carpeta
if Shared.RickPortal then
	Shared.RickPortal.setRoot(PortalFolder)
end


--------------------------------------------------
-- RAYCAST
--------------------------------------------------

local CastParams = RaycastParams.new()
CastParams.FilterType = Enum.RaycastFilterType.Exclude

local function IsValidHit(result)

	local inst = result.Instance

	if inst.Transparency >= 0.9 then
		return false
	end

	local model = inst:FindFirstAncestorOfClass("Model")

	if model and model:FindFirstChildOfClass("Humanoid") then
		return false
	end

	return true
end

local function CastValid(origin, direction)

	local ignore = { Character, PortalFolder }

	for _ = 1, 25 do

		CastParams.FilterDescendantsInstances = ignore

		local result = workspace:Raycast(origin, direction, CastParams)

		if not result then
			return nil
		end

		if IsValidHit(result) then
			return result
		end

		local inst = result.Instance
		local model = inst:FindFirstAncestorOfClass("Model")

		if model and model:FindFirstChildOfClass("Humanoid") then
			table.insert(ignore, model)
		else
			table.insert(ignore, inst)
		end
	end

	return nil
end

local function GetAimRay(touchPos)

	local camera = workspace.CurrentCamera

	if not camera then
		return nil
	end

	if touchPos then
		return camera:ScreenPointToRay(touchPos.X, touchPos.Y)
	end

	if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
		local size = camera.ViewportSize
		return camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	end

	local pos = UserInputService:GetMouseLocation()

	return camera:ViewportPointToRay(pos.X, pos.Y)
end

--------------------------------------------------
-- SONIDO
--------------------------------------------------

local function PlaySound(id, parent)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 1.5
	sound.RollOffMaxDistance = 150
	sound.Parent = parent
	sound:Play()

	Debris:AddItem(sound, 4)
end

--------------------------------------------------
-- PORTAL (TUS MODELOS)
--------------------------------------------------

local function MeasurePortal(size)

	local s = { size.X, size.Y, size.Z }
	local order = { 1, 2, 3 }

	table.sort(order, function(a, b)
		return s[a] < s[b]
	end)

	return {
		thin = order[1],
		third = order[2],
		tall = order[3],
		thickness = s[order[1]],
		width = s[order[2]],
		height = s[order[3]]
	}
end

-- Medidas reales del portal: grosor, ANCHO (eje medio) y ALTO (eje largo)
function NX.FillMeasure(m, unit, mul)
	local u = { unit.X, unit.Y, unit.Z }

	m.thickness = u[m.thin] * mul
	m.width = u[m.third] * mul * NX.widthMul
	m.height = u[m.tall] * mul * NX.heightMul
end

function NX.SizeVec(unit, m, mul, wr, tr)
	local u = { unit.X, unit.Y, unit.Z }

	u[m.thin] *= mul * (tr or 1)
	u[m.third] *= mul * NX.widthMul * (wr or 1)
	u[m.tall] *= mul * NX.heightMul

	return Vector3.new(u[1], u[2], u[3])
end

local function CreatePortalPart()

	-- v16: PIEZA-ANCLA INVISIBLE. El dibujo del portal es el REAL de "Rick Portal FULL" (Shared.RickPortal);
	-- esta pieza solo guarda posicion / tamano / orientacion para el cruce y las animaciones.
	-- Medidas: X = ancho, Y = alto, Z = grosor (con tamano 1.8 el portal mide 5.4 x 6.7 studs)
	local unit = Vector3.new(3, 3.71, 0.1)
	local measure = MeasurePortal(unit)

	NX.FillMeasure(measure, unit, PORTAL_SIZE)

	local part = Instance.new("Part")
	part.Name = "RickPrimePortal"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = PORTAL_COLOR
	part.Transparency = 1
	part.Size = NX.SizeVec(unit, measure, PORTAL_SIZE)

	-- respaldo (solo se ve si el portal real no pudo cargar): disco verde ovalado
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part

	return part, measure, unit, nil
end

local function PortalCFrame(position, normal, spin)
	return CFrame.lookAt(position, position + normal)
		* CFrame.Angles(0, 0, math.rad(spin))
		* CFrame.Angles(
			math.rad(ROT_X),
			math.rad(ROT_Y),
			math.rad(ROT_Z)
		)
end

local AxisVectors = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }

local function AlignedCFrame(position, face, tallDir, measure, spin)

	local side = face:Cross(tallDir)

	local v = {}
	v[measure.thin] = face
	v[measure.tall] = tallDir
	v[measure.third] = side

	if v[1]:Cross(v[2]):Dot(v[3]) < 0 then
		v[measure.third] = -side
	end

	return CFrame.fromMatrix(position, v[1], v[2], v[3])
		* CFrame.fromAxisAngle(
			AxisVectors[measure.thin],
			math.rad(spin)
		)
end

local function EntryCFrame(entry)

	if AUTO_ALIGN and entry.measure then
		return AlignedCFrame(
			entry.position,
			entry.face,
			entry.tallDir,
			entry.measure,
			entry.spin
		)
	end

	return PortalCFrame(
		entry.position,
		entry.normal,
		entry.spin
	)
end

--------------------------------------------------
-- ANIMACIONES DE PORTAL (hechas a mano: apertura, cierre, pulso al cruzar)
--------------------------------------------------

-- v9: apertura medida en los videos: nace al ~22% de su tamano, crece hasta ~122% (rafaga) y se asienta en 100%
function NX.OpenEase(a)

	-- v10: de chiquito (15%) a normal (100%), rapido y sin rebote
	return 0.15 + 0.85 * (1 - (1 - a) ^ 3)
end

function NX.EaseOutBack(a)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

-- Escala visual del portal (f = 1 es su tamano normal)
function NX.SetScale(entry, f, wr)
	f = math.max(f, 0.02)

	local part = entry.part

	if not (part and part.Parent) then
		return
	end

	local mul = (entry.sizeMul or PORTAL_SIZE) * f

	if entry.unit then
		if entry.measure then
			part.Size = NX.SizeVec(entry.unit, entry.measure, mul, wr, entry.thinR)
		else
			part.Size = entry.unit * mul
		end
	elseif entry.mesh then
		entry.mesh.Scale = Vector3.new(mul, mul, mul)
	end
end

-- Oculta / muestra una pieza REAL con Transparency (y sus Decal/Texture), guardando el valor
-- original. NO toca LocalTransparencyModifier: ese valor lo controla la camara de Roblox
-- (primera / tercera persona) y tocarlo dejaba al personaje invisible.
function NX.Hide(store, p, on)

	local rec = store[p]

	if on then

		if not rec then
			rec = { t = p.Transparency, d = {} }

			for _, c in ipairs(p:GetChildren()) do
				if c:IsA("Decal") or c:IsA("Texture") then
					rec.d[c] = c.Transparency
				end
			end

			store[p] = rec
		end

		p.Transparency = 1

		for c in pairs(rec.d) do
			c.Transparency = 1
		end

	elseif rec then

		store[p] = nil

		pcall(function()
			p.Transparency = rec.t
		end)

		for c, v in pairs(rec.d) do
			pcall(function()
				c.Transparency = v
			end)
		end
	end
end

function NX.UnhideAll(store)

	local list = {}

	for p in pairs(store) do
		table.insert(list, p)
	end

	for _, p in ipairs(list) do
		NX.Hide(store, p, false)
	end
end

-- Giro "rot" de una articulacion Motor6D expresado en el marco de su Part0
-- (sirve igual en R6 y R15 porque compensa la rotacion de C0)
function NX.JointRot(motor, rot)
	local c0r = motor.C0.Rotation
	return c0r:Inverse() * rot * c0r
end

-- Cierre por COLAPSO: el portal conserva su forma (ovalada o no) y se encoge hacia su
-- centro hasta ser un punto; entonces desaparece. No usa transparencia.
function NX.Collapse(entry)

	local part = entry.part

	local light = part:FindFirstChildOfClass("PointLight")

	if light then
		TweenService:Create(light, TweenInfo.new(NX.collapseTime), { Brightness = 0 }):Play()
	end

	task.spawn(function()

		local t = 0
		local dur = math.max(NX.collapseTime, 0.15)

		while t < dur and part.Parent do

			local dt = RunService.Heartbeat:Wait()
			t += dt

			if entry.unit and math.abs(NX.widthMul - NX.heightMul) > 0.01 then
				local goal = 8 * math.sin(os.clock() * 3)
				local d = ((goal - entry.spin + 180) % 360) - 180
				entry.spin = (entry.spin + d * math.min(1, dt * 10)) % 360
			else
				entry.spin = (entry.spin + SPIN_SPEED * dt) % 360
			end

			local a = math.clamp(t / dur, 0, 1)

			-- escala uniforme en los 3 ejes: la forma no cambia, solo el tamano
			NX.SetScale(entry, (1 - a) ^ 1.5)

			if part.Parent then
				part.CFrame = NX.PartCF(entry)
				NX.DepthDraw(entry, 1 - a)   -- v14
			end
		end

		if part.Parent then
			part:Destroy()
		end
	end)
end

local function ClosePortal(entry)

	if entry.closed then
		return
	end

	entry.closed = true

	NX.DomeDestroy(entry)   -- v16b: la bola se destruye siempre al cerrar / reemplazar el portal

	-- Si es un portal con salida detras del jugador, la salida tambien se cierra
	local ex = entry.partner

	if ex and ex.isExit and not ex.closed then
		ClosePortal(ex)
	end

	local part = entry.part

	if not (part and part.Parent) then
		return
	end

	PlaySound(SOUND_CLOSE, part)

	-- v16: portal real (Rick Portal FULL): se cierra con su propio colapso y se retira solo
	if entry.rick then
		if entry.dome then
			pcall(function() entry.dome:Destroy() end)
			entry.dome = nil
		end

		NX.DepthClear(entry)
		pcall(Shared.RickPortal.close, entry.rick, os.clock())
		Debris:AddItem(part, 4)
		return
	end

	if not NX.portalAnims then

		NX.DepthClear(entry)   -- v14

		-- v7: el portal de salida (detras del jugador) se desvanece suavemente
		if entry.isExit then

			local t = 0.5

			TweenService:Create(part, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Transparency = 1 }):Play()

			local light = part:FindFirstChildOfClass("PointLight")

			if light then
				TweenService:Create(light, TweenInfo.new(t), { Brightness = 0 }):Play()
			end

			Debris:AddItem(part, t + 0.05)
			return
		end

		task.delay(0.1, function()
			part:Destroy()
		end)
		return
	end

	-- v3: modo NUEVO = colapso (el modo V2 sigue abajo, intacto)
	if NX.closeMode == "collapse" then
		NX.Collapse(entry)
		return
	end

	-- Cierre: gira rapido y se encoge
	task.spawn(function()

		local t = 0
		local dur = NX.closeTime

		while t < dur and part.Parent do

			local dt = RunService.Heartbeat:Wait()
			t += dt

			entry.spin = (entry.spin + 720 * dt) % 360

			local a = math.clamp(t / dur, 0, 1)

			NX.SetScale(entry, (1 - a) * (1 - a))
			part.CFrame = NX.PartCF(entry)
			NX.DepthDraw(entry, 1 - a)   -- v14
		end

		part:Destroy()
	end)
end

local function CloseAllPortals()

	for _, entry in ipairs(Portals) do
		ClosePortal(entry)
	end

	table.clear(Portals)

	for _, entry in ipairs(NX.Extras) do
		ClosePortal(entry)
	end

	table.clear(NX.Extras)
end

-- v6: al COMPLETAR el teletransporte los portales NO se cierran al instante: permanecen
-- NX.keepTime segundos (30) y despues se cierran (con colapso si el modo es "collapse").
NX.keepTime = 30

function NX.CollapsePair(a, b, instant)

	if NX.closeMode ~= "collapse" then
		return
	end

	-- instant = TP a jugador: el portal de salida detras de el desaparece como antes (sin esperar)
	if instant then

		for _, e in ipairs({ a, b }) do

			if e and not e.closed then

				local i = table.find(Portals, e)

				if i then
					table.remove(Portals, i)
				end

				ClosePortal(e)
			end
		end

		return
	end

	for _, e in ipairs({ a, b }) do

		if e and not e.closed and not e.keepScheduled then

			e.keepScheduled = true

			task.delay(NX.keepTime, function()

				if e.closed then
					return
				end

				local i = table.find(Portals, e)

				if i then
					table.remove(Portals, i)
				end

				ClosePortal(e)
			end)
		end
	end
end

--------------------------------------------------
-- v14: PORTAL HUNDIDO (efecto de profundidad)
--   * Al crearse el portal es PLANO (como siempre).
--   * Al acercarte / al entrar se HUNDE: aparecen capas de remolino cada vez mas chicas, oscuras y
--     girando al reves, con falso paralaje segun donde mire tu camara (parece un tunel hacia adentro).
--   * Ademas el portal "respira" (se estira un poco) mientras esta hundido.
--   Usa tu mismo PORTAL_MESH / PORTAL_TEXTURE: las capas son copias del portal, no hay assets nuevos.
--------------------------------------------------
NX.depthFx = true          -- bola al acercarte ON/OFF (tambien en Menu > Config)
NX.belly = 0.2             -- PANZA: altura del domo (x el ancho del portal). 0 = nada, 0.2 = suave, 0.45 = mucha, 0.8 = muy inflado
NX.lean = 0.3              -- cuanto se inclina la panza hacia ti
NX.bulge = 0               -- (grosor parejo: desactivado, no era el efecto)
NX.depthLayers = 22        -- discos que forman la panza (mas = mas lisa)
NX.depthMul = 1            -- profundidad (0.2 = poca, 2 = mucha)
NX.depthProximity = true   -- true: se infla al pegarte al portal | false: solo al cruzarlo
NX.depthReach = 0.6        -- que tan cerca (x ancho del portal): 0.3 = muy pegado, 0.6 = un poco mas lejos

function NX.DepthClear(entry)

	local list = entry.layers

	if list then
		for _, L in ipairs(list) do
			pcall(function()
				L.part:Destroy()
			end)
		end
	end

	entry.layers = nil
	entry.depthT = 0
end

function NX.DepthMake(entry)

	local part = entry.part

	if not (part and part.Parent and entry.measure and entry.unit) then
		return nil
	end

	local list = {}

	for i = 1, NX.depthLayers do

		local ok, c = pcall(function()
			return part:Clone()
		end)

		if not ok or not c then
			break
		end

		-- la copia solo conserva la malla y su textura (sin luz, particulas ni nada mas)
		for _, ch in ipairs(c:GetChildren()) do
			ch:Destroy()
		end

		c.Name = "PortalDepth" .. i
		c.Anchored = true
		c.CanCollide = false
		c.CanTouch = false
		c.CanQuery = false
		c.CastShadow = false
		c.Transparency = 1
		c.Parent = part

		list[i] = { part = c, proxy = {}, i = i }
	end

	entry.layers = list

	return list
end

-- CFrame del portal + corrimiento hacia afuera cuando el grosor crece (la base se queda pegada a la pared)
function NX.PartCF(entry)

	local cf = EntryCFrame(entry)
	local tr = entry.thinR
	local m = entry.measure
	local part = entry.part

	if tr and tr > 1.001 and m and part and part.Parent and entry.face then
		local sz = part.Size
		local arr = { sz.X, sz.Y, sz.Z }
		local extra = arr[m.thin] * (1 - 1 / tr) * 0.5

		cf = cf + entry.face.Unit * extra
	end

	return cf
end

-- Cada frame: que tan hundido debe estar (0 = plano, 1 = hundido del todo), suavizado
function NX.DepthStep(entry, dt)

	local part = entry.part
	local m = entry.measure

	if not NX.depthFx or not (m and entry.unit and part and part.Parent) then
		entry.depthT = 0
		return 0
	end

	local target = 0
	local em = NX.em

	if em and em.a == entry then
		-- entrando: se hunde del todo (en la salida se queda hundido a medias)
		target = (em.kind == "sink") and 1 or 0.5
	elseif em and em.b == entry then
		target = 0.3
	elseif NX.depthProximity then

		local root = Character and Character:FindFirstChild("HumanoidRootPart")

		if root and entry.face and entry.tallDir then

			-- solo cuando estas PEGADO al portal: dentro de su silueta y a muy poca distancia de su cara
			local rel = root.Position - entry.position
			local face = entry.face.Unit
			local side = face:Cross(entry.tallDir)
			local depth = rel:Dot(face)
			local hh = m.height * 0.55
			local hw = m.width * 0.55
			local inside = (rel:Dot(entry.tallDir) / hh) ^ 2 + (rel:Dot(side) / hw) ^ 2 <= 1
			local reach = math.max(m.width * NX.depthReach, 2.5)   -- distancia maxima a la que empieza a inflarse

			if inside and depth > -(entry.backDepth or 2) and depth < reach then
				local x = math.clamp(1 - math.max(depth, 0) / reach, 0, 1)

				target = x * x * (3 - 2 * x)
			end
		end
	end

	local cur = entry.depthT or 0
	local rate = (target > cur) and 7 or 3

	cur = cur + (target - cur) * math.min(1, dt * rate)

	if cur < 0.002 and target == 0 then
		cur = 0
	end

	entry.depthT = cur

	return cur
end

local function HideLayers(list)

	if not list then
		return
	end

	for _, L in ipairs(list) do
		if L.part.Transparency < 1 then
			L.part.Transparency = 1
		end
	end
end

-- PANZA: el centro del portal se infla hacia afuera (y se inclina hacia ti) como un domo.
-- Son discos del mismo portal apilados: cada uno mas chico y mas adelante, siguiendo una curva de
-- media esfera. De frente se ve plano; de lado se ve la panza. fade (0-1) lo usa el cierre.
function NX.DepthDraw(entry, fade)

	fade = fade or 1

	local part = entry.part
	local m = entry.measure
	local list = entry.layers
	local dd = (entry.depthT or 0) * fade

	if not (part and part.Parent and m and entry.unit and entry.face) then
		return
	end

	if not NX.depthFx or dd < 0.01 or NX.belly <= 0 then
		HideLayers(list)
		return
	end

	if not list then
		list = NX.DepthMake(entry)

		if not list then
			return
		end
	end

	local face = entry.face.Unit
	local sz = part.Size
	local base = { sz.X, sz.Y, sz.Z }
	local W = math.min(base[m.third], base[m.tall])
	local H = W * NX.belly * dd          -- altura de la panza
	local N = #list

	-- hacia donde se inclina la panza: hacia ti
	local root = Character and Character:FindFirstChild("HumanoidRootPart")
	local leanVec = Vector3.new(0, 0, 0)

	if root then
		local rel = root.Position - entry.position
		local lat = rel - face * rel:Dot(face)
		local mag = lat.Magnitude

		if mag > 0.05 then
			leanVec = lat.Unit * (W * NX.lean * dd * math.min(1, mag / (W * 0.6)))
		end
	end

	local oval = math.abs(NX.widthMul - NX.heightMul) > 0.01

	for i, L in ipairs(list) do

		local a = i / (N + 1)
		local th = a * math.pi * 0.5 * 0.94
		local k = math.cos(th)               -- radio relativo del disco
		local h = H * math.sin(th)           -- cuanto sale hacia afuera

		local arr = { base[1], base[2], base[3] }
		arr[m.third] = arr[m.third] * k
		arr[m.tall] = arr[m.tall] * k

		-- inclinacion hacia ti (sin salirse del disco de abajo)
		local shift = leanVec * (a * a)
		local maxShift = (W * 0.5) * (1 - k) * 0.9

		if shift.Magnitude > maxShift and shift.Magnitude > 0.0001 then
			shift = shift.Unit * maxShift
		end

		local px = L.proxy

		px.position = entry.position + face * (h + base[m.thin] * 0.6 + 0.02 * i) + shift
		px.face = entry.face
		px.tallDir = entry.tallDir
		px.normal = entry.normal
		px.measure = m
		px.spin = (entry.spin + (oval and 0 or i * 2 * dd)) % 360

		local lp = L.part

		lp.Size = Vector3.new(arr[1], arr[2], arr[3])
		lp.CFrame = EntryCFrame(px)
		lp.Transparency = part.Transparency
		lp.Color = part.Color
	end
end

-- v16: pone el portal REAL (Rick Portal FULL) sobre la pieza-ancla. Si no carga, se ve el disco verde de respaldo.
function NX.AttachRick(entry, isExit)

	local R = Shared.RickPortal
	local part = entry.part
	local m = entry.measure

	if not (R and part and m) then
		if part then
			part.Transparency = 0.3
		end
		return
	end

	local ok, P = pcall(R.create, part.CFrame, m.width, m.height, isExit and true or false)

	if ok and P then
		entry.rick = P
		part.Transparency = 1
	else
		warn("[PortalGun] no se pudo crear el portal real: " .. tostring(P))
		part.Transparency = 0.3
	end
end

-- Onda en la membrana del portal (strength < 0 = la empujan hacia adentro, > 0 = sale algo por el otro lado)
function NX.Ripple(entry, strength, lx, ly)

	local P = entry and entry.rick
	local R = Shared.RickPortal

	if P and R then
		pcall(R.impact, P, lx or 0, strength, os.clock(), ly or 0)
	end
end

-- Cada frame de un portal real: sigue a la pieza-ancla (posicion, tamano, orientacion) y se infla al acercarte
function NX.RickTick(entry, dt)

	local P = entry.rick
	local part = entry.part
	local m = entry.measure

	if entry.dirty then
		NX.SetScale(entry, 1)
		entry.dirty = nil
	end

	entry.openT = nil
	entry.thinR = nil
	entry.spin = 0

	local cf = EntryCFrame(entry)

	part.CFrame = cf
	P.cf = cf
	P.w = m.width
	P.h = m.height

	if P.pivot and P.pivot.Parent then
		P.pivot.CFrame = cf
	end

	if entry.pulseT then
		entry.pulseT = nil
		NX.Ripple(entry, entry.pulseSign or -0.8)
		entry.pulseSign = nil
	end

	P.pressure = 0

	NX.DomeTick(entry, dt, cf)
end

-- Textura de la bola (tu asset). Si es un Decal/Texture se abre con GetObjects y se usa su imagen real.
NX.domeSize = 0.75   -- diametro de la bola respecto al ancho del portal (0.75 = casi todo el portal, como en la referencia)
NX.domeOut = 1.0     -- cuanto sale de la pared, en radios de bola (1 = media esfera, 1.15 = un poco mas)
NX.domeReach = 1.6   -- desde que distancia empieza a salir (x ancho del portal; minimo 7 studs)
NX.domeSpinSpeed = 50  -- grados por segundo con los que gira la bola
NX.domeSpinDir = 1     -- 1 = gira en el sentido del remolino del portal (horario visto de frente), -1 = al reves
NX.domeTexId = "113926369385402"
NX.domeTex = "rbxassetid://113926369385402"
NX.domeBaseColor = Color3.fromRGB(30, 70, 38)   -- v16b: color oscuro y mate: ya NO es blanco/Neon, no se traga la textura

-- Saca la imagen real de lo que devuelva GetObjects (Decal, Texture, ImageLabel, SurfaceAppearance, MeshPart...)
function NX.DomeFindTexture(root)

	local list = { root }

	for _, d in ipairs(root:GetDescendants()) do
		list[#list + 1] = d
	end

	for _, o in ipairs(list) do

		local t

		if o:IsA("Decal") or o:IsA("Texture") then
			t = o.Texture
		elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then
			t = o.Image
		elseif o:IsA("SurfaceAppearance") then
			t = o.ColorMap
		elseif o:IsA("MeshPart") then
			t = o.TextureID
		elseif o:IsA("SpecialMesh") then
			t = o.TextureId
		elseif o:IsA("ShirtGraphic") then
			t = o.Graphic
		end

		if type(t) == "string" and t ~= "" then
			return t
		end
	end

	return nil
end

function NX.ResolveDomeTex(id)

	id = tostring(id or ""):gsub("%D", "")

	if id == "" then
		return
	end

	NX.domeTexId = id
	NX.domeTex = "rbxassetid://" .. id   -- respaldo mientras GetObjects responde

	task.spawn(function()

		for attempt = 1, 3 do

			if NX.domeTexId ~= id then
				return   -- el usuario puso otro ID mientras tanto
			end

			local ok, objs = pcall(function()
				return game:GetObjects("rbxassetid://" .. id)
			end)

			if ok and type(objs) == "table" then

				local found

				for _, o in ipairs(objs) do
					found = found or NX.DomeFindTexture(o)
				end

				for _, o in ipairs(objs) do
					pcall(function() o:Destroy() end)
				end

				if found and NX.domeTexId == id then
					NX.domeTex = found
					return
				end
			end

			task.wait(1.5)
		end
	end)
end

-- v16b: destruye la bola de un portal (cierre, reemplazo, o cuando ya no aplica)
function NX.DomeDestroy(entry)

	local ball = entry.dome

	entry.dome = nil
	entry.domeDecals = nil
	entry.domeTexApplied = nil
	entry.domeA = nil

	if ball then
		pcall(function() ball:Destroy() end)
	end
end

-- v16b: la bola SOLO sale en una PARED real: superficie vertical (normal casi horizontal) y portal
-- pegado a una pared de verdad (no en el aire, no parado sobre el piso/techo, no la salida de TP).
function NX.DomeIsWall(entry)

	if not entry.face or entry.flying or entry.standSign or entry.isExit then
		return false
	end

	local f = entry.face

	if f.Magnitude < 0.5 or math.abs(f.Unit.Y) >= 0.5 then
		return false
	end

	local n = entry.normal

	if typeof(n) == "Vector3" and n.Magnitude > 0.5 and math.abs(n.Unit.Y) >= 0.5 then
		return false
	end

	return true
end

-- v16b: BOLA = esfera de verdad (Part tipo Ball) con TU textura en LOS 6 LADOS (un Decal por NormalId).
-- Su centro queda dentro de la pared y al acercarte sube hacia afuera, asi solo se ve el casquete que sale
-- del portal. Gira sobre el eje de la pared en el mismo sentido que el remolino del portal, aparece / desaparece
-- con fade suave y se destruye al cerrar el portal.
function NX.DomeTick(entry, dt, cf)

	local m = entry.measure
	local ball = entry.dome

	-- DepthStep sigue manejando entrar / salir (em); la cercania de la bola se calcula aparte, con mas alcance
	local dep = NX.DepthStep(entry, dt)

	local wantOn = NX.depthFx and entry.face and NX.DomeIsWall(entry)

	if wantOn and NX.depthProximity then

		local root = Character and Character:FindFirstChild("HumanoidRootPart")

		if root then

			local f = entry.face.Unit
			local up = entry.tallDir or Vector3.new(0, 1, 0)
			local side = up:Cross(f)

			if side.Magnitude > 0.05 then

				side = side.Unit
				up = f:Cross(side)

				local rel = root.Position - cf.Position
				local d = rel:Dot(f)
				local lx = rel:Dot(side) / (m.width * 0.9)
				local ly = rel:Dot(up) / (m.height * 0.9)
				local reach = math.max(m.width * NX.domeReach, 7)

				if lx * lx + ly * ly <= 1 and d > -2 and d < reach then
					local x = 1 - math.max(d, 0) / reach
					dep = math.max(dep, x * x * (3 - 2 * x))
				end
			end
		end
	end

	-- el cuerpo nunca se pega al 100% a la pared: se reescala para que salga completa ya estando cerca
	local target = wantOn and math.clamp(dep / 0.6, 0, 1) or 0

	-- visibilidad suavizada (sube rapido al acercarte, baja mas lento al alejarte)
	local cur = entry.domeA or 0
	local rate = (target > cur) and 9 or 4

	cur += (target - cur) * math.min(1, dt * rate)

	if target == 0 and cur < 0.01 then
		cur = 0
	end

	entry.domeA = cur

	if cur <= 0.01 then

		-- nada que mostrar: si no aplica (suelo / techo / apagado) se destruye, si no solo se oculta
		if ball and ball.Parent then
			if wantOn then
				if ball.Transparency < 1 then
					ball.Transparency = 1
					for _, d in ipairs(entry.domeDecals or {}) do
						d.Transparency = 1
					end
				end
			else
				NX.DomeDestroy(entry)
			end
		end

		return
	end

	if not (ball and ball.Parent) then

		ball = Instance.new("Part")
		ball.Name = "PortalBola"
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanTouch = false
		ball.CanQuery = false
		ball.CastShadow = false
		ball.Material = Enum.Material.SmoothPlastic   -- v16b: ya no Neon
		ball.Color = NX.domeBaseColor                 -- v16b: ya no blanco
		ball.Reflectance = 0
		ball.Transparency = 1

		local decals = {}

		-- v16b: un Decal por cada cara: la textura cubre toda la esfera, no solo un lado
		for _, nid in ipairs(Enum.NormalId:GetEnumItems()) do
			local d = Instance.new("Decal")
			d.Name = "BolaTex_" .. nid.Name
			d.Face = nid
			d.Color3 = Color3.new(1, 1, 1)
			d.Transparency = 1
			d.Texture = NX.domeTex
			d.Parent = ball
			decals[#decals + 1] = d
		end

		ball.Parent = entry.part
		entry.dome = ball
		entry.domeDecals = decals
		entry.domeTexApplied = NX.domeTex
		entry.domeSpin = 0
	end

	-- la textura se resolvio / cambio mientras tanto: se aplica a las 6 caras
	if entry.domeTexApplied ~= NX.domeTex then
		entry.domeTexApplied = NX.domeTex
		for _, d in ipairs(entry.domeDecals) do
			d.Texture = NX.domeTex
		end
	end

	-- cuanto sale: smoothstep sobre la visibilidad suavizada
	local s = cur * cur * (3 - 2 * cur)

	local R = math.max(0.3, m.width * NX.domeSize * 0.5)   -- radio de la bola
	local out = math.clamp(NX.domeOut * (NX.belly / 0.2), 0.1, 1.6)   -- stepper "Tamano de la bola" escala cuanto sale
	local depth = R * out * s

	-- opacidad: la textura se ve completa desde que la bola ya empezo a salir (no a medias hasta pegarte)
	local alpha = math.clamp(cur * 3, 0, 1)
	alpha = alpha * alpha * (3 - 2 * alpha)

	ball.Transparency = 1 - alpha

	for _, d in ipairs(entry.domeDecals) do
		d.Transparency = 1 - alpha
	end

	-- orientacion: Z local = hacia afuera de la pared; gira sobre ese eje con el remolino
	local f = entry.face.Unit
	local up = entry.tallDir or Vector3.new(0, 1, 0)
	local side = up:Cross(f)

	if side.Magnitude < 0.05 then
		side = Vector3.new(1, 0, 0):Cross(f)
	end

	side = side.Unit
	up = f:Cross(side)

	-- sentido del remolino de Rick Portal: horario visto de frente (giro negativo sobre +Z); NX.domeSpinDir = -1 lo invierte
	entry.domeSpin = ((entry.domeSpin or 0) - NX.domeSpinDir * NX.domeSpinSpeed * dt) % 360

	ball.Size = Vector3.new(R * 2, R * 2, R * 2)
	ball.CFrame = CFrame.fromMatrix(cf.Position + f * (depth - R + 0.05), side, up)
		* CFrame.Angles(0, 0, math.rad(entry.domeSpin))
end

-- Cada frame: giro, animacion de apertura y pulso
function NX.TickEntry(entry, dt)

	local part = entry.part

	if entry.closed or not (part and part.Parent) then
		return
	end

	-- v16: portal real de Rick Portal FULL (no gira ni usa las capas viejas)
	if entry.rick then
		NX.RickTick(entry, dt)
		return
	end

	local boost = 1
	local dep = NX.DepthStep(entry, dt)   -- v14: 0 = plano, 1 = hundido

	if NX.portalAnims then

		local f = 1
		local wr = 1
		local dirty = false

		if entry.openT then
			entry.openT += dt
			local a = math.clamp(entry.openT / NX.openTime, 0, 1)
			f = NX.OpenEase(a)   -- v9: el ancho y el alto crecen juntos (asi se ve en los videos)
			boost = 1 + (1 - a) * 6
			dirty = true

			if a >= 1 then
				entry.openT = nil
			end
		end

		if entry.pulseT then
			entry.pulseT += dt
			local a = math.clamp(entry.pulseT / 0.35, 0, 1)
			f *= 1 + 0.25 * math.sin(a * math.pi)
			boost += math.sin(a * math.pi) * 3
			dirty = true

			if a >= 1 then
				entry.pulseT = nil
			end
		end

		-- v14: mientras esta hundido el portal "respira" (se estira un poco a lo ancho)
		if dep > 0.005 then
			wr = 1 + 0.05 * dep * math.sin(os.clock() * 8)
			entry.thinR = 1 + NX.bulge * dep   -- v14: el grosor crece hacia ti (flaco -> gordo)
			dirty = true
			entry.depthActive = true
		elseif entry.depthActive then
			entry.depthActive = nil
			entry.thinR = nil
			dirty = true
		end

		if dirty or entry.dirty then
			NX.SetScale(entry, f, wr)
			entry.dirty = dirty
		end

	elseif entry.openT or entry.pulseT or entry.dirty then

		entry.openT = nil
		entry.pulseT = nil
		entry.dirty = nil
		NX.SetScale(entry, 1)
	end

	if entry.unit and math.abs(NX.widthMul - NX.heightMul) > 0.01 then
		-- portal ovalado: no gira (el ovalo daria vueltas), solo se balancea
		local goal = 8 * math.sin(os.clock() * 3)
		local d = ((goal - entry.spin + 180) % 360) - 180

		entry.spin = (entry.spin + d * math.min(1, dt * 10)) % 360
	else
		entry.spin = (entry.spin + SPIN_SPEED * boost * dt) % 360
	end
	part.CFrame = NX.PartCF(entry)
	NX.DepthDraw(entry, 1)   -- v14
end

-- Apertura: nace chiquito, gira muy rapido, crece con rebote y suelta chispas
function NX.StartOpen(entry)

	-- v16: el portal real ya trae su propia apertura (8 poses con rafaga)
	if entry.rick then
		return
	end

	if not NX.portalAnims then
		NX.SetScale(entry, 1)
		return
	end

	-- v8: primero el chispazo de la descarga (0.12 s) y luego el portal crece
	entry.openT = 0
	NX.SetScale(entry, 0.15)

	local part = entry.part

	pcall(function()
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(PORTAL_COLOR)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new(0.5, 0)
		pe.Lifetime = NumberRange.new(0.35, 0.7)
		pe.Speed = NumberRange.new(8, 20)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = 0
		pe.Parent = part
		pe:Emit(35)
		Debris:AddItem(pe, 1.5)
	end)

	local light = part:FindFirstChildOfClass("PointLight")

	if light then
		light.Brightness = 14
		TweenService:Create(light, TweenInfo.new(0.6), { Brightness = 3 }):Play()
	end
end

-- Recalcula las medidas de un portal ya abierto (tamano, ancho y alto) y mantiene
-- los pies en el suelo si esta parado
function NX.ResizeEntry(entry)

	entry.sizeMul = PORTAL_SIZE

	local m = entry.measure

	if m and entry.unit then

		local oldH = m.height
		local oldT = m.thickness

		NX.FillMeasure(m, entry.unit, PORTAL_SIZE)

		local delta

		if entry.standSign then
			delta = Vector3.new(0, entry.standSign * (m.height - oldH) / 2, 0)
		else
			delta = (entry.face or entry.normal) * ((m.thickness - oldT) / 2)
		end

		entry.position += delta

		if entry.exit then
			entry.exit += delta
		end

		entry.radius = math.max(ENTER_RADIUS, m.width * 0.5)
	end

	entry.dirty = true
end

function NX.RefreshDims()

	for _, e in ipairs(Portals) do
		NX.ResizeEntry(e)
	end

	for _, e in ipairs(NX.Extras) do
		NX.ResizeEntry(e)
	end
end

function NX.SetPortalSize(v)
	PORTAL_SIZE = v
	NX.RefreshDims()
end

function NX.SetPortalWidth(v)
	NX.widthMul = v
	NX.RefreshDims()
end

function NX.SetPortalHeight(v)
	NX.heightMul = v
	NX.RefreshDims()
end

--------------------------------------------------
-- PORTAL DE SALIDA DETRAS DEL JUGADOR OBJETIVO
--------------------------------------------------

local function FlatLook(cf)
	local lv = cf.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)

	if f.Magnitude < 0.01 then
		return Vector3.new(0, 0, 1)
	end

	return f.Unit
end

-- Punto en el suelo DETRAS del jugador (lejos pero no tanto) y hacia donde mira el
function NX.BehindSpot(tRoot)

	local look = FlatLook(tRoot.CFrame)
	local origin = tRoot.Position
	local dist = NX.behindDist

	-- Si hay una pared detras, acerca el portal para que no quede dentro
	local wall = CastValid(origin, -look * (dist + 3))

	if wall then
		dist = math.max(3.5, (wall.Position - origin).Magnitude - 3)
	end

	local pos = origin - look * dist

	local g = CastValid(pos + Vector3.new(0, 4, 0), Vector3.new(0, -26, 0))
	local groundY = g and g.Position.Y or (origin.Y - 3)

	return Vector3.new(pos.X, groundY, pos.Z), look
end

local function ApplyExitPose(e, ground, face)

	local height = e.measure and e.measure.height or 5

	e.normal = face
	e.face = face
	e.look = face
	e.tallDir = Vector3.new(0, 1, 0)
	e.position = ground + Vector3.new(0, height / 2, 0)

	-- Donde apareces: delante del portal, mirando hacia la espalda del jugador
	e.exit = Vector3.new(ground.X, ground.Y + 3.2, ground.Z) + face * NX.behindGap
end

function NX.MakeExit(ground, face)

	local ok, part, measure, unit, meshObj = pcall(CreatePortalPart)

	if not ok or not part then
		return nil
	end

	local e = {
		part = part,
		measure = measure,
		unit = unit,
		mesh = meshObj,
		sizeMul = PORTAL_SIZE,
		spin = 0,
		radius = measure and math.max(ENTER_RADIUS, measure.width * 0.5) or ENTER_RADIUS,
		enterDepth = NX.wallDepth,
		standSign = 1,
		isExit = true,
		expire = os.clock() + 2,   -- v7: visible 2 s y se desvanece
	}

	ApplyExitPose(e, ground, face)

	part.CFrame = EntryCFrame(e)
	part.Parent = PortalFolder

	PlaySound(SOUND_OPEN, part)

	table.insert(NX.Extras, e)
	NX.AttachRick(e, true)
	NX.StartOpen(e)

	return e
end

-- Crea (o recoloca si el jugador se movio) el portal de salida detras del objetivo
function NX.PlaceBehind(entry, tRoot)

	local ground, face = NX.BehindSpot(tRoot)

	local ex = entry.partner
	local alive = ex and ex.part and ex.part.Parent and not ex.closed

	if alive then

		local moved = ex.refPos and (ex.refPos - tRoot.Position).Magnitude or math.huge
		local same = ex.refLook and ex.refLook:Dot(face) or -1

		if moved < 2.5 and same > 0.93 then
			return ex
		end

		ApplyExitPose(ex, ground, face)
		ex.part.CFrame = EntryCFrame(ex)
		ex.pulseT = 0

	else

		ex = NX.MakeExit(ground, face)

		if ex then
			entry.partner = ex
			ex.partner = entry
		end
	end

	if ex then
		ex.refPos = tRoot.Position
		ex.refLook = face
	end

	return ex, ground, face
end

-- Con quien esta conectado un portal (para ver la mano pasar al otro lado)
function NX.PartnerOf(entry)

	local p = entry.partner

	if p and p.part and p.part.Parent and not p.closed then
		return p
	end

	if entry.isExit or entry.target or DestPlaceId then
		return nil
	end

	local count = #Portals

	if count >= 2 then

		local idx = table.find(Portals, entry)

		if idx then
			local other = Portals[idx % count + 1]

			if other and other ~= entry and other.part and other.part.Parent then
				return other
			end
		end
	end

	return nil
end

-- v13: estructura a la que pertenece una pieza.
-- Si esta dentro de un Model, la estructura es ese Model; si no, es la pieza misma.
function NX.StructureOf(inst)

	if typeof(inst) ~= "Instance" or not inst:IsDescendantOf(workspace) then
		return nil
	end

	local model = inst:FindFirstAncestorOfClass("Model")

	if model and model ~= workspace then
		return model
	end

	return inst
end

-- v13: true si los dos portales estan puestos en la misma estructura
function NX.SameStructure(a, b)

	local sa = a and NX.StructureOf(a.hit)
	local sb = b and NX.StructureOf(b.hit)

	return sa ~= nil and sa == sb
end

-- v15: VELOCIDAD CONSERVADA. La velocidad con la que entras (en el marco del portal A) sale girada 180 grados
-- por el portal B: lo que iba hacia adentro sale hacia afuera con la misma rapidez (caer por un portal del
-- suelo te saca disparado del otro, caminar te saca caminando). Si vas casi quieto se usa el empujon suave de siempre.
NX.carryMin = 8        -- por debajo de esta rapidez (studs/s) se usa el empujon suave
NX.carryOutMin = 12    -- salida minima hacia afuera, para no quedarte pegado dentro del portal

function NX.CarryVel(a, b, vIn, Fa, Fb, default)

	if typeof(vIn) ~= "Vector3" or not (a and b and Fa and Fb) or vIn.Magnitude < NX.carryMin then
		return default
	end

	Fa, Fb = Fa.Unit, Fb.Unit

	-- portal de pared: si ibas "hacia la cara", la cara de entrada es la contraria
	if math.abs(Fa.Y) < 0.8 and vIn:Dot(Fa) > 0 then
		Fa = -Fa
	end

	local function basis(F, tall)

		local t = tall or Vector3.new(0, 1, 0)

		t = t - F * t:Dot(F)

		if t.Magnitude < 0.05 then
			t = (math.abs(F.Y) < 0.9) and Vector3.new(0, 1, 0) or Vector3.new(0, 0, 1)
			t = t - F * t:Dot(F)
		end

		t = t.Unit

		return t, F:Cross(t)
	end

	local ta, sa = basis(Fa, a.tallDir)
	local tb, sb = basis(Fb, b.tallDir)

	local x, y, z = vIn:Dot(Fa), vIn:Dot(ta), vIn:Dot(sa)

	-- giro de 180 grados sobre el eje alto del portal: cara -> -cara, lado -> -lado
	local out = Fb * (-x) + tb * y - sb * z

	local o = out:Dot(Fb)

	if o < NX.carryOutMin then
		out += Fb * (NX.carryOutMin - o)
	end

	return out
end

local function GetTallDir(position, normal)

	local up = Vector3.new(0, 1, 0)
	local dir = up

	if math.abs(normal.Y) > 0.8 then

		dir = Vector3.new(0, 0, -1)

		local root = Character:FindFirstChild("HumanoidRootPart")

		if root then

			local d = position - root.Position
			d = Vector3.new(d.X, 0, d.Z)

			if d.Magnitude > 0.01 then
				dir = d.Unit
			end
		end
	end

	local tall = dir - normal * dir:Dot(normal)

	if tall.Magnitude < 0.01 then
		tall = Vector3.new(1, 0, 0) - normal * normal.X
	end

	return tall.Unit
end

local function FitPortal(center, face, tallDir, measure)

	local third = face:Cross(tallDir)
	local halfH = measure.height / 2
	local halfW = measure.width / 2

	local samples = {}

	for i = 0, 7 do

		local ang = i / 8 * math.pi * 2

		table.insert(
			samples,
			tallDir * math.cos(ang) * halfH
				+ third * math.sin(ang) * halfW
		)
	end

	local lift = 0.25
	local maxShift = math.min(halfH, halfW) * 0.8
	local moved = Vector3.new(0, 0, 0)

	for _ = 1, 6 do

		local push = Vector3.new(0, 0, 0)
		local origin = center + moved + face * lift

		for _, off in ipairs(samples) do

			local length = off.Magnitude
			local dir = off / length

			local hit = CastValid(origin, off)

			if hit then

				local missing = length - (hit.Position - origin).Magnitude
				push -= dir * (missing + 0.05)

			else

				local support = CastValid(
					origin + off,
					-face * (lift + measure.thickness + 1)
				)

				if not support then
					push -= dir * 0.4
				end
			end
		end

		if push.Magnitude < 0.05 then
			break
		end

		if push.Magnitude > 1.5 then
			push = push.Unit * 1.5
		end

		moved += push

		if moved.Magnitude > maxShift then
			moved = moved.Unit * maxShift
			break
		end
	end

	return center + moved
end

--------------------------------------------------
-- RECONOCIMIENTO DE TERRENO
--------------------------------------------------

local function Det3(a, b, c, d, e, f, g, h, i)
	return a * (e * i - f * h)
		- b * (d * i - f * g)
		+ c * (d * h - e * g)
end

local function FitTerrain(base, normal, tallDir, measure)

	local third = normal:Cross(tallDir)
	local halfH = measure.height / 2 * 0.9
	local halfW = measure.width / 2 * 0.9

	local grid = math.max(TERRAIN_GRID, 3)

	local pts = {}

	for i = 0, grid - 1 do
		for j = 0, grid - 1 do

			local u = (i / (grid - 1) * 2 - 1) * halfH
			local v = (j / (grid - 1) * 2 - 1) * halfW

			if (u / halfH) ^ 2 + (v / halfW) ^ 2 <= 1.05 then

				local origin = base + tallDir * u + third * v + normal * 4
				local hit = CastValid(origin, -normal * 9)

				if hit then
					table.insert(pts, {
						u = u,
						v = v,
						h = (hit.Position - base):Dot(normal),
						pos = hit.Position
					})
				end
			end
		end
	end

	if #pts < 4 then
		return base + normal * (measure.thickness / 2 + 0.03), normal, tallDir
	end

	local n = #pts
	local Suu, Suv, Svv, Su, Sv, Suh, Svh, Sh = 0, 0, 0, 0, 0, 0, 0, 0

	for _, p in ipairs(pts) do
		Suu += p.u * p.u
		Suv += p.u * p.v
		Svv += p.v * p.v
		Su += p.u
		Sv += p.v
		Suh += p.u * p.h
		Svh += p.v * p.h
		Sh += p.h
	end

	local D = Det3(Suu, Suv, Su, Suv, Svv, Sv, Su, Sv, n)

	local a, b, c = 0, 0, Sh / n

	if math.abs(D) > 1e-4 then
		a = Det3(Suh, Suv, Su, Svh, Svv, Sv, Sh, Sv, n) / D
		b = Det3(Suu, Suh, Su, Suv, Svh, Sv, Su, Sh, n) / D
		c = Det3(Suu, Suv, Suh, Suv, Svv, Svh, Su, Sv, Sh) / D
	end

	local face = (normal - tallDir * a - third * b).Unit

	if face:Dot(normal) < 0.5 then
		face = (normal + face).Unit
	end

	local tall = tallDir - face * tallDir:Dot(face)

	if tall.Magnitude < 0.01 then
		tall = tallDir
	end

	tall = tall.Unit

	local planePoint = base + normal * c
	local maxD = 0

	for _, p in ipairs(pts) do
		local d = (p.pos - planePoint):Dot(face)

		if d > maxD then
			maxD = d
		end
	end

	maxD = math.min(maxD, TERRAIN_MAX_RISE)

	planePoint += face * maxD

	return planePoint + face * (measure.thickness / 2 + 0.03), face, tall
end

local function IsFiniteVec(v)
	return typeof(v) == "Vector3"
		and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

local function OpenPortal(position, normal, flying, hitInst)

	-- v3: un portal SUSPENDIDO EN EL AIRE tiene su salida orientada HACIA ABAJO (gravedad):
	-- se sale por debajo y se cae, nunca disparado hacia arriba
	if flying then
		normal = Vector3.new(0, -1, 0)
	end

	local part, measure, unit, meshObj = CreatePortalPart()

	-- Respeta el maximo de portales (cierra los mas viejos)
	while #Portals >= MAX_PORTALS and #Portals > 0 do
		ClosePortal(table.remove(Portals, 1))
	end

	local standing = false
	local standSign = nil

	if StandMode and not flying and math.abs(normal.Y) > 0.8 then

		standing = true

		local height = measure and measure.height or 5
		local sign = normal.Y > 0 and 1 or -1
		standSign = sign

		local dir = Vector3.new(0, 0, 1)
		local root = Character:FindFirstChild("HumanoidRootPart")

		if root then
			local d = root.Position - position
			d = Vector3.new(d.X, 0, d.Z)

			if d.Magnitude > 0.01 then
				dir = d.Unit
			end
		end

		normal = dir
		position = position + Vector3.new(0, sign * height / 2, 0)
	end

	local entry = {
		part = part,
		measure = measure,
		unit = unit,
		mesh = meshObj,
		sizeMul = PORTAL_SIZE,
		standSign = standSign,
		normal = normal,
		position = position + normal * 0.05,
		face = normal,
		tallDir = Vector3.new(0, 1, 0),
		look = normal,
		exit = position + normal * 3,
		radius = ENTER_RADIUS,
		enterDepth = 2.2,
		spin = 0,
		flying = flying and true or false,
		backDepth = flying and 4.5 or nil,
		hit = (not flying) and hitInst or nil,   -- v13: pieza donde se puso el portal (para "misma estructura")
	}

	if AUTO_ALIGN and measure then

		local tallDir = GetTallDir(position, normal)

		local offset = measure.thickness / 2 + 0.03
		local center = position + normal * offset

		if not standing and not flying and not PLACE_EXACT then
			center = FitPortal(center, normal, tallDir, measure)
		end

		local face = normal

		if TERRAIN_FIT and not standing and not flying then
			local base = center - normal * offset
			local okFit, c2, f2, t2 = pcall(FitTerrain, base, normal, tallDir, measure)

			-- Si el ajuste al terreno falla o da valores invalidos, usa el portal plano
			if okFit and IsFiniteVec(c2) and IsFiniteVec(f2) and IsFiniteVec(t2) then
				center, face, tallDir = c2, f2, t2
			end
		end

		entry.position = center
		entry.face = face
		entry.tallDir = tallDir
		entry.radius = math.max(ENTER_RADIUS, measure.width * 0.5)

		if math.abs(normal.Y) > 0.8 then

			entry.enterDepth = 4.5

			local flat = Vector3.new(tallDir.X, 0, tallDir.Z)

			if flat.Magnitude > 0.01 then
				entry.look = flat.Unit
			else
				entry.look = Vector3.new(0, 0, -1)
			end

			entry.exit = center + face * 3

		else

			entry.enterDepth = NX.wallDepth

			local look = Vector3.new(normal.X, 0, normal.Z)

			if look.Magnitude > 0.01 then
				entry.look = look.Unit
			else
				entry.look = Vector3.new(0, 0, 1)
			end

			entry.exit = center + face * 3

			local down = CastValid(
				entry.exit,
				Vector3.new(0, -(measure.height + 6), 0)
			)

			if down and not flying then
				entry.exit = Vector3.new(
					entry.exit.X,
					down.Position.Y + 3,
					entry.exit.Z
				)
			end
		end
	end

	part.CFrame = EntryCFrame(entry)
	part.Parent = PortalFolder

	PlaySound(SOUND_OPEN, part)

	table.insert(Portals, entry)

	-- v16: portal real de Rick Portal FULL
	NX.AttachRick(entry, false)

	-- animacion de apertura
	NX.StartOpen(entry)

	-- Con un jugador marcado, este portal te lleva hasta el y el portal de
	-- salida se abre DETRAS de el
	if TargetPlayer then

		local plr = TargetPlayer

		entry.target = plr

		-- El objetivo se gasta con este portal: los siguientes son normales
		if ClearTargetFn then
			ClearTargetFn()
		end

		local tChar = plr.Character
		local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")

		if tRoot then
			local okE, errE = pcall(NX.PlaceBehind, entry, tRoot)

			if not okE then
				warn("Error al crear portal de salida: " .. tostring(errE))
			end
		end
	end
end

--------------------------------------------------
-- RAYO VISUAL
--------------------------------------------------

local function FireBeam(startPos, hitPos)

	local dist = (hitPos - startPos).Magnitude

	if dist < 0.1 then
		return
	end

	local beam = Instance.new("Part")
	beam.Name = "PortalBeam"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanTouch = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = BALL_COLOR
	beam.Size = Vector3.new(0.15, 0.15, dist)
	beam.CFrame = CFrame.lookAt(startPos, hitPos) * CFrame.new(0, 0, -dist / 2)
	beam.Parent = PortalFolder

	-- Velocidad bala: mas alta = el rayo desaparece mas rapido
	local fade = math.clamp(dist / math.max(BALL_SPEED, 1), 0.08, 1)

	TweenService:Create(
		beam,
		TweenInfo.new(fade),
		{ Transparency = 1 }
	):Play()

	Debris:AddItem(beam, fade + 0.05)
end

--------------------------------------------------
-- MANO / BRAZO: animaciones hechas a mano (sin assets)
--   * el brazo derecho apunta al cursor (PC) o al centro / ultimo toque (celular)
--   * retroceso y destello al disparar
--   * la mano y la pistola SALEN por el otro portal cuando las metes en uno
--------------------------------------------------

function NX.FindArm()

	local char = Character

	if not char then
		return nil
	end

	local m = char:FindFirstChild("RightShoulder", true) or char:FindFirstChild("Right Shoulder", true)

	if not (m and m:IsA("Motor6D") and m.Part0 and m.Part1) then
		return nil
	end

	local pieces = {}

	for _, n in ipairs({ "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm" }) do
		local p = char:FindFirstChild(n)

		if p and p:IsA("BasePart") then
			table.insert(pieces, p)
		end
	end

	return {
		motor = m,
		pieces = pieces,
		elbow = char:FindFirstChild("RightElbow", true),   -- solo R15
		wrist = char:FindFirstChild("RightWrist", true),   -- solo R15
		waist = char:FindFirstChild("Waist", true),        -- solo R15
		neck = char:FindFirstChild("Neck", true),         -- R6 y R15 (cabeza)
		lshoulder = char:FindFirstChild("LeftShoulder", true) or char:FindFirstChild("Left Shoulder", true),
		lelbow = char:FindFirstChild("LeftElbow", true),   -- solo R15
		r6 = (char:FindFirstChild("Right Arm") ~= nil),
	}
end

function NX.RefreshPieces()

	table.clear(NX.pieces)

	if NX.arm then
		for _, p in ipairs(NX.arm.pieces) do
			table.insert(NX.pieces, p)
		end
	end

	if GunTool and GunTool.Parent == Character then
		for _, d in ipairs(GunTool:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				table.insert(NX.pieces, d)
			end
		end
	end

	-- accesorios pegados al brazo (guantes, brazaletes...): tambien cruzan con su apariencia
	if NX.arm and Character then

		local set = {}

		for _, p in ipairs(NX.arm.pieces) do
			set[p] = true
		end

		for _, acc in ipairs(Character:GetChildren()) do

			if acc:IsA("Accessory") then

				local h = acc:FindFirstChild("Handle")
				local w = h and h:FindFirstChildWhichIsA("Weld")

				if h and h:IsA("BasePart") and w and (set[w.Part0] or set[w.Part1]) and h.Transparency < 0.95 then
					table.insert(NX.pieces, h)
				end
			end
		end
	end
end

-- Perfil del disparo: sube rapido y vuelve con un pequeno rebote (0 = reposo)
function NX.ShotProfile(t)

	if t < 0.05 then
		local s = t / 0.05
		return s * s * (3 - 2 * s)
	end

	local tau = t - 0.05

	-- v3: vuelve SUAVEMENTE a la posicion de apuntado (sin rebote por debajo del reposo)
	return math.exp(-5.5 * tau)
end

-- Rotacion de camino mas corto que lleva el vector a hacia el vector b
function NX.RotFromTo(a, b)

	local d = a:Dot(b)

	if d > 0.9999 then
		return CFrame.new()
	end

	if d < -0.9999 then
		local axis = a:Cross(Vector3.new(1, 0, 0))

		if axis.Magnitude < 0.01 then
			axis = a:Cross(Vector3.new(0, 0, 1))
		end

		return CFrame.fromAxisAngle(axis.Unit, math.pi)
	end

	return CFrame.fromAxisAngle(a:Cross(b).Unit, math.acos(math.clamp(d, -1, 1)))
end

-- Marco del portal SIN el giro de la animacion: x = derecha, y = arriba, z = hacia afuera
function NX.PortalFrame(e)

	local face = e.face.Unit
	local up = e.tallDir - face * e.tallDir:Dot(face)

	if up.Magnitude < 0.01 then
		up = Vector3.new(0, 1, 0) - face * face.Y

		if up.Magnitude < 0.01 then
			up = Vector3.new(1, 0, 0)
		end
	end

	up = up.Unit

	return CFrame.fromMatrix(e.position, up:Cross(face), up, face)
end

--------------------------------------------------
-- COPIAS (la parte de la mano que cruza aparece en el otro portal)
--------------------------------------------------

-- Copia visual del personaje COMPLETO (ropa, colores, texturas y accesorios incluidos).
-- Se clona el modelo entero (no pieza por pieza) para que la ropa se siga dibujando; todo
-- queda anclado y sin colision / consulta / toque, y se oculta salvo las piezas que cruzan.
function NX.BuildGhostModel()

	local char = Character

	NX.ClearGhosts()

	if not char then
		return false
	end

	local ok, model = pcall(function()
		return char:Clone()
	end)

	if not ok or not model then
		return false
	end

	local orig = char:GetDescendants()
	local copy = model:GetDescendants()

	if #orig ~= #copy then
		pcall(function() model:Destroy() end)
		return false
	end

	local map = {}

	for i, o in ipairs(orig) do

		local c = copy[i]

		if o:IsA("BasePart") and c and c.ClassName == o.ClassName then
			map[o] = c
		end
	end

	for _, d in ipairs(copy) do

		if d:IsA("BaseScript")
			or d:IsA("JointInstance")
			or d:IsA("WeldConstraint")
			or d:IsA("Constraint")
			or d:IsA("Sound")
			or d:IsA("ParticleEmitter")
			or d:IsA("Beam")
			or d:IsA("Trail")
			or d:IsA("ForceField") then

			pcall(function() d:Destroy() end)

		elseif d:IsA("BasePart") then

			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			d.CastShadow = false

		elseif d:IsA("Humanoid") then

			pcall(function()
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				d.BreakJointsOnDeath = false
				d.RequiresNeck = false
			end)
		end
	end

	model.Name = "PortalGhostModel"

	NX.ghostHide = {}

	-- todo oculto al inicio; solo se muestran las piezas que cruzan el portal
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			NX.Hide(NX.ghostHide, d, true)
		end
	end

	model.Parent = PortalFolder

	NX.ghostModel = model
	NX.ghostMap = map
	NX.ghostChar = char

	return true
end

function NX.GetGhost(p)

	local key = (GunTool and GunTool.Parent == Character) and GunTool or false

	if not NX.ghostModel
		or not NX.ghostModel.Parent
		or NX.ghostChar ~= Character
		or NX.ghostKey ~= key then

		-- las partes reales no pueden estar ocultas al clonar (si no, la copia nace invisible)
		NX.UnhideAll(NX.hideStore)

		if not NX.BuildGhostModel() then
			NX.ghostKey = key
			return nil
		end

		NX.ghostKey = key
	end

	return NX.ghostMap[p]
end

function NX.ShowGhost(g, on)

	if on then

		if not NX.ghostOn[g] then
			NX.ghostOn[g] = true
			NX.Hide(NX.ghostHide, g, false)
		end

	elseif NX.ghostOn[g] then
		NX.ghostOn[g] = nil
		NX.Hide(NX.ghostHide, g, true)
	end
end

function NX.ClearGhosts()

	if NX.ghostModel then
		pcall(function() NX.ghostModel:Destroy() end)
	end

	for _, g in pairs(NX.ghosts) do
		pcall(function() g:Destroy() end)
	end

	table.clear(NX.ghosts)

	NX.ghostModel = nil
	NX.ghostMap = {}
	NX.ghostOn = {}
	NX.ghostHide = {}
	NX.ghostKey = nil
	NX.ghostChar = nil

	-- devuelve la apariencia original de las partes reales
	NX.UnhideAll(NX.hideStore)
end

function NX.UpdateSeeThrough()

	local shown = {}
	local hidden = {}

	if NX.seeThrough and not NX.em and not DestPlaceId and #NX.pieces > 0 then

		local function consider(entry)

			if entry.closed or not (entry.part and entry.part.Parent) or not entry.measure then
				return
			end

			local partner = NX.PartnerOf(entry)

			if not partner then
				return
			end

			local A = NX.PortalFrame(entry)
			local zAxis = A.ZVector
			local hh = entry.measure.height * 0.5
			local hw = entry.measure.width * 0.5
			local B = nil

			for _, p in ipairs(NX.pieces) do

				if p.Parent and not shown[p] then

					local cf = p.CFrame
					local rel = A:PointToObjectSpace(cf.Position)
					local sz = p.Size

					-- cuanto sobresale la pieza hacia el plano del portal
					local ext = 0.5 * (
						math.abs(cf.RightVector:Dot(zAxis)) * sz.X
						+ math.abs(cf.UpVector:Dot(zAxis)) * sz.Y
						+ math.abs(cf.LookVector:Dot(zAxis)) * sz.Z
					)

					if rel.Z - ext < 0.05
						and rel.Z > -6
						and (rel.X / hw) ^ 2 + (rel.Y / hh) ^ 2 <= 1.1 then

						B = B or (NX.PortalFrame(partner) * NX.rot180)

						local g = NX.GetGhost(p)

						if g then
							g.CFrame = B * A:ToObjectSpace(cf)
							NX.ShowGhost(g, true)
							shown[p] = true

							-- la pieza ya paso del plano: se oculta la real
							if rel.Z < 0 then
								hidden[p] = true
							end
						end
					end
				end
			end
		end

		for _, e in ipairs(Portals) do
			consider(e)
		end

		for _, e in ipairs(NX.Extras) do
			consider(e)
		end
	end

	for p, g in pairs(NX.ghostMap) do
		if not shown[p] and NX.ghostOn[g] then
			NX.ShowGhost(g, false)
		end
	end

	-- la pieza real que ya paso del plano se oculta con Transparency (nunca con LTM)
	for _, p in ipairs(NX.pieces) do
		NX.Hide(NX.hideStore, p, hidden[p] == true)
	end

	-- piezas que ya no estan en la lista (soltaste la pistola, etc.) vuelven a la normalidad
	for p in pairs(NX.hideStore) do
		if not table.find(NX.pieces, p) then
			NX.Hide(NX.hideStore, p, false)
		end
	end
end

--------------------------------------------------
-- APUNTAR: el brazo sigue el cursor
--------------------------------------------------

-- v4: ANIMACIONES DEL PERSONAJE hechas a mano (sin assets), R6 y R15:
--   * SACAR la pistola: la mano sale de la cadera, sube con rebote; torso, cabeza y brazo izquierdo acompañan
--   * APUNTAR: brazo derecho al cursor, cabeza mira al objetivo, respiración suave, brazo izquierdo de equilibrio
--   * DISPARAR: retroceso del hombro, codo y muñeca (R15), el torso se echa atrás y la cabeza cabecea

-- Apaga las animaciones de herramienta por defecto (levantan el brazo solas y pelean con las nuestras)
function NX.StopToolTracks(hum)

	local animator = hum:FindFirstChildOfClass("Animator")

	if not animator then
		return
	end

	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do

		if string.find(string.lower(tr.Name), "tool", 1, true) then
			pcall(function()
				tr:Stop(0.1)
			end)
		end
	end
end

-- Pose del hombro derecho segun el script original (R6). Devuelve el Transform del Motor6D:
-- el brazo termina en C0 * D, igual que al animar C0 en el original.
function NX.vmRestore()

	local m = NX.vmMotor

	if m and m.Parent and NX.vmBase then
		m.C0 = NX.vmBase
	end

	NX.vmMotor = nil
	NX.vmBase = nil
end

function NX.VMCF(c)
	return CFrame.Angles(math.rad(c.rot.X), math.rad(c.rot.Y), math.rad(c.rot.Z)) * CFrame.new(c.off)
end

function NX.VMPose(dt)

	local V = NX.vm
	local A = NX.VMCF(V.A)
	local B = NX.VMCF(V.B)
	local U = NX.VMCF(V.up)
	local Utw = U * CFrame.Angles(0, math.rad(V.twist), 0)
	local I = CFrame.new() -- pose NORMAL (la animacion predeterminada de Roblox al equipar un tool)

	local D = I

	-- EQUIPAR: la mano gira mientras sube -> se asienta en la pose "up" con rebote (Back Out)
	-- -> vuelve a la pose normal de sostener el tool
	if NX.vmEquipT then

		NX.vmEquipT += dt
		local t = NX.vmEquipT
		local t1 = V.twistT
		local t2 = t1 + V.up.t
		local t3 = t2 + V.backT

		if t < t1 then
			local a = t / t1
			D = I:Lerp(Utw, 1 - (1 - a) * (1 - a))
		elseif t < t2 then
			D = Utw:Lerp(U, NX.EaseOutBack((t - t1) / V.up.t))
		elseif t < t3 then
			D = U:Lerp(I, math.sin((t - t2) / V.backT * math.pi / 2))
		else
			NX.vmEquipT = nil
		end
	end

	-- DISPARAR (v11): la mano SUBE con retroceso (Back Out) y vuelve a la pose normal (Sine Out)
	if NX.vmShotT then

		NX.vmShotT += dt
		local t = NX.vmShotT
		local tUp = V.kickT or 0.1
		-- v12: giro del brazo sobre el eje del hombro (cabeceo): + = el brazo SUBE
		local K = CFrame.Angles(0, 0, math.rad(V.kick or 40))

		if t < tUp then
			D = I:Lerp(K, NX.EaseOutBack(t / tUp))
		elseif t < tUp + V.backT then
			D = K:Lerp(I, math.sin((t - tUp) / V.backT * math.pi / 2))
		else
			NX.vmShotT = nil
		end
	end

	return D
end

function NX.UpdateArm(dt)

	-- durante la salida de un portal el brazo lo mueve la animacion de salida
	if NX.em then
		return
	end

	local char = Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")

	local want = (ToolEquipped and hum and hum.Health > 0) and 1 or 0

	if not NX.arm or not NX.arm.motor.Parent then

		if os.clock() - NX.lastArmSearch > 0.5 then
			NX.lastArmSearch = os.clock()
			NX.arm = NX.FindArm()
			NX.RefreshPieces()
		end

		if not NX.arm then
			return
		end
	end

	if not NX.anims then
		NX.vmEquipT = nil
		NX.vmShotT = nil
	end

	NX.aimWeight += (want - NX.aimWeight) * (1 - math.exp(-10 * dt))

	if want == 0 and NX.aimWeight < 0.01 then
		NX.aimWeight = 0
		NX.aimDir = nil
		NX.vmEquipT = nil
		NX.vmShotT = nil
		NX.vmRestore()
		return
	end

	local m = NX.arm.motor
	local p0 = m.Part0

	if not (p0 and m.Part1) then
		return
	end

	local S = p0.CFrame * m.C0

	-- Punto de mira: SOLO se usa para sacar el rayo y la punta de la pistola (no mueve el brazo)
	local dir

	if NX.aimArm then

		local cam = workspace.CurrentCamera
		local ray

		if NX.aimTouch and os.clock() < NX.aimTouchUntil and cam then
			ray = cam:ScreenPointToRay(NX.aimTouch.X, NX.aimTouch.Y)
		else
			ray = GetAimRay()
		end

		if not ray then
			return
		end

		local rdir = ray.Direction.Unit
		local hit = CastValid(ray.Origin, rdir * 600)
		local target = hit and hit.Position or (ray.Origin + rdir * 600)
		local v = target - S.Position

		dir = (v.Magnitude < 1.5) and rdir or v.Unit
	else
		local look = root and root.CFrame.LookVector or p0.CFrame.LookVector
		dir = Vector3.new(look.X, 0.1, look.Z).Unit
	end

	if NX.aimDir then

		local mixed = NX.aimDir:Lerp(dir, 1 - math.exp(-28 * dt))

		NX.aimDir = (mixed.Magnitude > 0.01) and mixed.Unit or dir
	else
		NX.aimDir = dir
	end

	-- v5: UNICA animacion del brazo = la del script original (equipar con giro de mano / disparo con brazo arriba).
	-- Solo R6. Todo lo demas (cabeza, cintura, codo, muneca, brazo izquierdo, retroceso) ya no se anima.
	-- Igual que el original: se mueve C0 y la animacion de herramienta de Roblox (la que levanta el brazo)
	-- sigue corriendo por debajo.
	-- v6: solo se toca el C0 MIENTRAS corre una animacion; al terminar se restaura y Roblox
	-- deja el brazo en su pose normal de tool.
	if NX.anims and NX.arm.r6 and want == 1 and (NX.vmEquipT or NX.vmShotT) then

		if NX.vmMotor ~= m or not NX.vmBase then
			NX.vmRestore()
			NX.vmMotor = m
			NX.vmBase = m.C0
		end

		m.C0 = NX.vmBase * NX.VMPose(dt)
	else
		NX.vmRestore()
	end
end

--------------------------------------------------
-- SALIDA ANIMADA: sacas una pata del portal, luego la otra y sales
--   * portal de pared: asoma la pierna derecha, luego la izquierda y al final sale el cuerpo
--   * portal de suelo: asoma la mano derecha, luego la izquierda y subes
--   * lo que todavia esta "dentro" del portal (detras de su plano) se oculta, asi que ves
--     salir las piernas / manos una por una. Solo lo ves tu.
--------------------------------------------------

function NX.Smooth(a)
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

function NX.Seg(u, a, b)
	return math.clamp((u - a) / (b - a), 0, 1)
end

-- Giro de una articulacion Motor6D alrededor del eje X del cuerpo.
-- ang > 0 = el miembro (que cuelga) se mueve hacia ADELANTE
function NX.LimbSwing(motor, ang)
	local c0r = motor.C0.Rotation
	return c0r:Inverse() * CFrame.Angles(ang, 0, 0) * c0r
end

-- Chispas y pulso del portal cada vez que asoma algo
function NX.Spark(entry)

	entry.pulseT = 0
	entry.pulseSign = 0.9   -- v16: sale algo por este portal: la membrana se empuja hacia afuera

	local part = entry.part

	if not (part and part.Parent) then
		return
	end

	pcall(function()
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(PORTAL_COLOR)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new(0.35, 0)
		pe.Lifetime = NumberRange.new(0.25, 0.5)
		pe.Speed = NumberRange.new(6, 14)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = 0
		pe.Parent = part
		pe:Emit(16)
		Debris:AddItem(pe, 1)
	end)
end

function NX.EndEmerge(abort)

	local em = NX.em

	if not em then
		return
	end

	NX.em = nil

	-- las partes ocultas vuelven a su Transparency original (la camara de Roblox no se toca)
	NX.UnhideAll(em.hid)

	for p, v in pairs(em.cc) do
		pcall(function() p.CanCollide = v end)
	end

	for _, m in pairs(em.motors) do
		pcall(function()
			if m.Parent then
				m.Transform = CFrame.new()
			end
		end)
	end

	local root, hum = em.root, em.hum

	if not abort and root and root.Parent then
		root.CFrame = CFrame.new(em.E) * em.rot
		root.AssemblyLinearVelocity = em.launch
		root.AssemblyAngularVelocity = Vector3.zero
	end

	-- el jugador recupera el control
	if hum and hum.Parent then

		hum.PlatformStand = em.ps

		if not abort then
			pcall(function()
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
			end)
		end
	end

	-- cooldown para no volver a entrar al portal por el que acabas de salir
	LastEnter = os.clock()
	Inside = true

	-- v3: en modo colapso los portales se cierran DESPUES de completar el teletransporte
	if not abort then

		if em.b and em.b.isExit then
			-- v7: TP a jugador. El portal por el que entraste se cierra; el de SALIDA (detras del
			-- jugador) se queda visible 2 s y desaparece suave.
			local a = em.a

			if a then
				a.partner = nil

				local i = table.find(Portals, a)

				if i then
					table.remove(Portals, i)
				end

				ClosePortal(a)
			end

			em.b.expire = os.clock() + 2
		else
			pcall(NX.CollapsePair, em.a, em.b)
		end
	end
end

-- b = portal por el que sales | lookAt = punto al que miras (opcional) | launch = empujon final
-- a = portal por el que entraste (se cierra por colapso al terminar, si ese modo esta activo)
function NX.StartEmerge(b, root, lookAt, launch, a, flip)

	if NX.em or not (NX.emerge and NX.portalAnims) then
		return false
	end

	local char = Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if not (hum and root and root.Parent and b and b.face and b.exit and b.position) then
		return false
	end

	local F = b.face.Unit
	local E = b.exit
	local look = b.look or Vector3.new(0, 0, 1)

	-- v12: flip = sales por el lado CONTRARIO de la cara del portal (para conservar tu direccion)
	if flip then
		E = E - 2 * (E - b.position):Dot(F) * F
		F = -F
		look = Vector3.new(F.X, 0, F.Z)
	end

	if lookAt then
		local d = Vector3.new(lookAt.X - E.X, 0, lookAt.Z - E.Z)

		if d.Magnitude > 0.01 then
			look = d.Unit
		end
	end

	-- wall = portal vertical (pared) | floor = horizontal mirando arriba | sky = horizontal mirando
	-- abajo (suspendido en el aire o en un techo)
	local mode = "wall"

	if F.Y >= 0.8 then
		mode = "floor"
	elseif F.Y <= -0.8 then
		mode = "sky"
	end

	local rootCF = root.CFrame
	local rot = CFrame.lookAt(E, E + look).Rotation

	-- en el cielo se asoma de cabeza (la cabeza va por delante) y luego se endereza
	local startRot = rot

	if mode == "sky" then
		startRot = rot * CFrame.Angles(math.pi, 0, 0)
	end

	local base = CFrame.new(E) * startRot

	-- cuanto sobresale el cuerpo (en la direccion de salida) para empezar totalmente dentro
	local parts = {}
	local maxExt = 0.5

	for _, d in ipairs(char:GetDescendants()) do

		if d:IsA("BasePart") and d ~= root then

			local cf = base * rootCF:ToObjectSpace(d.CFrame)
			local sz = d.Size

			local ext = (cf.Position - E):Dot(F)
				+ 0.5 * (
					math.abs(cf.RightVector:Dot(F)) * sz.X
					+ math.abs(cf.UpVector:Dot(F)) * sz.Y
					+ math.abs(cf.LookVector:Dot(F)) * sz.Z
				)

			if ext > maxExt then
				maxExt = ext
			end

			table.insert(parts, d)
		end
	end

	-- articulaciones (R6 y R15): se busca por nombre, lo que no exista se ignora
	local function mot(...)

		for _, n in ipairs({ ... }) do

			local m = char:FindFirstChild(n, true)

			if m and m:IsA("Motor6D") then
				return m
			end
		end

		return nil
	end

	local motors = {
		hipR = mot("RightHip", "Right Hip"),
		hipL = mot("LeftHip", "Left Hip"),
		kneeR = mot("RightKnee"),
		kneeL = mot("LeftKnee"),
		shR = mot("RightShoulder", "Right Shoulder"),
		shL = mot("LeftShoulder", "Left Shoulder"),
		elbR = mot("RightElbow"),
		elbL = mot("LeftElbow"),
		neck = mot("Neck"),
		lean = mot("Waist", "RootJoint"),   -- R15: cintura | R6: unico nexo torso-raiz
	}

	-- altura del hombro y largo del brazo (para apoyar las manos en portales de suelo)
	local shY, armL = 1.0, 2.0

	if motors.shR and motors.shR.Part0 then

		local okS, rel = pcall(function()
			return rootCF:ToObjectSpace(motors.shR.Part0.CFrame * motors.shR.C0).Position
		end)

		if okS and rel then
			shY = rel.Y
		end
	end

	local sumL = 0

	for _, n in ipairs({ "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm" }) do

		local pp = char:FindFirstChild(n)

		if pp and pp:IsA("BasePart") then
			sumL += pp.Size.Y
		end
	end

	if sumL > 1 then
		armL = sumL
	end

	local cc = { [root] = root.CanCollide }

	for _, p in ipairs(parts) do
		cc[p] = p.CanCollide
	end

	NX.ClearGhosts()

	local dE = (E - b.position):Dot(F)
	local dS = -(math.min(maxExt, 9) + 0.15)

	-- puntos de paso de la trayectoria (distancia al plano del portal)
	local dA = math.max(-(0.5 * armL + shY), dS + 0.3)
	local dB = math.max(-(0.4 * armL + shY), dA + 0.2)
	local dU = math.min(math.max(0.85 * armL - shY, dB + 0.3), dE - 0.3)
	local dP = math.max(2.4 - math.min(maxExt, 9), dS + 0.8)

	local marks = { 0, 0.26, 0.52 }

	if mode == "floor" then
		marks = { 0, 0.28, 0.5, 0.78 }
	elseif mode == "sky" then
		marks = { 0, 0.3, 0.58 }
	end

	NX.em = {
		a = a,
		b = b,
		char = char,
		root = root,
		hum = hum,
		F = F,
		P = b.position,
		E = E,
		rot = rot,
		dE = dE,
		dS = dS,
		dA = dA,
		dB = dB,
		dU = dU,
		dP = dP,
		shY = shY,
		L = armL,
		t = 0,
		T = math.max(NX.emergeTime, 0.4),
		mode = mode,
		marks = marks,
		parts = parts,
		motors = motors,
		hid = {},
		cc = cc,
		ps = hum.PlatformStand,
		launch = launch or Vector3.zero,
		phase = 0,
		r6 = (motors.kneeR == nil),   -- R6: piernas rigidas y la inclinacion del torso arrastra las piernas
	}

	-- sin control del jugador mientras dura la animacion
	hum.PlatformStand = true

	NX.UpdateEmerge(0)

	return true
end

-- ===================== v8: ENTRADA CAMINANDO + SALIDA ESTILO RICK Y MORTY =====================
-- Entras CAMINANDO al portal (las partes que pasan el plano se ocultan, piernas en movimiento) y,
-- cuando todo el cuerpo esta dentro, sales por el otro con la salida animada: asoma una pata, luego la
-- otra y sales. En portales de suelo te hundes mas despacio y emerges empujandote con las manos.
-- No hay teletransporte instantaneo. Se puede repetir sin limite (Inside / LastEnter evitan bucles).
NX.sink = true
NX.sinkTimeIn = 0.2    -- minimo de la entrada (s) cuando no hay pared (la entrada de pared dura NX.stepIn)
NX.walkSpeed = 12     -- velocidad de la entrada (studs/s)

function NX.StartSink(a, b, root, lookAt, launch, outward)

	if NX.em or not NX.sink then
		return false
	end

	local char = Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if not (hum and root and root.Parent and a and b and a.face and b.face and a.position and b.position and b.exit) then
		return false
	end

	local Fa, Fb = a.face.Unit, b.face.Unit

	-- portales de cielo / techo (cara hacia abajo): se usa la salida animada directa de siempre
	if Fa.Y <= -0.8 or Fb.Y <= -0.8 then
		return false
	end

	-- v12: en un portal de pared "entrar" es avanzar en el sentido en que ibas, venga del lado que venga
	if math.abs(Fa.Y) < 0.8 and (root.Position - a.position):Dot(Fa) < 0 then
		Fa = -Fa
	end

	local E = b.exit
	local rootCF = root.CFrame
	local look = b.look or Vector3.new(0, 0, 1)
	local flip = false

	-- v12: CONSERVAS TU DIRECCION. Entras avanzando hacia un lado y sales avanzando hacia ese mismo
	-- lado (como en el dibujo): si la cara del portal de salida mira en contra de tu avance, sales por
	-- su otro lado en vez de volver hacia donde entraste.
	if lookAt then

		local d = Vector3.new(lookAt.X - E.X, 0, lookAt.Z - E.Z)

		if d.Magnitude > 0.01 then
			look = d.Unit
		end
	else

		local head

		if math.abs(Fa.Y) < 0.8 then
			head = Vector3.new(-Fa.X, 0, -Fa.Z)
		else
			head = Vector3.new(rootCF.LookVector.X, 0, rootCF.LookVector.Z)
		end

		local Fbe = Fb

		if math.abs(Fb.Y) < 0.8 then

			-- v13: con los 2 portales en la misma estructura NUNCA se sale por detras del portal (dentro / detras de la
			-- pared mirando al portal): siempre sales por el FRENTE del portal de salida, mirando hacia afuera
			if not outward and head.Magnitude > 0.01 and Fb:Dot(head.Unit) < 0 then
				flip = true
				Fbe = -Fb
				E = E - 2 * (E - b.position):Dot(Fb) * Fb
			end

			look = Vector3.new(Fbe.X, 0, Fbe.Z)

		elseif head.Magnitude > 0.01 then
			look = head
		end

		if look.Magnitude > 0.01 then
			look = look.Unit
		end

		-- punto al que mira al salir (StartEmerge lo usa para orientar el cuerpo)
		lookAt = E + look * 10

		-- empujon suave en la misma direccion en la que sales
		if math.abs(Fb.Y) > 0.8 then
			launch = Fb * 14 + look * 6
		else
			launch = Fbe * 14 + Vector3.new(0, 12, 0)
		end

		-- v15: conservas la velocidad con la que entraste (si ibas casi quieto queda el empujon suave)
		launch = NX.CarryVel(a, b, root.AssemblyLinearVelocity, Fa, Fbe, launch)
	end

	local rot = CFrame.lookAt(E, E + look).Rotation

	local function ext(cf, sz, F)
		return 0.5 * (
			math.abs(cf.RightVector:Dot(F)) * sz.X
			+ math.abs(cf.UpVector:Dot(F)) * sz.Y
			+ math.abs(cf.LookVector:Dot(F)) * sz.Z
		)
	end

	local wallIn = math.abs(Fa.Y) < 0.8

	-- al entrar a un portal de pared el cuerpo se gira para entrar de frente
	local inRot = rootCF.Rotation

	if wallIn then

		local flat = Vector3.new(-Fa.X, 0, -Fa.Z)

		if flat.Magnitude > 0.01 then
			inRot = CFrame.lookAt(rootCF.Position, rootCF.Position + flat.Unit).Rotation
		end
	end

	local parts = {}
	local topIn = 0.5
	local cc = { [root] = root.CanCollide }
	local baseIn = CFrame.new(rootCF.Position) * inRot

	for _, d in ipairs(char:GetDescendants()) do

		if d:IsA("BasePart") and d ~= root then

			local cfA = baseIn * rootCF:ToObjectSpace(d.CFrame)

			topIn = math.max(topIn, (cfA.Position - rootCF.Position):Dot(Fa) + ext(cfA, d.Size, Fa))

			table.insert(parts, d)
			cc[d] = d.CanCollide
		end
	end

	local function mot(...)

		for _, n in ipairs({ ... }) do

			local m = char:FindFirstChild(n, true)

			if m and m:IsA("Motor6D") then
				return m
			end
		end

		return nil
	end

	NX.ClearGhosts()

	local dNow = (rootCF.Position - a.position):Dot(Fa)
	local dDeep = -(math.min(topIn, 9) + 0.2)
	local d0 = math.max(dNow, dDeep + 0.01)

	NX.em = {
		kind = "sink",
		a = a,
		b = b,
		char = char,
		root = root,
		hum = hum,
		Fa = Fa,
		Pa = a.position,
		E = E,
		flip = flip,
		rot = rot,
		lookAt = lookAt,
		wallIn = wallIn,
		rootRot = rootCF.Rotation,
		inRot = inRot,
		lat0 = rootCF.Position - Fa * dNow,
		d0 = d0,
		dDeep = dDeep,
		t = 0,
		TIn = math.max(math.clamp((d0 - dDeep) / NX.walkSpeed, NX.sinkTimeIn, 1.4), wallIn and NX.stepIn or 0),
		parts = parts,
		hips = { mot("RightHip", "Right Hip"), mot("LeftHip", "Left Hip") },
		-- v16: articulaciones que animan los PASOS de la entrada (R6 y R15; lo que no exista se ignora)
		motors = {
			hipR = mot("RightHip", "Right Hip"),
			hipL = mot("LeftHip", "Left Hip"),
			kneeR = mot("RightKnee"),
			kneeL = mot("LeftKnee"),
			shR = mot("RightShoulder", "Right Shoulder"),
			shL = mot("LeftShoulder", "Left Shoulder"),
			lean = mot("Waist", "RootJoint"),
		},
		r6 = (mot("RightKnee") == nil),
		hid = {},
		cc = cc,
		ps = hum.PlatformStand,
		launch = launch or Vector3.zero,
	}

	-- v16: onda en la membrana al empezar a entrar
	a.rickSide = (Fa:Dot(a.face.Unit) >= 0) and 1 or -1

	pcall(function()
		local lp = a.part.CFrame:PointToObjectSpace(root.Position)
		NX.Ripple(a, -1.2 * a.rickSide, lp.X, lp.Y)
	end)

	-- sin control ni fisica del humanoide mientras dura la animacion (la posicion la manda el script)
	hum.PlatformStand = true

	NX.UpdateSink(NX.em, 0)

	return true
end

-- Cuando todo el cuerpo esta dentro del portal A, sale por el B con la salida animada
function NX.SinkHandoff(em)

	NX.em = nil

	NX.UnhideAll(em.hid)

	for p, v in pairs(em.cc) do
		pcall(function() p.CanCollide = v end)
	end

	for _, m in pairs(em.motors) do
		pcall(function() m.Transform = CFrame.new() end)
	end

	local hum = em.hum

	if hum and hum.Parent then
		hum.PlatformStand = em.ps
	end

	PlaySound(SOUND_ENTER, em.b.part)

	if NX.StartEmerge(em.b, em.root, em.lookAt, em.launch, em.a, em.flip) then
		return
	end

	-- plan B (no deberia pasar): sale directo
	local root = em.root

	if root and root.Parent then
		root.CFrame = CFrame.new(em.E) * em.rot
		root.AssemblyLinearVelocity = em.launch
	end

	LastEnter = os.clock()
	Inside = true

	pcall(NX.CollapsePair, em.a, em.b, em.b.isExit)
end

function NX.UpdateSink(em, dt)

	local root = em.root
	local S = NX.Smooth

	em.t += dt

	local u = math.clamp(em.t / em.TIn, 0, 1)
	local k = S(u)

	-- v16: en pared el cuerpo casi no avanza mientras levantas la 1ra pata; avanza al apoyarla y termina con la 2da
	if em.wallIn then
		k = 0.18 * S(NX.Seg(u, 0.05, 0.40)) + 0.42 * S(NX.Seg(u, 0.40, 0.78)) + 0.40 * S(NX.Seg(u, 0.72, 1.00))
	end

	local d = em.d0 + (em.dDeep - em.d0) * k

	local target = em.Pa

	if em.wallIn then
		target = Vector3.new(em.Pa.X, em.lat0.Y, em.Pa.Z)
	end

	local lat = em.lat0:Lerp(target, 0.7 * k)
	local rotNow = em.rootRot

	if em.wallIn then
		rotNow = em.rootRot:Lerp(em.inRot, S(math.clamp(u / 0.35, 0, 1)))
	end

	root.CFrame = CFrame.new(lat + em.Fa * d) * rotNow
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero

	-- v16: PASOS. Levanta la pata derecha (como al subir un escalon) y la apoya dentro del portal; luego la izquierda.
	-- Cada pata sube con rebote (igual que la animacion de equipar) y se mantiene arriba un momento.
	if em.wallIn then

		local mo = em.motors
		local Seg = NX.Seg

		local function lift(a1, b1, c1, d1)
			return math.max(0, NX.EaseOutBack(Seg(u, a1, b1))) * (1 - S(Seg(u, c1, d1)))
		end

		local function rot(mt, cf)
			if mt and mt.Parent then
				mt.Transform = NX.JointRot(mt, cf)
			end
		end

		local rR = lift(0.00, 0.24, 0.44, 0.60)
		local rL = lift(0.52, 0.72, 0.86, 1.00)
		local lean = -0.22 * S(Seg(u, 0.04, 0.40)) * (1 - S(Seg(u, 0.86, 1.00)))
		local comp = em.r6 and -lean or 0   -- R6: las piernas cuelgan del torso y se inclinan con el

		rot(mo.lean, CFrame.Angles(lean, 0, 0))
		rot(mo.hipR, CFrame.Angles(1.3 * rR + comp, 0, 0))
		rot(mo.kneeR, CFrame.Angles(-0.55 * rR, 0, 0))
		rot(mo.hipL, CFrame.Angles(1.3 * rL + comp, 0, 0))
		rot(mo.kneeL, CFrame.Angles(-0.55 * rL, 0, 0))

		-- brazos abiertos para mantener el equilibrio
		local spread = 0.55 * math.max(rR, rL)

		rot(mo.shR, CFrame.Angles(0, 0, spread))
		rot(mo.shL, CFrame.Angles(0, 0, -spread))
	end

	-- lo que queda detras del plano del portal no se ve (Transparency)
	for _, p in ipairs(em.parts) do

		if p.Parent then
			NX.Hide(em.hid, p, (p.Position - em.Pa):Dot(em.Fa) < 0)
		end
	end

	for p in pairs(em.cc) do

		if p.Parent and p.CanCollide then
			p.CanCollide = false
		end
	end

	if u >= 1 then
		NX.SinkHandoff(em)
	end
end

function NX.UpdateEmerge(dt)

	local em = NX.em

	if not em then
		return
	end

	local root, hum = em.root, em.hum

	if em.char ~= Character
		or not (root and root.Parent and hum and hum.Parent)
		or hum.Health <= 0 then

		NX.EndEmerge(true)
		return
	end

	if em.kind == "sink" then
		NX.UpdateSink(em, dt)
		return
	end

	em.t += dt

	local u = math.clamp(em.t / em.T, 0, 1)
	local S, Seg = NX.Smooth, NX.Seg
	local mo = em.motors
	local mode = em.mode

	-- pulso y chispas del portal cuando empieza cada fase
	if em.phase < #em.marks and u >= em.marks[em.phase + 1] then
		em.phase += 1
		NX.Spark(em.b)
	end

	-- giro de una articulacion (marco del Part0; funciona igual en R6 y R15)
	local function rotate(m, cf)
		if m and m.Parent then
			m.Transform = NX.JointRot(m, cf)
		end
	end

	local d = em.dE
	local roll = 0

	if mode == "wall" then

		-- PARED: pierna derecha -> pierna izquierda -> torso inclinado y brazos en equilibrio
		-- -> sale el cuerpo y termina con un pequeno salto
		-- v16: cada pata asoma con rebote (como la animacion de equipar)
		local aR = math.max(0, NX.EaseOutBack(Seg(u, 0.00, 0.22)))
		local aL = math.max(0, NX.EaseOutBack(Seg(u, 0.26, 0.48)))
		local pull = S(Seg(u, 0.52, 1.00))
		local back = S(Seg(u, 0.60, 0.98))
		local jump = S(Seg(u, 0.86, 1.00))

		local s = 0.1 * S(Seg(u, 0, 0.5)) + 0.9 * pull
		d = em.dS + (em.dE - em.dS) * s

		local outR = aR * (1 - back)
		local outL = aL * (1 - back)

		-- el torso se inclina hacia delante
		local lean = -0.4 * S(Seg(u, 0.12, 0.55)) * (1 - S(Seg(u, 0.8, 1.0)))
		rotate(mo.lean, CFrame.Angles(lean, 0, 0))

		-- R6: al inclinar el torso las piernas se inclinan tambien; se compensa y se exagera
		-- el paso (no hay rodillas) con un pequeno vaiven de cadera
		local comp = em.r6 and -lean or 0
		local stride = em.r6 and 1.2 or 1

		rotate(mo.hipR, CFrame.Angles(1.25 * stride * outR + 0.55 * jump + comp, 0, 0))
		rotate(mo.kneeR, CFrame.Angles(-0.45 * outR - 0.6 * jump, 0, 0))
		rotate(mo.hipL, CFrame.Angles(1.25 * stride * outL + 0.55 * jump + comp, 0, 0))
		rotate(mo.kneeL, CFrame.Angles(-0.45 * outL - 0.6 * jump, 0, 0))

		-- los brazos se abren y se balancean para mantener el equilibrio
		local spread = 0.95 * S(Seg(u, 0.08, 0.34)) * (1 - S(Seg(u, 0.8, 1.0)))
		local sw = 0.5 * math.sin(math.pi * pull)

		rotate(mo.shR, CFrame.Angles(0, 0, spread) * CFrame.Angles(-sw, 0, 0))
		rotate(mo.shL, CFrame.Angles(0, 0, -spread) * CFrame.Angles(sw, 0, 0))
		rotate(mo.elbR, CFrame.Angles(0.4 * spread, 0, 0))
		rotate(mo.elbL, CFrame.Angles(0.4 * spread, 0, 0))

	elseif mode == "floor" then

		-- SUELO: asoman ambas manos -> se apoyan en la superficie -> los brazos empujan y sacan el
		-- cuerpo -> las piernas acompanan hasta salir
		if u < 0.28 then
			d = em.dS + (em.dA - em.dS) * S(Seg(u, 0, 0.28))
		elseif u < 0.5 then
			d = em.dA + (em.dB - em.dA) * S(Seg(u, 0.28, 0.5))
		elseif u < 0.78 then
			d = em.dB + (em.dU - em.dB) * S(Seg(u, 0.5, 0.78))
		else
			d = em.dU + (em.dE - em.dU) * S(Seg(u, 0.78, 1.0))
		end

		-- con las manos apoyadas en el plano, el angulo del brazo depende de la altura del hombro
		local shH = d + em.shY
		local ik = math.acos(math.clamp(shH / em.L, -1, 1))

		local th = 2.95
		th += (ik - th) * S(Seg(u, 0.20, 0.42))
		th += (0.2 - th) * S(Seg(u, 0.80, 0.95))

		rotate(mo.shR, CFrame.Angles(0, 0, th))
		rotate(mo.shL, CFrame.Angles(0, 0, -th))

		local elb = 0.35 * S(Seg(u, 0.40, 0.55)) * (1 - S(Seg(u, 0.78, 0.90)))
		rotate(mo.elbR, CFrame.Angles(elb, 0, 0))
		rotate(mo.elbL, CFrame.Angles(elb, 0, 0))

		local lean = -0.3 * S(Seg(u, 0.45, 0.78)) * (1 - S(Seg(u, 0.84, 1.0)))
		rotate(mo.lean, CFrame.Angles(lean, 0, 0))

		local comp = em.r6 and -lean or 0   -- R6: las piernas no siguen la inclinacion del torso

		-- las piernas suben y salen una tras otra
		local lr = S(Seg(u, 0.76, 0.90)) * (1 - S(Seg(u, 0.92, 1.0)))
		local ll = S(Seg(u, 0.82, 0.95)) * (1 - S(Seg(u, 0.96, 1.0)))

		rotate(mo.hipR, CFrame.Angles(0.9 * lr + comp, 0, 0))
		rotate(mo.kneeR, CFrame.Angles(-0.8 * lr, 0, 0))
		rotate(mo.hipL, CFrame.Angles(0.9 * ll + comp, 0, 0))
		rotate(mo.kneeL, CFrame.Angles(-0.8 * ll, 0, 0))

	else

		-- CIELO / TECHO: asoma cabeza y parte del torso, mira hacia abajo, termina de salir y cae
		-- (el cuerpo nace de cabeza y se endereza al salir; no recibe ningun impulso)
		if u < 0.30 then
			d = em.dS + (em.dP - em.dS) * S(Seg(u, 0, 0.30))
		elseif u < 0.58 then
			d = em.dP + 0.12 * math.sin(Seg(u, 0.30, 0.58) * math.pi * 2)
		else
			d = em.dP + (em.dE - em.dP) * S(Seg(u, 0.58, 1.0))
		end

		roll = math.pi * (1 - S(Seg(u, 0.58, 1.0)))

		local yaw = 0.85 * math.sin(Seg(u, 0.30, 0.58) * math.pi * 2)
		local pitch = 0.5 * S(Seg(u, 0.10, 0.30)) * (1 - S(Seg(u, 0.60, 0.80)))

		rotate(mo.neck, CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0))

		local spread = 0.5 * S(Seg(u, 0.20, 0.50)) * (1 - S(Seg(u, 0.70, 1.0)))
		rotate(mo.shR, CFrame.Angles(0, 0, spread))
		rotate(mo.shL, CFrame.Angles(0, 0, -spread))

		local kick = 0.35 * S(Seg(u, 0.62, 0.85)) * (1 - S(Seg(u, 0.88, 1.0)))
		rotate(mo.hipR, CFrame.Angles(kick, 0, 0))
		rotate(mo.hipL, CFrame.Angles(-kick, 0, 0))
	end

	root.CFrame = CFrame.new(em.E + em.F * (d - em.dE)) * em.rot * CFrame.Angles(roll, 0, 0)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero

	-- lo que sigue detras del plano del portal no se ve (Transparency, no LocalTransparencyModifier)
	local P, F = em.P, em.F

	for _, p in ipairs(em.parts) do

		if p.Parent then
			NX.Hide(em.hid, p, (p.Position - P):Dot(F) < 0)
		end
	end

	for p in pairs(em.cc) do
		if p.Parent and p.CanCollide then
			p.CanCollide = false
		end
	end

	if u >= 1 then
		NX.EndEmerge(false)
	end
end

-- sin colision durante la salida (si no, la pared te empuja)
Con(RunService.Stepped, function()

	local em = NX.em

	if not em then
		return
	end

	for p in pairs(em.cc) do
		if p.Parent and p.CanCollide then
			p.CanCollide = false
		end
	end
end)

--------------------------------------------------
-- DISPARO: punta de la pistola, destello y retroceso
--------------------------------------------------

function NX.GetMuzzle(handle)

	-- v15: el rayo nace de los emisores reales (Body8 / Body9 / Body10) de la pistola
	if GunTool and GunTool.Parent then

		local sum, n = Vector3.zero, 0

		for _, nm in ipairs(GUN.emitters) do

			local p = GunTool:FindFirstChild(nm, true)

			if p and p:IsA("BasePart") then
				sum += p.Position
				n += 1
			end
		end

		if n > 0 then
			return sum / n
		end
	end

	local dir = NX.aimDir or handle.CFrame.LookVector
	return handle.Position + dir * NX.muzzle
end

-- v5: efectos del disparo del script original: chispas en la boca, pulso de luz,
-- destello verde de pantalla (Quart Out 0.45 s) y temblor de camara que decae
function NX.ShotFX()

	local handle = GunTool and (GunTool:FindFirstChild("Handle") or GunTool:FindFirstChildWhichIsA("BasePart", true))

	if handle then

		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(Color3.fromRGB(140, 255, 140))
		pe.LightEmission = 1
		pe.LightInfluence = 0
		pe.Rate = 0
		pe.Lifetime = NumberRange.new(0.25, 0.5)
		pe.Speed = NumberRange.new(8, 16)
		pe.Drag = 5
		pe.Rotation = NumberRange.new(0, 360)
		pe.RotSpeed = NumberRange.new(-360, 360)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = handle
		pe:Emit(20)
		Debris:AddItem(pe, 1)

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(80, 255, 120)
		light.Range = 12
		light.Shadows = false
		light.Brightness = 4
		light.Parent = handle
		TweenService:Create(light, TweenInfo.new(0.2), { Brightness = 0 }):Play()
		Debris:AddItem(light, 0.3)
	end

	-- destello verde de pantalla
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.55
	cc.Contrast = 0.2
	cc.Saturation = 0.25
	cc.TintColor = Color3.fromRGB(140, 255, 140)
	cc.Parent = game:GetService("Lighting")

	TweenService:Create(cc, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Brightness = 0,
		Contrast = 0,
		Saturation = 0,
		TintColor = Color3.fromRGB(255, 255, 255),
	}):Play()

	Debris:AddItem(cc, 0.55)

	-- temblor de camara
	local hum = Character and Character:FindFirstChildOfClass("Humanoid")

	if hum and not NX.shaking then

		NX.shaking = true

		task.spawn(function()

			local t0 = os.clock()
			local dur = 0.18

			while os.clock() - t0 < dur and hum.Parent do
				local k = 0.35 * (1 - (os.clock() - t0) / dur)
				hum.CameraOffset = Vector3.new((math.random() - 0.5) * 2 * k, (math.random() - 0.5) * 2 * k, 0)
				RunService.RenderStepped:Wait()
			end

			if hum.Parent then
				hum.CameraOffset = Vector3.zero
			end

			NX.shaking = false
		end)
	end
end

-- Animacion de disparar: el brazo sube (pose del original) + efectos del disparo
function NX.ShootAnim()

	if NX.anims then
		NX.shotT = 0
		NX.vmShotT = 0
		pcall(NX.ShotFX)
	end
end

local ErrWarned = false

pcall(function()
	RunService:UnbindFromRenderStep(NX.renderName)
end)

RunService:BindToRenderStep(NX.renderName, Enum.RenderPriority.Last.Value, function(dt)

	local ok, err = pcall(function()
		NX.UpdateArm(dt)
		NX.UpdateSeeThrough()
		NX.UpdateEmerge(dt)
	end)

	if not ok and not ErrWarned then
		ErrWarned = true
		warn("[PortalGun] mano: " .. tostring(err))
	end
end)

--------------------------------------------------
-- DISPARAR
--------------------------------------------------

local function Shoot(touchPos)

	if not ToolEquipped
		or not CanShoot
		or not PortalGun then
		return
	end

	local handle = PortalGun:FindFirstChild("Handle")

	if not handle then
		return
	end

	local ray = GetAimRay(touchPos)

	if touchPos then
		NX.aimTouch = touchPos
		NX.aimTouchUntil = os.clock() + 0.7
	end

	if not ray then
		return
	end

	local result = CastValid(ray.Origin, ray.Direction * MAX_DIST)

	local hitPos, hitNormal, flying = nil, nil, false

	if result then
		hitPos = result.Position
		hitNormal = result.Normal
	elseif FlyMode then
		-- VOLANDO: toco el cielo -> el portal aparece en ese punto del aire
		local dir = ray.Direction.Unit
		hitPos = ray.Origin + dir * SkyDistance

		-- Siempre acostado (horizontal, a 90°), nunca parado
		hitNormal = Vector3.new(0, 1, 0)

		flying = true
	else
		return
	end

	CanShoot = false

	-- El cooldown se programa ANTES: si algo falla al abrir el portal,
	-- el disparo no se queda bloqueado para siempre.
	task.delay(FIRE_COOLDOWN, function()
		CanShoot = true
	end)

	local muzzlePos = NX.GetMuzzle(handle)

	pcall(FireBeam, muzzlePos, hitPos)
	pcall(NX.ShootAnim, muzzlePos, hitPos - muzzlePos)

	local ok, err = pcall(OpenPortal, hitPos, hitNormal, flying, result and result.Instance)

	if not ok then
		warn("Error al abrir portal: " .. tostring(err))
	end
end

--------------------------------------------------
-- CARGAR PISTOLA  (modelo "5-2 v61" | asset 13392984071)
-- Se baja el modelo REAL, se CLONA (nunca se usa el original) y se arma la Tool.
--------------------------------------------------

function NX.IsGunModel(m)

	if not (m and m:IsA("Model")) then
		return false
	end

	local main = m:FindFirstChild(GUN.main, true)

	if not (main and main:IsA("MeshPart")) then
		return false
	end

	for _, n in ipairs(GUN.emitters) do

		local p = m:FindFirstChild(n, true)

		if not (p and p:IsA("MeshPart")) then
			return false
		end
	end

	return true
end

-- Busca dentro de lo descargado el modelo "5-2 v61" (o, si no, cualquiera que tenga las 4 piezas)
function NX.FindGunIn(root)

	if NX.IsGunModel(root) and root.Name == GUN.modelName then
		return root
	end

	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Model") and d.Name == GUN.modelName and NX.IsGunModel(d) then
			return d
		end
	end

	if NX.IsGunModel(root) then
		return root
	end

	for _, d in ipairs(root:GetDescendants()) do
		if NX.IsGunModel(d) then
			return d
		end
	end

	return nil
end

-- Descarga con una fuente y devuelve un CLON del modelo (o nil). Destruye lo descargado.
function NX.GunFromSource(getter)

	local ok, res = pcall(getter)

	if not ok or res == nil then
		return nil
	end

	local list = res

	if typeof(res) == "Instance" then
		list = { res }
	end

	if type(list) ~= "table" then
		return nil
	end

	local found = nil

	for _, o in ipairs(list) do

		if not found and typeof(o) == "Instance" then

			local g = NX.FindGunIn(o)

			if g then
				local okC, c = pcall(function()
					return g:Clone()
				end)

				if okC and c then
					found = c
				end
			end
		end
	end

	for _, o in ipairs(list) do
		if typeof(o) == "Instance" then
			pcall(function()
				o:Destroy()
			end)
		end
	end

	return found
end

function NX.LoadGunModel()

	-- ya descargada antes (respawn): solo se clona
	if NX.GunSource then
		local ok, c = pcall(function()
			return NX.GunSource:Clone()
		end)

		if ok and c then
			return c
		end
	end

	local sources = {
		-- 1) GetObjects (ejecutor)
		function()
			return game:GetObjects("rbxassetid://" .. GUN.asset)
		end,
		-- 2) LoadAssetAsync como respaldo
		function()
			return AssetService:LoadAssetAsync(GUN.asset)
		end,
		-- 3) InsertService como ultimo recurso
		function()
			return InsertService:LoadAsset(GUN.asset)
		end,
	}

	for attempt = 1, 3 do

		for _, getter in ipairs(sources) do

			local model = NX.GunFromSource(getter)

			if model then
				NX.GunSource = model:Clone()
				return model
			end
		end

		task.wait(attempt)
	end

	return nil
end

--------------------------------------------------
-- CREAR PISTOLA
--------------------------------------------------

-- Caja (alineada a los ejes del mundo) que envuelve a todas las piezas del modelo
function NX.WorldBounds(root)

	local minV = Vector3.new(math.huge, math.huge, math.huge)
	local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)

	for _, d in ipairs(root:GetDescendants()) do

		if d:IsA("BasePart") then

			local cf, h = d.CFrame, d.Size * 0.5
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector

			local e = Vector3.new(
				math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z,
				math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z,
				math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
			)

			local lo, hi = cf.Position - e, cf.Position + e

			minV = Vector3.new(math.min(minV.X, lo.X), math.min(minV.Y, lo.Y), math.min(minV.Z, lo.Z))
			maxV = Vector3.new(math.max(maxV.X, hi.X), math.max(maxV.Y, hi.Y), math.max(maxV.Z, hi.Z))
		end
	end

	return minV, maxV
end

-- Deja el modelo CENTRADO en el origen y con el lado mas largo midiendo GUN.longest studs.
-- (la escala original es enorme: sin esto la pistola se ve gigante)
function NX.FitGunModel(model)

	-- fuera scripts, joints y humanoides del asset
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Humanoid") then
			d:Destroy()
		end
	end

	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end

	-- centrar
	local lo, hi = NX.WorldBounds(model)
	local center = (lo + hi) * 0.5

	model.PrimaryPart = nil
	model.WorldPivot = CFrame.new(center)
	model:PivotTo(CFrame.identity)

	-- achicar: el lado mas largo = GUN.longest
	local lo2, hi2 = NX.WorldBounds(model)
	local size = hi2 - lo2
	local longest = math.max(size.X, size.Y, size.Z)
	local k = 1

	if longest > 0.001 then
		k = GUN.longest / longest
	end

	local okS = pcall(function()
		model:ScaleTo(model:GetScale() * k)
	end)

	if not okS then
		-- respaldo: escala pieza por pieza
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Size = d.Size * k
				d.CFrame = CFrame.new(d.Position * k) * d.CFrame.Rotation
			end
		end
	end

	-- inclinacion para que no se vea torcida
	model:PivotTo(CFrame.Angles(0, 0, math.rad(GUN.tilt)))
end

-- Colores / brillo de los emisores (Body8, Body9, Body10)
function NX.StyleGun(model)

	if GUN.styleEmitters then

		for _, n in ipairs(GUN.emitters) do

			local p = model:FindFirstChild(n, true)

			if p and p:IsA("BasePart") then

				p.Color = Color3.fromRGB(0, 255, 0)
				p.Material = Enum.Material.Neon
				p.Transparency = 0.3

				local glow = Instance.new("PointLight")
				glow.Name = "EmitterGlow"
				glow.Color = Color3.fromRGB(155, 228, 87)
				glow.Brightness = 1.2
				glow.Range = 5
				glow.Shadows = false
				glow.Parent = p
			end
		end
	end

	if GUN.glass then

		local main = model:FindFirstChild(GUN.main, true)

		if main and main:IsA("BasePart") then
			main.Color = Color3.fromRGB(255, 255, 255)
			main.Material = Enum.Material.SmoothPlastic
			main.Transparency = 0.91
			main.Reflectance = 0
		end
	end
end

local function CreatePortalGun()

	local backpack = Player:FindFirstChild("Backpack") or Player:WaitForChild("Backpack", 10)

	if not backpack then
		warn("[PortalGun] No hay Backpack")
		return
	end

	for _, item in ipairs(backpack:GetChildren()) do
		if item.Name == "Portal Gun" then
			item:Destroy()
		end
	end

	local oldGun = Character:FindFirstChild("Portal Gun")

	if oldGun then
		oldGun:Destroy()
	end

	local model = NX.LoadGunModel()

	if not model then
		warn("[PortalGun] No se pudo cargar el modelo " .. GUN.asset .. " (" .. GUN.modelName .. "). Revisa que el ejecutor soporte GetObjects.")
		return
	end

	if GUN.printParts then
		print("--- PARTES DEL MODELO " .. GUN.asset .. " ---")

		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				print("   ", d.ClassName, d.Name, d.Size)
			end
		end

		print("--- FIN ---")
	end

	model.Name = "PortalGunModel"

	NX.FitGunModel(model)
	NX.StyleGun(model)

	local tool = Instance.new("Tool")
	tool.Name = "Portal Gun"
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.Grip = GUN.grip

	-- El Handle es el centro de la pistola (donde esta el origen del modelo)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanTouch = false
	handle.CanQuery = false
	handle.Massless = true
	handle.CFrame = CFrame.identity
	handle.Parent = tool

	-- Todas las piezas pegadas al Handle con un Weld explicito (offset fijo, no depende de la fisica)
	local gunRec = {}   -- v16: tamano / posicion original de cada pieza (para escalar la pistola en vivo)

	for _, part in ipairs(model:GetDescendants()) do

		if part:IsA("BasePart") then

			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			part.CastShadow = false

			local weld = Instance.new("Weld")
			weld.Name = "GunWeld"
			weld.Part0 = handle
			weld.Part1 = part
			weld.C0 = handle.CFrame:ToObjectSpace(part.CFrame)
			weld.C1 = CFrame.new()
			weld.Parent = part

			gunRec[part] = { weld = weld, size = part.Size, pos = weld.C0.Position, rot = weld.C0.Rotation }
		end
	end

	model.Parent = tool
	NX.gunRec = gunRec

	tool.Equipped:Connect(function()
		ToolEquipped = true
		NX.equipT = 0
		NX.vmEquipT = 0
		NX.vmShotT = nil
		PortalGun = tool
		NX.RefreshPieces()
		LastToolChange = os.clock()
		StandGui.Enabled = true
	end)

	tool.Unequipped:Connect(function()
		ToolEquipped = false
		NX.equipT = nil
		NX.vmEquipT = nil
		NX.vmShotT = nil
		PortalGun = nil
		NX.RefreshPieces()
		LastToolChange = os.clock()
		StandGui.Enabled = false
	end)

	tool.Activated:Connect(function()

		if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
			return
		end

		Shoot()
	end)

	GunTool = tool
	NX.SetGunScale(NX.gunScale)   -- v16: aplica el tamano elegido (y el agarre)

	tool.Parent = backpack

	-- SE EQUIPA SOLA al aparecer
	task.spawn(function()

		for _ = 1, 24 do

			if not tool.Parent then
				return
			end

			if tool.Parent == Character then
				return
			end

			local hum = Character and Character:FindFirstChildOfClass("Humanoid")

			if hum and hum.Health > 0 and tool.Parent == backpack then
				pcall(function()
					hum:EquipTool(tool)
				end)
			end

			task.wait(0.25)
		end
	end)

	print("Portal Gun lista")
end

--------------------------------------------------
-- DETECTAR ENTRADA AL PORTAL
--------------------------------------------------

local function IsInsidePortal(entry, root)

	local rel = root.Position - entry.position

	if not (AUTO_ALIGN and entry.measure) then
		return rel.Magnitude <= entry.radius
	end

	local side = entry.face:Cross(entry.tallDir)

	local depth = rel:Dot(entry.face)
	local alongTall = rel:Dot(entry.tallDir)
	local alongSide = rel:Dot(side)

	local hh = entry.measure.height * 0.45
	local hw = entry.measure.width * 0.45

	if depth < -(entry.backDepth or 2) or depth > entry.enterDepth then
		return false
	end

	return (alongTall / hh) ^ 2 + (alongSide / hw) ^ 2 <= 1
end

--------------------------------------------------
-- GIRO Y TELETRANSPORTE
--------------------------------------------------

Con(RunService.Heartbeat, function(dt)

	for _, entry in ipairs(Portals) do
		NX.TickEntry(entry, dt)
	end

	-- portales de salida (detras del jugador objetivo)
	for i = #NX.Extras, 1, -1 do

		local e = NX.Extras[i]

		if e.closed or not (e.part and e.part.Parent) then

			table.remove(NX.Extras, i)

		else

			NX.TickEntry(e, dt)

			if e.expire and os.clock() > e.expire then
				ClosePortal(e)
			end
		end
	end

	local root = Character:FindFirstChild("HumanoidRootPart")

	if not root then
		return
	end

	-- mientras sales del portal (animacion) no se detectan entradas
	if NX.em then
		return
	end

	local count = #Portals

	if count == 0 then
		Inside = false
		return
	end

	local near = nil

	for i = 1, count do

		if IsInsidePortal(Portals[i], root) then
			near = i
			break
		end
	end

	if not near then
		Inside = false
		return
	end

	if Inside or os.clock() - LastEnter < ENTER_COOLDOWN then
		return
	end

	-- v16: el portal real todavia esta abriendose (primeras poses): espera un momento antes de dejarte cruzar
	local rk = Portals[near].rick

	if rk and os.clock() - rk.born < 0.4 then
		return
	end

	-- Portal con OBJETIVO: te lleva DETRAS del jugador marcado (basta con 1 portal).
	-- El portal de salida aparece a su espalda, lejos pero no tanto.
	if Portals[near].target then

		local entry = Portals[near]
		local plr = entry.target

		LastEnter = os.clock()
		Inside = true

		-- Cooldown: justo despues de un TP a jugador este portal no te lleva otra vez
		if os.clock() - LastPlayerTP < PLAYER_TP_COOLDOWN then
			return
		end

		local tChar = plr and plr.Parent and plr.Character
		local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")

		-- Un portal con objetivo se usa una sola vez: despues funciona normal
		entry.target = nil

		if not tRoot then

			if entry.partner then
				ClosePortal(entry.partner)
			end

			return
		end

		LastPlayerTP = os.clock()

		PlaySound(SOUND_ENTER, entry.part)
		entry.pulseT = 0

		-- Portal de salida detras del jugador (si ya existe, solo se recoloca si se movio)
		local okE, ex, ground, face = pcall(NX.PlaceBehind, entry, tRoot)

		if not okE then
			warn("Error al crear portal de salida: " .. tostring(ex))
			ex = nil
		end

		local dest

		if ex then
			dest = ex.exit
			ex.pulseT = 0
			ex.expire = os.clock() + 30   -- v8: se mantiene mientras sales; al terminar la salida queda 2 s y se cierra (EndEmerge)
		else
			local g2, f2 = NX.BehindSpot(tRoot)
			dest = Vector3.new(g2.X, g2.Y + 3.2, g2.Z) + f2 * NX.behindGap
		end

		-- Apareces detras de el, mirando hacia su espalda (saliendo del portal pata por pata)
		local started = ex and (NX.StartSink(entry, ex, root, tRoot.Position, Vector3.zero)
			or NX.StartEmerge(ex, root, tRoot.Position, Vector3.zero, entry))

		if not started then
			root.CFrame = CFrame.lookAt(dest, Vector3.new(tRoot.Position.X, dest.Y, tRoot.Position.Z))
			root.AssemblyLinearVelocity = Vector3.zero
			pcall(NX.CollapsePair, entry, ex, true)   -- TP a jugador: cierre inmediato como antes
		end

		PlaySound(SOUND_ENTER, tRoot)

		-- "Well, well, well" justo al salir del portal
		task.delay(0.15, function()

			local voz = Instance.new("Sound")
			voz.Name = "WellWellWell"
			voz.SoundId = "rbxassetid://104144683858662"
			voz.Volume = 1.5
			voz.RollOffMaxDistance = 250
			voz.Parent = root
			voz:Play()

			Debris:AddItem(voz, 12)
		end)

		return
	end

	-- Si hay un destino configurado (pestana Juegos), el portal te lleva a ese juego
	if DestPlaceId then

		LastEnter = os.clock()
		Inside = true

		PlaySound(SOUND_ENTER, Portals[near].part)

		NX.GoToGame(DestPlaceId)

		return
	end

	-- Portales normales: necesitas al menos 2.
	-- Con mas de 2 (Modo 2) cada portal te manda al siguiente en cadena.
	if count < 2 then
		return
	end

	local a = Portals[near]
	local b = Portals[near % count + 1]

	LastEnter = os.clock()
	Inside = true

	PlaySound(SOUND_ENTER, a.part)

	a.pulseT = 0

	if not b.rick then
		b.pulseT = 0
	end

	-- Salida animada: asoma una pata, luego la otra y sales del portal.
	-- Termina con un empujon suave hacia afuera (sin salir disparado).
	local vIn = root.AssemblyLinearVelocity   -- v15: velocidad con la que entras
	local gentle

	if b.flying then
		gentle = Vector3.zero                         -- portal en el aire: solo cae por gravedad
	elseif math.abs(b.normal.Y) > 0.8 then
		gentle = b.face * 14 + b.look * 6             -- suelo / techo: impulso segun su orientacion
	else
		gentle = b.face * 14 + Vector3.new(0, 12, 0)  -- pared: impulso + pequeno salto
	end

	gentle = NX.CarryVel(a, b, vIn, a.face, b.face, gentle)   -- v15

	-- v13: la salida de FRENTE solo es para portales de PARED en la misma estructura.
	-- Los portales PARADOS (de pie en el suelo) y los del aire siguen exactamente como en la v12.
	local outward = NX.structExit and not a.standSign and not b.standSign and NX.SameStructure(a, b)

	-- v7: te hundes en un portal y emerges por el otro (sin teletransporte instantaneo)
	if NX.StartSink(a, b, root, nil, gentle, outward) then
		return
	end

	if NX.StartEmerge(b, root, nil, gentle, a) then
		PlaySound(SOUND_ENTER, b.part)
		return
	end

	root.CFrame = CFrame.lookAt(
		b.exit,
		b.exit + b.look
	)

	local launch = b.face * EXIT_SPEED

	if math.abs(b.normal.Y) > 0.8 then
		launch += b.look * EXIT_FORWARD_SPEED
	else
		launch += Vector3.new(0, EXIT_UP_SPEED, 0)
	end

	if b.flying then
		launch = Vector3.zero
	end

	launch = NX.CarryVel(a, b, vIn, a.face, b.face, launch)   -- v15: conserva la velocidad

	local humanoid = Character:FindFirstChildOfClass("Humanoid")

	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end

	root.AssemblyLinearVelocity = launch

	task.spawn(function()
		RunService.Heartbeat:Wait()

		if root.Parent then
			root.AssemblyLinearVelocity = launch
		end
	end)

	PlaySound(SOUND_ENTER, b.part)

	-- teletransporte completado (sin animacion): en modo colapso se cierran ambos portales
	pcall(NX.CollapsePair, a, b)
end)

-- v16: dibujo del portal real (8 poses + membrana). Va en RenderStepped para que siga a la camara sin retraso.
Con(RunService.RenderStepped, function(dt)

	local R = Shared.RickPortal

	if not R then
		return
	end

	local ok, err = pcall(R.step, os.clock(), workspace.CurrentCamera, dt)

	if not ok and not NX.rickWarned then
		NX.rickWarned = true
		warn("[PortalGun] dibujo del portal: " .. tostring(err))
	end
end)

--------------------------------------------------
-- CONTROLES
--------------------------------------------------

local PlayerGui = Player:WaitForChild("PlayerGui")
local ActiveTouches = {}

local TAP_MAX_TIME = 0.5
local TAP_MAX_MOVE = 45

local function TouchOnUIAt(pos)

	local camera = nil

	if pos.Y < 10 then
		return true
	end

	camera = workspace.CurrentCamera

	if camera then
		local vs = camera.ViewportSize

		-- Zona de la hotbar: solo lo que ocupan tus herramientas (antes era enorme
		-- y bloqueaba los toques al suelo cerca de tus pies)
		local count = 0

		for _, t in ipairs(Player.Backpack:GetChildren()) do
			if t:IsA("Tool") then
				count += 1
			end
		end

		for _, t in ipairs(Character:GetChildren()) do
			if t:IsA("Tool") then
				count += 1
			end
		end

		local half = (math.max(count, 1) * 0.0312 + 0.02) * vs.X

		if pos.Y > vs.Y * 0.84
			and math.abs(pos.X - vs.X / 2) < half then
			return true
		end
	end

	local ok, objs = pcall(function()
		return PlayerGui:GetGuiObjectsAtPosition(pos.X, pos.Y)
	end)

	if not ok then
		return false
	end

	local vs = camera and camera.ViewportSize or Vector2.new(1000, 500)

	for _, o in ipairs(objs) do

		-- Cualquier cosa del menu bloquea el disparo
		if MenuGui and o:IsDescendantOf(MenuGui) then
			return true
		end

		if o:IsA("GuiButton")
			and o.AbsoluteSize.X < vs.X * 0.4
			and o.AbsoluteSize.Y < vs.Y * 0.4 then
			return true
		end
	end

	return false
end

local function TouchOnUI(pos)

	local camera = workspace.CurrentCamera

	if camera then
		local vs = camera.ViewportSize

		if pos.X > vs.X * 0.82 and pos.Y > vs.Y * 0.7 then
			return true
		end
	end

	local inset = GuiService:GetGuiInset().Y

	for _, dy in ipairs({ 0, inset, -inset }) do

		if TouchOnUIAt(Vector2.new(pos.X, pos.Y + dy)) then
			return true
		end
	end

	return false
end

local SHOOT_ON_PRESS = true

Con(UserInputService.TouchStarted, function(input)

	if TouchOnUI(input.Position) then
		ActiveTouches[input] = nil
		return
	end

	if SHOOT_ON_PRESS then
		Shoot(input.Position)
		return
	end

	ActiveTouches[input] = {
		pos = input.Position,
		time = os.clock()
	}
end)

Con(UserInputService.TouchEnded, function(input)

	local t = ActiveTouches[input]
	ActiveTouches[input] = nil

	if not t then
		return
	end

	if os.clock() - t.time > TAP_MAX_TIME then
		return
	end

	if os.clock() - LastToolChange < 0.5 then
		return
	end

	if (input.Position - t.pos).Magnitude > TAP_MAX_MOVE then
		return
	end

	Shoot(t.pos)
end)

Con(UserInputService.TouchTapInWorld, function(position)

	if SHOOT_ON_PRESS or TouchOnUI(position) then
		return
	end

	if os.clock() - LastToolChange < 0.5 then
		return
	end

	Shoot(position)
end)

-- BOTON PARADO / ACOSTADO
StandGui = Instance.new("ScreenGui")
StandGui.Name = "PortalStandGui"
StandGui.ResetOnSpawn = false
StandGui.Enabled = false
StandGui.Parent = PlayerGui

local StandButton = Instance.new("TextButton")
StandButton.Size = UDim2.new(0, 150, 0, 50)
StandButton.AnchorPoint = Vector2.new(0, 0.5)
StandButton.Position = UDim2.new(0, 63, 0.5, 29)
StandButton.BackgroundColor3 = BTN_BG
StandButton.TextColor3 = Color3.new(1, 1, 1)
StandButton.TextScaled = true
StandButton.Font = Enum.Font.GothamBold
StandButton.Parent = StandGui

local ButtonCorner = Instance.new("UICorner")
ButtonCorner.CornerRadius = UDim.new(0, 10)
ButtonCorner.Parent = StandButton

do
	local sb = Instance.new("UIStroke")
	sb.Color = GREEN
	sb.Thickness = 2
	sb.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	sb.Parent = StandButton
end

local PLACE_NAMES = { "ACOSTADO", "PARADO", "VOLANDO" }
local PLACE_COLORS = { BTN_BG, GREEN, RED }

local function RefreshStandButton()
	StandButton.Text = "Portal: " .. PLACE_NAMES[PlaceMode]
	StandButton.BackgroundColor3 = PLACE_COLORS[PlaceMode]
	StandButton.TextColor3 = Color3.new(1, 1, 1)
end

local function SetPlaceMode(m)
	PlaceMode = m
	StandMode = (m == 2)
	FlyMode = (m == 3)
	RefreshStandButton()
end

local function ToggleStand()
	SetPlaceMode(PlaceMode % 3 + 1)
end

RefreshStandButton()
StandButton.Activated:Connect(ToggleStand)

Con(UserInputService.InputBegan,
	function(input, processed)

		if processed then
			return
		end

		if input.KeyCode == STAND_KEY then
			ToggleStand()
		end

		if input.KeyCode == Enum.KeyCode.R then
			CloseAllPortals()
		end
	end
)

--------------------------------------------------
-- MENU (Portal - Menu)
--------------------------------------------------


-- Ajustes de cada modo
local ModeSettings = {
	[1] = { max = 2, spin = 150, speed = 450, cooldown = 0.35 },
	[2] = { max = 6, spin = 150, speed = 450, cooldown = 0.35 },
}

local CurrentMode = 1
local Refreshers = {}

local function ApplyMode()

	local s = ModeSettings[CurrentMode]

	MAX_PORTALS = s.max
	SPIN_SPEED = s.spin
	BALL_SPEED = s.speed
	FIRE_COOLDOWN = s.cooldown

	while #Portals > MAX_PORTALS do
		ClosePortal(table.remove(Portals, 1))
	end
end

local function RefreshAll()
	for _, fn in ipairs(Refreshers) do
		fn()
	end
end

local function Round(corner, parent)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, corner)
	c.Parent = parent
end

local function MakeLabel(parent, text, order, height, bold)

	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, height or 30)
	l.LayoutOrder = order
	l.Text = text
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent

	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = 18
	c.MinTextSize = 8
	c.Parent = l

	return l
end

local function MakeButton(parent, text, order, height, color, textColor)

	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, height or 40)
	b.LayoutOrder = order
	b.BackgroundColor3 = color or BTN_BG
	b.TextColor3 = textColor or Color3.new(1, 1, 1)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.AutoButtonColor = true
	b.Parent = parent

	local st = Instance.new("UIStroke")
	st.Color = GREEN
	st.Thickness = 1
	st.Transparency = 0.45
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = b

	Round(8, b)

	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = 20
	c.MinTextSize = 8
	c.Parent = b

	return b
end

-- Fila:  Texto   [-]  valor  [+]
local function MakeStepper(parent, text, order, get, set, step, minV, maxV, fmt)

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = parent

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -190, 1, 0)
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.Gotham
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local lc = Instance.new("UITextSizeConstraint")
	lc.MaxTextSize = 18
	lc.MinTextSize = 8
	lc.Parent = label

	local function sideButton(txt, offsetX)
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, offsetX, 0, 0)
		b.Size = UDim2.new(0, 38, 1, 0)
		b.BackgroundColor3 = BTN_BG
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Text = txt
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.Parent = row
		Round(8, b)

		local st = Instance.new("UIStroke")
		st.Color = GREEN
		st.Thickness = 1
		st.Transparency = 0.45
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = b

		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = 22
		c.Parent = b

		return b
	end

	local plus = sideButton("+", 0)
	local minus = sideButton("-", -110)

	local value = Instance.new("TextLabel")
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -38, 0, 0)
	value.Size = UDim2.new(0, 72, 1, 0)
	value.BackgroundTransparency = 1
	value.TextColor3 = GREEN
	value.Font = Enum.Font.GothamBold
	value.TextScaled = true
	value.Parent = row

	local vc = Instance.new("UITextSizeConstraint")
	vc.MaxTextSize = 20
	vc.MinTextSize = 8
	vc.Parent = value

	local function refresh()
		value.Text = string.format(fmt, get())
	end

	local function change(dir)
		local v = math.clamp(get() + dir * step, minV, maxV)
		v = math.floor(v * 1000 + 0.5) / 1000
		set(v)
		refresh()
	end

	minus.Activated:Connect(function()
		change(-1)
	end)

	plus.Activated:Connect(function()
		change(1)
	end)

	table.insert(Refreshers, refresh)
	refresh()
end

local function MakeSizeStepper(parent, order)
	MakeStepper(parent, "Tamaño del portal", order,
		function() return PORTAL_SIZE end,
		function(v) NX.SetPortalSize(v) end,
		0.2, NX.sizeMin, NX.sizeMax, "%.1f")
end

function NX.MakeWidthStepper(parent, order)
	MakeStepper(parent, "Ancho del portal", order,
		function() return NX.widthMul end,
		function(v) NX.SetPortalWidth(v) end,
		0.1, 0.3, 4, "%.1f")
end

function NX.MakeHeightStepper(parent, order)
	MakeStepper(parent, "Alto del portal", order,
		function() return NX.heightMul end,
		function(v) NX.SetPortalHeight(v) end,
		0.1, 0.3, 4, "%.1f")
end

-- ESTILO ------------------------------------------

local function AddStroke(obj, color, thick)
	local s = Instance.new("UIStroke")
	s.Color = color or GREEN
	s.Thickness = thick or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

local function StylePanel(f)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	Round(12, f)

	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(
		Color3.fromRGB(9, 22, 52),
		Color3.fromRGB(8, 52, 44)
	)
	g.Parent = f

	AddStroke(f, GREEN, 2)
end

-- VENTANA ----------------------------------------

MenuGui = Instance.new("ScreenGui")
MenuGui.Name = "PortalMenuGui"
MenuGui.ResetOnSpawn = false
MenuGui.DisplayOrder = 20
MenuGui.Parent = PlayerGui

local Panel = Instance.new("Frame")
Panel.Name = "Panel"
Panel.Position = UDim2.new(0.5625, 0, 0.105, 0)
Panel.Size = UDim2.new(0.3125, 0, 0.88, 0)
Panel.BackgroundColor3 = PANEL_BG
Panel.BorderSizePixel = 0
Panel.Active = true
Panel.Visible = false
Panel.Parent = MenuGui
StylePanel(Panel)

local Title = Instance.new("TextLabel")
Title.BackgroundTransparency = 1
Title.Position = UDim2.new(0, 14, 0, 6)
Title.Size = UDim2.new(1, -120, 0, 36)
Title.Text = "Portal  -  Menu"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBold
Title.TextScaled = true
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Panel

local tc = Instance.new("UITextSizeConstraint")
tc.MaxTextSize = 22
tc.MinTextSize = 10
tc.Parent = Title

local CloseButton = Instance.new("TextButton")
CloseButton.AnchorPoint = Vector2.new(1, 0)
CloseButton.Position = UDim2.new(1, -8, 0, 8)
CloseButton.Size = UDim2.new(0, 44, 0, 32)
CloseButton.BackgroundColor3 = RED
CloseButton.Text = "X"
CloseButton.TextColor3 = Color3.new(1, 1, 1)
CloseButton.Font = Enum.Font.GothamBold
CloseButton.TextScaled = true
CloseButton.Parent = Panel
Round(6, CloseButton)

-- Candado + arrastre del menú (candado abierto = se mueve | cerrado = fijo)
Shared.UI.agregar(Panel, "portales")

local TabBar = Instance.new("Frame")
TabBar.Position = UDim2.new(0, 8, 0, 50)
TabBar.Size = UDim2.new(1, -16, 0, 38)
TabBar.BackgroundTransparency = 1
TabBar.Parent = Panel

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 4)
TabLayout.SortOrder = Enum.SortOrder.LayoutOrder
TabLayout.Parent = TabBar

local Content = Instance.new("Frame")
Content.Position = UDim2.new(0, 8, 0, 96)
Content.Size = UDim2.new(1, -16, 1, -104)
Content.BackgroundTransparency = 1
Content.ClipsDescendants = true
Content.Parent = Panel

local TabNames = { "Boton 1", "Boton 2", "Jugadores", "Juegos", "Agarre", "Colocar", "Config" }
local TabButtons = {}
local Pages = {}

local function MakePage()

	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = Content

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	return page
end

local RefreshPlayers = nil

local function ShowTab(index)

	for i, page in ipairs(Pages) do
		page.Visible = (i == index)

		TabButtons[i].BackgroundColor3 = (i == index) and GREEN or BTN_BG
		TabButtons[i].TextColor3 = (i == index) and Color3.new(1, 1, 1) or Color3.new(1, 1, 1)
	end

	if index == 3 and RefreshPlayers then
		RefreshPlayers()
	end
end

for i, name in ipairs(TabNames) do

	local b = Instance.new("TextButton")
	b.LayoutOrder = i
	b.Size = UDim2.new(1 / 7, -4, 1, 0)
	b.BackgroundColor3 = BTN_BG
	b.Text = name
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Parent = TabBar
	Round(8, b)

	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = 15
	c.MinTextSize = 6
	c.Parent = b

	TabButtons[i] = b
	Pages[i] = MakePage()

	b.Activated:Connect(function()
		ShowTab(i)
	end)
end

-- PAGINAS BOTON 1 y BOTON 2 ----------------------

local function SetMode(m)
	CurrentMode = m
	ApplyMode()
	RefreshAll()
end

local function BuildModePage(page, mode)

	local modeButton = MakeButton(page, "", 1, 44, BTN_BG)

	MakeStepper(page, "Portales max.", 2,
		function() return ModeSettings[mode].max end,
		function(v)
			ModeSettings[mode].max = v
			if CurrentMode == mode then ApplyMode() end
		end,
		1, 2, (mode == 1) and 2 or 20, "%.0f")

	MakeStepper(page, "Velocidad bala", 4,
		function() return ModeSettings[mode].speed end,
		function(v)
			ModeSettings[mode].speed = v
			if CurrentMode == mode then ApplyMode() end
		end,
		50, 50, 2000, "%.0f")

	MakeStepper(page, "Enfriamiento (s)", 5,
		function() return ModeSettings[mode].cooldown end,
		function(v)
			ModeSettings[mode].cooldown = v
			if CurrentMode == mode then ApplyMode() end
		end,
		0.05, 0.05, 3, "%.2f")

	MakeSizeStepper(page, 6)
	NX.MakeWidthStepper(page, 7)
	NX.MakeHeightStepper(page, 8)

	local closeAll = MakeButton(page, "Cerrar todos los portales", 9, 44, RED)

	local status = MakeLabel(page, "", 10, 32, true)

	modeButton.Activated:Connect(function()
		SetMode(mode)
	end)

	closeAll.Activated:Connect(CloseAllPortals)

	table.insert(Refreshers, function()

		local active = (CurrentMode == mode)

		if active then
			modeButton.Text = "Modo " .. mode .. " ACTIVO"
			modeButton.BackgroundColor3 = GREEN
			modeButton.TextColor3 = Color3.new(1, 1, 1)
			closeAll.BackgroundColor3 = RED
			status.Text = "Portales activos: " .. #Portals .. " / " .. MAX_PORTALS
		else
			modeButton.Text = "Activar modo " .. mode
			modeButton.BackgroundColor3 = BTN_BG
			modeButton.TextColor3 = Color3.new(1, 1, 1)
			closeAll.BackgroundColor3 = DARK_RED
			status.Text = "Activa este modo para ver sus portales"
		end
	end)
end

BuildModePage(Pages[1], 1)
BuildModePage(Pages[2], 2)

-- PAGINA JUGADORES -------------------------------

local PlayersPage = Pages[3]

-- OBJETIVO DE PORTAL: marcar / quitar ------------

local TargetHighlight = nil
local TargetCharConn = nil

-- (sin avisos en pantalla: el portal y el resalte del jugador son el feedback)
TargetNotify = function() end

local function SetTarget(plr)

	TargetPlayer = plr

	if TargetHighlight then
		TargetHighlight:Destroy()
		TargetHighlight = nil
	end

	if TargetCharConn then
		TargetCharConn:Disconnect()
		TargetCharConn = nil
	end

	if plr then

		local hl = Instance.new("Highlight")
		hl.Name = "PortalTargetHighlight"
		hl.FillColor = Color3.fromRGB(80, 220, 255)
		hl.FillTransparency = 0.75
		hl.OutlineColor = Color3.fromRGB(110, 225, 255)
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee = plr.Character
		hl.Parent = PortalFolder
		TargetHighlight = hl

		TargetCharConn = plr.CharacterAdded:Connect(function(char)
			if TargetHighlight then
				TargetHighlight.Adornee = char
			end
		end)
	end
end

ClearTargetFn = function()
	SetTarget(nil)

	if Pages[3].Visible and RefreshPlayers then
		task.defer(RefreshPlayers)
	end
end

RefreshPlayers = function()

	for _, child in ipairs(PlayersPage:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local info = Instance.new("Frame")
	info.Size = UDim2.new(1, -6, 0, 44)
	info.BackgroundColor3 = BTN_BG
	info.LayoutOrder = 0
	info.Parent = PlayersPage
	Round(8, info)

	local infoText = Instance.new("TextLabel")
	infoText.BackgroundTransparency = 1
	infoText.Position = UDim2.new(0, 10, 0, 2)
	infoText.Size = UDim2.new(1, -20, 1, -4)
	infoText.Text = TargetPlayer
		and ("Objetivo: " .. TargetPlayer.DisplayName .. "  -  crea un portal con la pistola")
		or "Pulsa TP en un jugador y luego crea un portal: te llevara hasta el"
	infoText.TextColor3 = Color3.new(1, 1, 1)
	infoText.Font = Enum.Font.Gotham
	infoText.TextScaled = true
	infoText.TextXAlignment = Enum.TextXAlignment.Left
	infoText.Parent = info

	local infoC = Instance.new("UITextSizeConstraint")
	infoC.MaxTextSize = 15
	infoC.MinTextSize = 7
	infoC.Parent = infoText

	for i, plr in ipairs(Players:GetPlayers()) do

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, 44)
		row.BackgroundColor3 = ROW_BG
		row.LayoutOrder = i
		row.Parent = PlayersPage
		Round(8, row)

		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.new(0, 10, 0, 0)
		name.Size = UDim2.new(1, -90, 1, 0)
		name.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
		name.TextColor3 = Color3.new(1, 1, 1)
		name.Font = Enum.Font.Gotham
		name.TextScaled = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = row

		local nc = Instance.new("UITextSizeConstraint")
		nc.MaxTextSize = 16
		nc.MinTextSize = 7
		nc.Parent = name

		local tp = Instance.new("TextButton")
		tp.AnchorPoint = Vector2.new(1, 0.5)
		tp.Position = UDim2.new(1, -6, 0.5, 0)
		tp.Size = UDim2.new(0, 64, 0, 34)
		local isTarget = (TargetPlayer == plr)
		tp.BackgroundColor3 = isTarget and GREEN or BTN_BG
		tp.Text = isTarget and "✔ TP" or "TP"
		tp.TextColor3 = Color3.new(1, 1, 1)
		tp.Font = Enum.Font.GothamBold
		tp.TextScaled = true
		tp.Parent = row
		Round(6, tp)
		AddStroke(tp, GREEN, 1)

		-- Nueva mecanica: TP ya no te mueve. Marca (o quita) al jugador como objetivo;
		-- los portales que crees despues te llevan hasta el.
		tp.Activated:Connect(function()

			if plr == Player then
				TargetNotify("No puedes marcarte a ti mismo")
				return
			end

			if os.clock() - LastPlayerTP < PLAYER_TP_COOLDOWN then
				return
			end

			if TargetPlayer == plr then
				SetTarget(nil)
			else
				SetTarget(plr)
			end

			RefreshPlayers()
		end)
	end
end

Con(Players.PlayerAdded, function()
	if Pages[3].Visible then
		RefreshPlayers()
	end
end)

Con(Players.PlayerRemoving, function(leaving)

	if leaving == TargetPlayer then
		SetTarget(nil)
	end

	task.defer(function()
		if Pages[3].Visible then
			RefreshPlayers()
		end
	end)
end)

-- PAGINA JUEGOS (en un bloque aparte para no pasar el limite de locales)
do

local GamesPage = Pages[4]
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

-- ID sin notacion cientifica (los PlaceId nuevos tienen 15 digitos)
local function FmtId(n)
	return string.format("%.0f", n)
end

-- Juegos famosos: { nombre, PlaceId }
local FamousGames = {
	{ "Murder Mystery 2 (MM2)", 142823291 },
	{ "Build A Boat For Treasure", 537413528 },
	{ "Natural Disaster Survival", 189707 },
	{ "Brookhaven RP", 4924922222 },
	{ "Adopt Me!", 920587237 },
	{ "Blox Fruits", 2753915549 },
	{ "Tower of Hell", 1962086868 },
	{ "Arsenal", 286090429 },
	{ "Jailbreak", 606849621 },
	{ "Doors", 6516141723 },
	{ "Pet Simulator 99", 8737899170 },
	{ "Grow a Garden", 126884695634066 },
	{ "Steal a Brainrot", 109983668079237 },
	{ "Raise A Catboy", 129852792970565 },
	{ "Catboy Obby", 76668617367998 },
}

MakeLabel(GamesPage, "ID del juego (PlaceId):", 1, 30, true)

local IdBox = Instance.new("TextBox")
IdBox.Size = UDim2.new(1, 0, 0, 44)
IdBox.LayoutOrder = 2
IdBox.BackgroundColor3 = ROW_BG
IdBox.PlaceholderText = "Ej: 920587237"
IdBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 140)
IdBox.Text = ""
IdBox.TextColor3 = Color3.new(1, 1, 1)
IdBox.Font = Enum.Font.Gotham
IdBox.TextScaled = true
IdBox.ClearTextOnFocus = false
IdBox.Parent = GamesPage
Round(8, IdBox)

local ic = Instance.new("UITextSizeConstraint")
ic.MaxTextSize = 20
ic.MinTextSize = 8
ic.Parent = IdBox

local ConfigButton = MakeButton(GamesPage, "Configurar portal", 3, 44, GREEN, Color3.new(1, 1, 1))
local GameStatus = MakeLabel(GamesPage, "Sin destino (portales normales)", 4, 36, false)
local ClearDest = MakeButton(GamesPage, "Quitar destino (portales normales)", 5, 44, RED)

local DestName = nil

local function RefreshGames()
	if DestPlaceId then
		GameStatus.Text = "Destino: " .. (DestName or "juego") .. " (" .. FmtId(DestPlaceId) .. ")"
		GameStatus.TextColor3 = GREEN
	else
		GameStatus.Text = "Sin destino (portales normales)"
		GameStatus.TextColor3 = Color3.new(1, 1, 1)
	end
end

-- Devuelve (placeId, nombre). Si el numero NO es un PlaceId pero si un UniverseId,
-- lo convierte al PlaceId real del juego. Si no puede comprobar nada, devuelve el mismo ID.
local function ResolvePlace(id)

	local okI, info = pcall(function()
		return MarketplaceService:GetProductInfo(id)
	end)

	if okI and type(info) == "table" and info.AssetTypeId == 9 then
		return id, info.Name
	end

	-- Puede ser un UniverseId: se pregunta a la API de Roblox (si el ejecutor deja hacer peticiones)
	local req = (syn and syn.request) or request or http_request

	if req then
		local okR, place, nombre = pcall(function()
			local r = req({
				Url = "https://games.roblox.com/v1/games?universeIds=" .. FmtId(id),
				Method = "GET",
			})
			local body = r and (r.Body or r.body)
			local data = body and HttpService:JSONDecode(body)
			local g = data and data.data and data.data[1]
			if g and g.rootPlaceId then
				return g.rootPlaceId, g.name
			end
			return nil
		end)

		if okR and place then
			return place, nombre
		end
	end

	return id, nil
end

local Resolving = 0

local function SetDest(id, knownName)

	Resolving += 1
	local mine = Resolving

	DestPlaceId = id
	DestName = knownName
	IdBox.Text = FmtId(id)

	GameStatus.Text = "Buscando juego..."
	GameStatus.TextColor3 = Color3.new(1, 1, 1)

	task.spawn(function()

		local place, nombre = ResolvePlace(id)

		-- si el usuario eligio otro mientras tanto, se ignora este resultado
		if mine ~= Resolving or DestPlaceId == nil then
			return
		end

		DestPlaceId = place
		DestName = nombre or knownName
		IdBox.Text = FmtId(place)
		RefreshGames()
	end)
end

ConfigButton.Activated:Connect(function()

	local id = tonumber((string.gsub(IdBox.Text or "", "%s", "")))

	if id and id > 0 then
		SetDest(math.floor(id), nil)
	else
		GameStatus.Text = "ID invalido"
		GameStatus.TextColor3 = Color3.fromRGB(255, 90, 90)
	end
end)

ClearDest.Activated:Connect(function()
	Resolving += 1
	DestPlaceId = nil
	DestName = nil
	RefreshGames()
end)

-- Viaje al juego (lo llama el portal al cruzarlo). Prueba Teleport y, si falla, TeleportAsync.
local TriedAsync = false
local PendingDest = nil

function NX.GoToGame(id)

	TriedAsync = false
	PendingDest = id
	GameStatus.Text = "Viajando a " .. (DestName or FmtId(id)) .. "..."
	GameStatus.TextColor3 = GREEN

	-- el destino se gasta: los siguientes portales vuelven a ser normales
	DestPlaceId = nil
	DestName = nil
	Resolving += 1

	local ok, err = pcall(function()
		TeleportService:Teleport(id, Player)
	end)

	if not ok then

		TriedAsync = true

		local ok2, err2 = pcall(function()
			TeleportService:TeleportAsync(id, { Player })
		end)

		if not ok2 then
			GameStatus.Text = "No se pudo viajar: " .. tostring(err2 or err)
			GameStatus.TextColor3 = Color3.fromRGB(255, 90, 90)
		end
	end
end

Con(TeleportService.TeleportInitFailed, function(plr, result, msg)

	if plr ~= Player or not PendingDest then
		return
	end

	if not TriedAsync then
		TriedAsync = true
		local ok = pcall(function()
			TeleportService:TeleportAsync(PendingDest, { Player })
		end)
		if ok then
			return
		end
	end

	GameStatus.Text = "No te dejo entrar: " .. tostring(msg or result)
	GameStatus.TextColor3 = Color3.fromRGB(255, 90, 90)
end)

-- Lista de juegos famosos, cada uno con su ID y boton verde "Configurar"
MakeLabel(GamesPage, "Juegos famosos (toca Configurar, dispara y cruza el portal):", 6, 34, true)

for i, g in ipairs(FamousGames) do

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 56)
	row.LayoutOrder = 6 + i
	row.BackgroundColor3 = ROW_BG
	row.Parent = GamesPage
	Round(8, row)

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Position = UDim2.new(0, 10, 0, 4)
	nameLabel.Size = UDim2.new(1, -130, 0, 28)
	nameLabel.Text = g[1]
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = row

	local nc = Instance.new("UITextSizeConstraint")
	nc.MaxTextSize = 16
	nc.MinTextSize = 7
	nc.Parent = nameLabel

	local idLabel = Instance.new("TextLabel")
	idLabel.BackgroundTransparency = 1
	idLabel.Position = UDim2.new(0, 10, 0, 32)
	idLabel.Size = UDim2.new(1, -130, 0, 20)
	idLabel.Text = "ID: " .. FmtId(g[2])
	idLabel.TextColor3 = Color3.fromRGB(150, 170, 200)
	idLabel.Font = Enum.Font.Gotham
	idLabel.TextScaled = true
	idLabel.TextXAlignment = Enum.TextXAlignment.Left
	idLabel.Parent = row

	local ic2 = Instance.new("UITextSizeConstraint")
	ic2.MaxTextSize = 13
	ic2.MinTextSize = 7
	ic2.Parent = idLabel

	local go = Instance.new("TextButton")
	go.AnchorPoint = Vector2.new(1, 0.5)
	go.Position = UDim2.new(1, -8, 0.5, 0)
	go.Size = UDim2.new(0, 108, 0, 38)
	go.BackgroundColor3 = GREEN
	go.Text = "Configurar"
	go.TextColor3 = Color3.new(1, 1, 1)
	go.Font = Enum.Font.GothamBold
	go.TextScaled = true
	go.Parent = row
	Round(8, go)

	local gc = Instance.new("UITextSizeConstraint")
	gc.MaxTextSize = 16
	gc.MinTextSize = 7
	gc.Parent = go

	go.Activated:Connect(function()
		SetDest(g[2], g[1])
	end)
end

table.insert(Refreshers, RefreshGames)
end

-- PAGINA AGARRE ----------------------------------

local GripPage = Pages[5]

local function GripStepper(text, order, key, step, isRot)

	MakeStepper(GripPage, text, order,
		function() return GripState[key] end,
		function(v)
			if isRot then
				v = v % 360
			end
			GripState[key] = v
			ApplyGrip()
		end,
		step, -10000, 10000, isRot and "%.0f" or "%.2f")
end

GripStepper("Pos X", 1, "px", 0.05, false)
GripStepper("Pos Y", 2, "py", 0.05, false)
GripStepper("Pos Z", 3, "pz", 0.05, false)
GripStepper("Giro X", 4, "rx", 15, true)
GripStepper("Giro Y", 5, "ry", 15, true)
GripStepper("Giro Z", 6, "rz", 15, true)

-- v16: TAMANOS (arriba de todo, order negativo): pistola + portal
MakeLabel(GripPage, "Tamaños", -6, 26, true)

MakeStepper(GripPage, "Tamaño de la pistola", -5,
	function() return NX.gunScale end,
	function(v) NX.SetGunScale(v) end,
	0.1, 0.3, 6, "%.1f")

MakeSizeStepper(GripPage, -4)
NX.MakeWidthStepper(GripPage, -3)
NX.MakeHeightStepper(GripPage, -2)

local RollButton = MakeButton(GripPage, "Rodar arma 90 (si esta recostada)", 7, 40, BTN_BG)
local FlipButton = MakeButton(GripPage, "Invertir canon (si apunta hacia atras)", 8, 40, BTN_BG)
local AxisButton = MakeButton(GripPage, "Cambiar eje del canon (X / Z)", 9, 40, BTN_BG)

RollButton.Activated:Connect(function()
	GripState.rz = (GripState.rz + 90) % 360
	ApplyGrip()
	RefreshAll()
end)

FlipButton.Activated:Connect(function()
	GripState.ry = (GripState.ry + 180) % 360
	ApplyGrip()
	RefreshAll()
end)

AxisButton.Activated:Connect(function()
	GripState.ry = (GripState.ry + 90) % 360
	ApplyGrip()
	RefreshAll()
end)

-- PAGINA COLOCAR ---------------------------------

local PlacePage = Pages[6]
local PlaceButtons = {}

MakeLabel(PlacePage, "Como aparecen los portales:", 1, 30, true)

for i, name in ipairs({ "Acostado (suelo)", "Parado (de pie)", "Volando (cielo)" }) do

	local pb = MakeButton(PlacePage, name, i + 1, 44, BTN_BG)
	PlaceButtons[i] = pb

	pb.Activated:Connect(function()
		SetPlaceMode(i)
	end)
end

MakeStepper(PlacePage, "Distancia cielo", 5,
	function() return SkyDistance end,
	function(v) SkyDistance = v end,
	10, 20, 1000, "%.0f")

MakeLabel(PlacePage, "Volando: toca el cielo y el portal aparece acostado (horizontal) en ese punto del aire. Si tocas una superficie funciona como Acostado. La tecla F cambia de modo.", 6, 84, false)

table.insert(Refreshers, function()
	for i, pb in ipairs(PlaceButtons) do
		if i == PlaceMode then
			pb.BackgroundColor3 = GREEN
		else
			pb.BackgroundColor3 = BTN_BG
		end
	end
end)

-- PAGINA CONFIG ----------------------------------

local CfgPage = Pages[7]

local function MakeToggle(parent, order, text, get, set)

	local b = MakeButton(parent, "", order, 44, BTN_BG)

	local function refresh()
		local on = get()
		b.Text = text .. ": " .. (on and "ON" or "OFF")
		b.BackgroundColor3 = on and GREEN or BTN_BG
	end

	b.Activated:Connect(function()
		set(not get())
		refresh()
	end)

	table.insert(Refreshers, refresh)
	refresh()

	return b
end

MakeLabel(CfgPage, "Portal - configuracion", 1, 30, true)

MakeSizeStepper(CfgPage, 2)
NX.MakeWidthStepper(CfgPage, 3)
NX.MakeHeightStepper(CfgPage, 4)

do
	local resetShape = MakeButton(CfgPage, "Restablecer tamaño / ancho / alto", 5, 40, BTN_BG)

	resetShape.Activated:Connect(function()
		NX.widthMul = 1
		NX.heightMul = 1
		NX.SetPortalSize(1.8)
		RefreshAll()
	end)
end

MakeStepper(CfgPage, "Dist. detras del jugador", 6,
	function() return NX.behindDist end,
	function(v) NX.behindDist = v end,
	1, 4, 40, "%.0f")

MakeToggle(CfgPage, 7, "Mano sigue el cursor",
	function() return NX.aimArm end,
	function(v) NX.aimArm = v end)

MakeToggle(CfgPage, 9, "Animaciones (brazo y disparo)",
	function() return NX.anims end,
	function(v) NX.anims = v end)

MakeToggle(CfgPage, 10, "Bola al acercarte",
	function() return NX.depthFx end,
	function(v) NX.depthFx = v end)

MakeStepper(CfgPage, "Tamaño de la bola", 11,
	function() return NX.belly end,
	function(v) NX.belly = v end,
	0.05, 0.05, 0.8, "%.2f")

MakeToggle(CfgPage, 15, "Bola gira al reves",
	function() return NX.domeSpinDir < 0 end,
	function(v) NX.domeSpinDir = v and -1 or 1 end)

do
	local texBox = Instance.new("TextBox")
	texBox.Size = UDim2.new(1, 0, 0, 40)
	texBox.LayoutOrder = 14
	texBox.BackgroundColor3 = ROW_BG
	texBox.PlaceholderText = "ID de textura de la bola (pega y Enter)"
	texBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 140)
	texBox.Text = NX.domeTexId
	texBox.TextColor3 = Color3.new(1, 1, 1)
	texBox.Font = Enum.Font.Gotham
	texBox.TextScaled = true
	texBox.ClearTextOnFocus = false
	texBox.Parent = CfgPage
	Round(8, texBox)

	texBox.FocusLost:Connect(function()
		NX.ResolveDomeTex(texBox.Text)
	end)
end

MakeStepper(CfgPage, "Ancho de la bola", 9,
	function() return NX.domeSize end,
	function(v) NX.domeSize = v end,
	0.05, 0.2, 0.95, "%.2f")

MakeStepper(CfgPage, "Tiempo de entrada (s)", 12,
	function() return NX.stepIn end,
	function(v) NX.stepIn = v end,
	0.1, 0.2, 2.5, "%.1f")

MakeStepper(CfgPage, "Tiempo de salida (s)", 13,
	function() return NX.emergeTime end,
	function(v) NX.emergeTime = v end,
	0.1, 0.4, 2.5, "%.1f")

MakeStepper(CfgPage, "Giro de mano al equipar", 15,
	function() return NX.vm.twist end,
	function(v) NX.vm.twist = v end,
	10, 0, 360, "%.0f")

MakeLabel(CfgPage, "Tamaño cambia todo el portal; Ancho y Alto lo estiran. Los cambios afectan tambien a los portales ya abiertos. El tamaño de la pistola esta en Agarre.", 16, 80, false)

-- BOTON MENU -------------------------------------

local MenuButton = Instance.new("TextButton")
MenuButton.Name = "MenuButton"
MenuButton.AnchorPoint = Vector2.new(0, 0.5)
MenuButton.Position = UDim2.new(0.885, 0, 0.517, 0)
MenuButton.Size = UDim2.new(0.058, 0, 0.1, 0)
MenuButton.BackgroundColor3 = PANEL_BG
MenuButton.Text = "MENU"
MenuButton.TextColor3 = GREEN
MenuButton.Font = Enum.Font.GothamBold
MenuButton.TextScaled = true
MenuButton.Parent = MenuGui
Round(12, MenuButton)
AddStroke(MenuButton, GREEN, 2)

local mc = Instance.new("UITextSizeConstraint")
mc.MaxTextSize = 22
mc.MinTextSize = 8
mc.Parent = MenuButton

MenuButton.Activated:Connect(function()
	Panel.Visible = not Panel.Visible

	if Panel.Visible and Shared.BombaPanel then
		Shared.BombaPanel.Visible = false
	end

	if Panel.Visible and Shared.PistolaPanel then
		Shared.PistolaPanel.Visible = false
	end

	if Panel.Visible then
		RefreshAll()
	end
end)

CloseButton.Activated:Connect(function()
	Panel.Visible = false
end)

-- Actualiza el contador "Portales activos" mientras el menu esta abierto
task.spawn(function()
	while Alive do
		task.wait(0.25)

		if Panel.Visible or (Shared.BombaPanel and Shared.BombaPanel.Visible) then
			RefreshAll()
		end
	end
end)

ApplyMode()
ShowTab(1)
RefreshAll()

--------------------------------------------------
-- RESPAWN
--------------------------------------------------

local function OnCharacterAdded(newCharacter)

	Character = newCharacter

	pcall(NX.EndEmerge, true)

	NX.arm = nil
	table.clear(NX.pieces)
	NX.ClearGhosts()

	ToolEquipped = false
	PortalGun = nil
	CanShoot = true

	CloseAllPortals()

	task.wait(1)

	CreatePortalGun()
end

Con(Player.CharacterAdded, OnCharacterAdded)

--------------------------------------------------
-- INICIO
--------------------------------------------------

-- v16: decodifica las 8 poses del portal real al arrancar (asi el primer disparo no se traba) y precarga sonidos
task.spawn(function()

	local R = Shared.RickPortal

	NX.ResolveDomeTex(NX.domeTexId)

	if R then
		pcall(R.warm)
	end

	pcall(function()
		ContentProvider:PreloadAsync({ SOUND_OPEN, SOUND_ENTER, SOUND_CLOSE })
	end)
end)

-- Datos compartidos con el modulo de la bomba
Shared.Portals = Portals
Shared.GetModo = function() return CurrentMode end
Shared.GetDestino = function() return DestPlaceId end
Shared.IsInsidePortal = IsInsidePortal
Shared.PlaySound = PlaySound
Shared.SOUND_ENTER = SOUND_ENTER
Shared.Refreshers = Refreshers
Shared.MakeStepper = MakeStepper
Shared.MakeButton = MakeButton
Shared.MakeLabel = MakeLabel
Shared.Round = Round
Shared.AddStroke = AddStroke
Shared.EstilizarPanel = StylePanel
Shared.OcultarPrincipal = function() Panel.Visible = false end
Shared.Colores = {
	GREEN = GREEN, PANEL_BG = PANEL_BG, BTN_BG = BTN_BG,
	ROW_BG = ROW_BG, RED = RED, DARK_RED = DARK_RED,
}
Shared.MenuGui = MenuGui

env.PORTALES_LIMPIAR = function()
	Alive = false

	for _, c in ipairs(Conns) do
		pcall(function() c:Disconnect() end)
	end

	pcall(function() RunService:UnbindFromRenderStep(NX.renderName) end)
	pcall(NX.vmRestore)
	pcall(function()
		local h = Character and Character:FindFirstChildOfClass("Humanoid")
		if h and NX.bodyTurned then h.AutoRotate = true end
	end)
	pcall(NX.EndEmerge, true)
	pcall(NX.ClearGhosts)
	pcall(CloseAllPortals)
	pcall(function()
		if Shared.RickPortal then
			Shared.RickPortal.cleanup()
		end
	end)
	pcall(function() PortalFolder:Destroy() end)
	pcall(function() MenuGui:Destroy() end)
	pcall(function() StandGui:Destroy() end)
	pcall(function() if GunTool then GunTool:Destroy() end end)

	Shared.MenuGui = nil
	Shared.BombaPanel = nil
	Shared.Portals = nil
end

CreatePortalGun()

print("=== SISTEMA CARGADO ===")
print("Portal Gun de Rick C-137 + Menu")

end


--##########################################################################
-- ARRANQUE
--##########################################################################
task.spawn(function()
	local ok, err = pcall(MODULO_PORTALES)
	if not ok then
		warn("[PISTOLA-PORTALES] Falló el módulo: " .. tostring(err))
	end
end)
