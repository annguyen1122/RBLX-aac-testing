local animationFunctions = {}

function animationFunctions.placeholderDeath(animator)
	--TEMP ANIMATION TEST
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://109882656860274"
	local animationTrack = animator:LoadAnimation(animation)
	animationTrack:Play()
	animationTrack:GetMarkerReachedSignal("fallenDown"):Wait()
	animationTrack:Destroy()

	local animationDowned = Instance.new("Animation")
	animationDowned.AnimationId = "rbxassetid://75885028653234"
	local animationTrackDowned = animator:LoadAnimation(animationDowned)
	animationTrackDowned:Play()
	
	return animationTrackDowned
end

----deprecated cause i added like a thing below as a flag to combine them.
--function animationFunctions.swordLungeMirrored(animator)
--	local animation = Instance.new("Animation")
--	animation.AnimationId = 'rbxassetid://121072191175888'
--	local animtrack = animator:LoadAnimation(animation)
--	animtrack:Play()
--	animtrack:GetMarkerReachedSignal("prepare"):Connect(function()
--		local sound = Instance.new("Sound")
--		sound.SoundId = "rbxassetid://12222225"
--		sound.Playing = true
--		sound.Parent = animator.Parent
--	end)
--	animtrack:GetMarkerReachedSignal("lunge"):Connect(function()
--		local sound = Instance.new("Sound")
--		sound.SoundId = "rbxassetid://12222208"
--		sound.Playing = true
--		sound.Parent = animator.Parent
--	end)
	
--	game.Debris:AddItem(animtrack, 5)
--end

function animationFunctions.swordLunge(animator, isMirrored)
	local animation = Instance.new("Animation")
	if isMirrored == true then
		animation.AnimationId = 'rbxassetid://121072191175888'
	else
		animation.AnimationId = 'rbxassetid://116166949736082'
	end
	local animtrack = animator:LoadAnimation(animation)
	animtrack:Play()
	animtrack:GetMarkerReachedSignal("prepare"):Connect(function()
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://12222225"
		sound.Playing = true
		sound.Parent = animator.Parent
	end)
	animtrack:GetMarkerReachedSignal("lunge"):Connect(function()
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://12222208"
		sound.Playing = true
		sound.Parent = animator.Parent
	end)

	game.Debris:AddItem(animtrack, 5)
end

function animationFunctions.swordIdle(animator, isMirrored)
	local animation = Instance.new("Animation")
	animation.Name = "Idle"
	if isMirrored == true then
		animation.AnimationId = 'rbxassetid://103420326914248'
	else
		animation.AnimationId = 'rbxassetid://91973630403819'
	end

	local animtrack = animator:LoadAnimation(animation)
	animtrack:Play()
	
	return animtrack
end

function animationFunctions.swordDowned(animator, isMirrored)
	local animation = Instance.new("Animation")
	
	--stops the current idle animation to replace with the downed.
	for i, playingAnim in animator:GetPlayingAnimationTracks() do
		if playingAnim.Name == "Idle" then
			playingAnim:Stop()
		end
	end
	
	--transition
	local transitionAnim = Instance.new("Animation")
	transitionAnim.AnimationId = "rbxassetid://118049718800206"
	local animationTrack = animator:LoadAnimation(transitionAnim)
	animationTrack:Play()
	animationTrack:GetMarkerReachedSignal("fallenDown"):Wait()
	animationTrack:Destroy()

	--no mirrored varient yet
	if isMirrored == true then
		animation.AnimationId = 'rbxassetid://90254888508644'
	else
		animation.AnimationId = 'rbxassetid://90254888508644'
	end
	
	
	local animtrack = animator:LoadAnimation(animation)
	animtrack:Play()
	return animtrack
end


-- no mirrored varient yet
function animationFunctions.shieldIdle(animator, isMirrored)
	local animation = Instance.new("Animation")
	animation.Name = "Idle"
	if isMirrored == true then
		animation.AnimationId = "rbxassetid://132678272958907"
	else
		animation.AnimationId = "rbxassetid://132678272958907"
	end

	local animtrack = animator:LoadAnimation(animation)
	animtrack:Play()

	return animtrack
end

-- no mirrored varient yet
function animationFunctions.trowelIdle(animator, isMirrored)
	local animation = Instance.new("Animation")
	animation.Name = "Idle"
	if isMirrored == true then
		animation.AnimationId = "rbxassetid://134303738884805"
	else
		animation.AnimationId = "rbxassetid://134303738884805"
	end
	local animtrack = animator:LoadAnimation(animation)
	animtrack:Play()
	return animtrack
end

-- no mirrored varient yet
function animationFunctions.trowelBuild(animator, isMirrored)
	local animation = Instance.new("Animation")
	animation.Name = "Idle"
	if isMirrored == true then
		animation.AnimationId = "rbxassetid://116980686855782"
	else
		animation.AnimationId = "rbxassetid://116980686855782"
	end
	local animtrack = animator:LoadAnimation(animation)
	animtrack:Play()
	return animtrack
end

-- no mirrored varient yet
function animationFunctions.trowelKick(animator, isMirrored)
	local animation = Instance.new("Animation")
	animation.Name = "Idle"
	if isMirrored == true then
		animation.AnimationId = "rbxassetid://113539236211304"
	else
		animation.AnimationId = "rbxassetid://113539236211304"
	end
	local animtrack = animator:LoadAnimation(animation)
	animtrack:Play()
	return animtrack
end

--TODO: condense alot of these anims into one, cause lot of them are repeating stuff. but also make sure to allow for the more complex ones, and by complex i mean like the ones with sound or projectiles or effects.

return animationFunctions
