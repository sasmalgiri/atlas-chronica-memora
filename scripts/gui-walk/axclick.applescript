-- Click the element of the app's window (or its sheet) whose accessibility identifier is the given one.
on run argv
	set ident to item 1 of argv
	tell application "System Events"
		tell (first process whose bundle identifier is "ecosanskritiinnovation.Kalsmritikosh")
			set roots to {}
			if (count of sheets of window 1) > 0 then set end of roots to sheet 1 of window 1
			set end of roots to window 1
			repeat with r in roots
				set els to entire contents of r
				repeat with e in els
					try
						if (value of attribute "AXIdentifier" of e) is ident then
							click e
							return "clicked"
						end if
					end try
				end repeat
			end repeat
		end tell
	end tell
	return "not found"
end run
