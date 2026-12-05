return function(Context)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library
	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "FINAL REGRESSION TEST",
	})

	local Main = Window:CreateTab({
		Name = "Main",
		Icon = "house",
	})

	local Features = Window:CreateTab({
		Name = "Features",
		Icon = "layers",
	})

	local Settings = Window:CreateTab({
		Name = "Settings",
		Icon = "settings",
	})

	local General = Main:CreateSection({
		Name = "General",
		Icon = "apple",
	})

	local Advanced = Features:CreateSection({
		Name = "Advanced",
		Icon = "terminal",
	})

	local Preferences = Settings:CreateSection({
		Name = "Preferences",
	})

	Test("Initial navigation", function()
		assert(Window:GetTabCount() == 3)
		assert(Window:GetActiveTab() == Main)
		assert(Main.Page.Visible)
		assert(not Features.Page.Visible)
	end)

	Test("Section lookup", function()
		assert(Main:GetSection("General") == General)
		assert(Main:GetSectionCount() == 1)
	end)

	Test("Lucide icon registry", function()
		assert(Library:HasIcon("apple"))
		assert(Library:GetIcon("apple") ~= nil)
		assert(Library:GetIcon("invalid-icon-name") == nil)
	end)

	Test("Duplicate tab protection", function()
		local Success = pcall(function()
			Window:CreateTab({
				Name = "Main",
			})
		end)

		assert(not Success)
	end)

	Test("Theme propagation", function()
		Window:SetTheme("Light")

		assert(Window:GetTheme() == "Light")

		assert(
			General:GetPalette().Surface
				== Window:GetPalette().Surface
		)

		assert(
			Preferences:GetPalette().Text
				== Window:GetPalette().Text
		)

		Window:SetTheme("Dark")
	end)

	Test("Accent propagation", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Window:SetAccent(Accent)

		assert(General:GetPalette().Accent == Accent)
		assert(Advanced:GetPalette().Accent == Accent)
		assert(Preferences:GetPalette().Accent == Accent)

		Window:ResetAccent()
	end)

	Test("Inactive tab removal", function()
		assert(Window:RemoveTab("Features"))

		assert(Window:GetTabCount() == 2)
		assert(Window:GetTab("Features") == nil)

		assert(Features:IsDestroyed())
		assert(Advanced.IsDestroyed)

		assert(Window:GetActiveTab() == Main)
	end)

	Test("Active tab removal", function()
		assert(Window:RemoveTab(Main))

		assert(Main:IsDestroyed())
		assert(General.IsDestroyed)

		assert(Window:GetTabCount() == 1)
		assert(Window:GetActiveTab() == Settings)
		assert(Settings.Page.Visible)
	end)

	Test("Direct tab destruction", function()
		Settings:Destroy()

		assert(Settings:IsDestroyed())
		assert(Preferences.IsDestroyed)

		assert(Window:GetTabCount() == 0)
		assert(Window:GetActiveTab() == nil)
	end)

	Test("Recreating destroyed tabs", function()
		local NewMain = Window:CreateTab({
			Name = "Main",
			Icon = "house",
		})

		assert(Window:GetTabCount() == 1)
		assert(Window:GetActiveTab() == NewMain)

		assert(NewMain.Page.Visible)
	end)

	Test("ClearTabs", function()
		local Temporary = Window:CreateTab({
			Name = "Temporary",
		})

		local Section = Temporary:CreateSection({
			Name = "Temporary Section",
		})

		Window:ClearTabs()

		assert(Window:GetTabCount() == 0)
		assert(Window:GetActiveTab() == nil)

		assert(Temporary:IsDestroyed())
		assert(Section.IsDestroyed)
	end)

	Test("Multiple window isolation", function()
		local SecondWindow = Library:CreateWindow({
			Title = "Second Window",
			Theme = "Light",
		})

		local FirstTab = Window:CreateTab({
			Name = "Main",
		})

		local SecondTab = SecondWindow:CreateTab({
			Name = "Main",
		})

		assert(Library:GetWindowCount() == 2)

		assert(not Window:RemoveTab(SecondTab))

		assert(Window:GetTab("Main") == FirstTab)
		assert(SecondWindow:GetTab("Main") == SecondTab)

		assert(Window:GetTheme() == "Dark")
		assert(SecondWindow:GetTheme() == "Light")

		SecondWindow:Close()

		assert(SecondTab:IsDestroyed())
		assert(not FirstTab:IsDestroyed())

		assert(Library:GetWindowCount() == 1)
	end)

	Test("Window cleanup", function()
		local Tab = Window:CreateTab({
			Name = "Cleanup",
		})

		local Section = Tab:CreateSection({
			Name = "Cleanup Section",
		})

		Window:Close()

		assert(Window.IsClosed)
		assert(Window.Gui.Parent == nil)

		assert(Tab:IsDestroyed())
		assert(Section.IsDestroyed)

		assert(Window:GetTabCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)

	Test("DestroyAll", function()
		local First = Library:CreateWindow({
			Title = "First",
		})

		local Second = Library:CreateWindow({
			Title = "Second",
		})

		Library:DestroyAll()

		assert(First.IsClosed)
		assert(Second.IsClosed)

		assert(Library:GetWindowCount() == 0)
	end)
end
