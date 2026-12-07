--!strict
-- ServerScriptService/SculptUtil.luau
-- High-craft procedural 3D sculpting primitives built cleanly from native
-- Roblox parts so every creature, boss, crystal, tool, and palace renders
-- smoothly without relying on fragile external mesh IDs.

local SculptUtil = {}

export type PartPiece = {
	part: BasePart,
	relCF: CFrame,
}

function SculptUtil.makeOrganicPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	meshType: Enum.MeshType,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	if transparency then
		p.Transparency = transparency
	end
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth

	local m = Instance.new("SpecialMesh")
	m.MeshType = meshType
	m.Parent = p

	p.Parent = parent
	return p
end

-- Spans any 3D triangle (a, b, c) with two watertight WedgeParts aligned flush.
function SculptUtil.addTriangleParts(
	parent: Instance,
	namePrefix: string,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	color: Color3,
	mat: Enum.Material,
	transparency: number?,
	thickness: number?,
	outPieces: { PartPiece }?,
	relativeRootCF: CFrame?
): (WedgePart, WedgePart)
	local edges = {
		{ longest = (c - b), a = a, b = b, c = c },
		{ longest = (c - a), a = b, b = a, c = c },
		{ longest = (b - a), a = c, b = a, c = b },
	}
	local best = edges[1]
	if edges[2].longest.Magnitude > best.longest.Magnitude then best = edges[2] end
	if edges[3].longest.Magnitude > best.longest.Magnitude then best = edges[3] end

	local pA, pB, pC = best.a, best.b, best.c
	local ab = pB - pA
	local ac = pC - pA
	local bc = pC - pB
	local bcLen = math.max(0.001, bc.Magnitude)
	local bcUnit = bc / bcLen

	local projLen = ab:Dot(bcUnit)
	local foot = pB + bcUnit * projLen
	local heightVec = foot - pA
	local hLen = math.max(0.005, heightVec.Magnitude)
	local hDir = heightVec / hLen

	local right = ab:Cross(ac)
	if right.Magnitude < 0.0001 then
		right = Vector3.new(1, 0, 0)
	else
		right = right.Unit
	end

	local thick = thickness or 0.06
	local w1Len = math.max(0.005, (pB - foot).Magnitude)
	local w2Len = math.max(0.005, (pC - foot).Magnitude)

	local function buildHalf(suffix: string, sizeVec: Vector3, rightV: Vector3, upV: Vector3, backV: Vector3, centerPos: Vector3): WedgePart
		local w = Instance.new("WedgePart")
		w.Name = namePrefix .. suffix
		w.Size = sizeVec
		w.Color = color
		w.Material = mat
		if transparency then
			w.Transparency = transparency
		end
		w.Anchored = true
		w.CanCollide = false
		w.CastShadow = false
		w.TopSurface = Enum.SurfaceType.Smooth
		w.BottomSurface = Enum.SurfaceType.Smooth
		local worldCF = CFrame.fromMatrix(centerPos, rightV, upV, backV)
		w.CFrame = worldCF
		w.Parent = parent
		if outPieces and relativeRootCF then
			table.insert(outPieces, { part = w, relCF = relativeRootCF:ToObjectSpace(worldCF) })
		end
		return w
	end

	-- Wedge 1: slopes along (pA -> pB), vertical back face along foot->pA
	local d1 = pB - foot
	local back1 = if d1.Magnitude > 0.0001 then d1.Unit else (if ab.Magnitude > 0.0001 then ab.Unit else Vector3.new(0, 0, 1))
	local up1 = -hDir
	local r1Raw = up1:Cross(back1)
	local right1 = if r1Raw.Magnitude > 0.0001 then r1Raw.Unit else right
	local center1 = (pA + pB) * 0.5
	local w1 = buildHalf("_1", Vector3.new(thick, hLen, w1Len), right1, up1, back1, center1)

	-- Wedge 2: slopes along (pA -> pC)
	local d2 = pC - foot
	local back2 = if d2.Magnitude > 0.0001 then d2.Unit else (if ac.Magnitude > 0.0001 then ac.Unit else Vector3.new(0, 0, -1))
	local up2 = -hDir
	local r2Raw = up2:Cross(back2)
	local right2 = if r2Raw.Magnitude > 0.0001 then r2Raw.Unit else right
	local center2 = (pA + pC) * 0.5
	local w2 = buildHalf("_2", Vector3.new(thick, hLen, w2Len), right2, up2, back2, center2)

	return w1, w2
end

-- Builds a smooth exponentially-curving tapering horn or tusk ending in a point.
function SculptUtil.buildCurvedHorn(
	parent: Instance,
	namePrefix: string,
	baseCF: CFrame,
	segments: number,
	radiusStart: number,
	radiusEnd: number,
	segLen: number,
	pitchStepDeg: number,
	yawStepDeg: number,
	color: Color3,
	tipColor: Color3,
	mat: Enum.Material
)
	local curCF = baseCF
	for i = 1, segments do
		local t0 = (i - 1) / segments
		local t1 = i / segments
		local r0 = radiusStart + (radiusEnd - radiusStart) * t0
		local r1 = radiusStart + (radiusEnd - radiusStart) * t1
		local avgR = (r0 + r1) * 0.5
		local isTip = (i == segments)

		local segCenterCF = curCF * CFrame.new(0, segLen * 0.5, 0)
		SculptUtil.makeOrganicPart(
			parent,
			namePrefix .. tostring(i),
			Vector3.new(avgR * 2, segLen * 1.18, avgR * 2),
			segCenterCF,
			if isTip then tipColor else color,
			mat,
			if isTip then Enum.MeshType.Head else Enum.MeshType.Sphere,
			nil
		)
		if isTip then
			-- Add razor needle tip cap
			local cap = Instance.new("WedgePart")
			cap.Name = namePrefix .. "Needle"
			cap.Size = Vector3.new(avgR * 1.35, segLen * 1.1, avgR * 1.35)
			cap.CFrame = segCenterCF * CFrame.new(0, segLen * 0.55, 0)
			cap.Color = tipColor
			cap.Material = mat
			cap.Anchored = true
			cap.CanCollide = false
			cap.CastShadow = false
			cap.Parent = parent
		end
		curCF = curCF
			* CFrame.new(0, segLen * 0.92, 0)
			* CFrame.Angles(math.rad(pitchStepDeg), math.rad(yawStepDeg), 0)
	end
end

-- Builds a smooth faceted pyramidal crystal spire (cylinder shaft + 2 crossed wedge crown)
function SculptUtil.buildCrystalSpire(
	parent: Instance,
	namePrefix: string,
	cf: CFrame,
	width: number,
	height: number,
	color: Color3,
	mat: Enum.Material,
	transparency: number?
): Part
	local shaftH = height * 0.68
	local tipH = height * 0.38
	local shaft = Instance.new("Part")
	shaft.Name = namePrefix
	shaft.Shape = Enum.PartType.Cylinder
	shaft.Size = Vector3.new(shaftH, width, width)
	shaft.CFrame = cf * CFrame.new(0, shaftH * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90))
	shaft.Color = color
	shaft.Material = mat
	if transparency then
		shaft.Transparency = transparency
	end
	shaft.Anchored = true
	shaft.CanCollide = false
	shaft.CastShadow = false
	shaft.Parent = parent

	for rotIdx = 0, 3 do
		local cw = Instance.new("CornerWedgePart")
		cw.Name = namePrefix .. "_Facet" .. tostring(rotIdx)
		cw.Size = Vector3.new(width * 0.54, tipH, width * 0.54)
		local yaw = rotIdx * (math.pi * 0.5)
		local off = CFrame.Angles(0, yaw, 0) * CFrame.new(width * 0.25, shaftH + tipH * 0.45, width * 0.25)
		cw.CFrame = cf * off * CFrame.Angles(0, yaw, 0)
		cw.Color = color
		cw.Material = mat
		if transparency then
			cw.Transparency = transparency
		end
		cw.Anchored = true
		cw.CanCollide = false
		cw.CastShadow = false
		cw.Parent = parent
	end

	return shaft
end

function SculptUtil.addRimHighlight(target: Instance, outlineColor: Color3, outlineTransparency: number?)
	local h = Instance.new("Highlight")
	h.Name = "StudioRimHighlight"
	h.OutlineColor = outlineColor
	h.OutlineTransparency = outlineTransparency or 0.35
	h.FillTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = target
end

function SculptUtil.attachTrail(part: BasePart, offsetA: Vector3, offsetB: Vector3, color: Color3, lifetime: number?)
	local a0 = Instance.new("Attachment")
	a0.Position = offsetA
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = offsetB
	a1.Parent = part

	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.Lifetime = lifetime or 0.35
	trail.LightEmission = 0.85
	trail.MinLength = 0.08
	trail.Parent = part
end

return SculptUtil
