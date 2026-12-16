local MusicHandler = {}

function MusicHandler.PlaySong(songName) -- TODO: probably change this later to be a dict of songs, with info on id, loop or not, etc.
	MusicHandler.StopSong()
	
	local newSong = Instance.new("Sound")
	if songName == "QuietWater" then
		newSong.SoundId = "rbxassetid://83586445843607"
		newSong.Looped = true
	elseif songName == "QuietGlade" then
		newSong.SoundId = 'rbxassetid://103545604241014'
		newSong.Looped = true
	elseif songName == "ScarletForest" then
		newSong.SoundId = 'rbxassetid://120419041924799'
		newSong.Volume = 0.1
		newSong.Looped = true
	end
	newSong.Playing = true
	newSong.Parent = game.Workspace.CurrentSong
end

function MusicHandler.StopSong()
	for i, v in game.Workspace.CurrentSong:GetChildren() do
		v:Destroy()
	end
end
	


return MusicHandler
