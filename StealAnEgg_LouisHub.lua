-- Louis Hub - Steal An Egg
-- Fitur Steal An Egg dipindahkan ke UI LouisHub bilingual (English / Indonesia).
-- Tab Events sengaja dikosongkan: Events (Coming Soon).

local services = {
    Players = game:GetService("Players"),
    ReplicatedStorage = game:GetService("ReplicatedStorage"),
    Workspace = workspace,
    RunService = game:GetService("RunService"),
    TweenService = game:GetService("TweenService"),
    PathfindingService = game:GetService("PathfindingService"),
    UserInputService = game:GetService("UserInputService"),
    ProximityPromptService = game:GetService("ProximityPromptService"),
    TeleportService = game:GetService("TeleportService"),
    HttpService = game:GetService("HttpService"),
    CollectionService = game:GetService("CollectionService"),
    StarterGui = game:GetService("StarterGui"),
    Lighting = game:GetService("Lighting"),
    SoundService = game:GetService("SoundService")
}

local environment = (type(getgenv) == "function" and getgenv()) or _G
local runtime = {Alive = true, Threads = {}, Connections = {}, Cleanups = {}}
if environment.LouisHubStealAnEggRuntime
    and type(environment.LouisHubStealAnEggRuntime.Destroy) == "function" then
    pcall(function() environment.LouisHubStealAnEggRuntime:Destroy() end)
end
environment.LouisHubStealAnEggRuntime = runtime

function runtime:Spawn(callback)
    if not self.Alive then return end
    local thread
    thread = coroutine.create(function()
        local success, result = pcall(callback)
        self.Threads[thread] = nil
        if not success then self.LastError = result end
    end)
    self.Threads[thread] = true
    task.spawn(thread)
    return thread
end

function runtime:Connect(signal, callback)
    local connection = signal:Connect(function(...) if self.Alive then callback(...) end end)
    table.insert(self.Connections, connection)
    return connection
end

function runtime:AddCleanup(callback)
    table.insert(self.Cleanups, callback)
end

function runtime:Destroy()
    if not self.Alive then return end
    self.Alive = false
    for _, connection in ipairs(self.Connections) do pcall(function() connection:Disconnect() end) end
    for index = #self.Cleanups, 1, -1 do pcall(self.Cleanups[index]) end
    for thread in pairs(self.Threads) do if thread ~= coroutine.running() then pcall(task.cancel, thread) end end
    table.clear(self.Connections)
    table.clear(self.Threads)
    if environment.LouisHubStealAnEggRuntime == self then environment.LouisHubStealAnEggRuntime = nil end
end

--============================================================
-- LouisHub UI
--============================================================
local Library, libraryLoadError
for _, url in ipairs({
    "https://raw.githubusercontent.com/louis10333-cloud/LouisHubUI/main/LouisHubUI.lua",
    "https://raw.githubusercontent.com/louis10333-cloud/LouisHubUI/refs/heads/main/LouisHubUI.lua",
}) do
    local ok, result = pcall(function()
        local body = game:HttpGet(url)
        assert(type(body) == "string" and body:find("LouisHub UI", 1, true)
            and body:find("CreateWindow", 1, true), "unexpected LouisHub response")
        local chunk, compileError = loadstring(body)
        assert(chunk, compileError or "LouisHub compile failed")
        local loaded = chunk()
        assert(type(loaded) == "table" and type(loaded.CreateWindow) == "function",
            "LouisHub did not return a library")
        return loaded
    end)
    if ok then
        Library = result
        break
    end
    libraryLoadError = result
end
if not Library then
    error("[Louis Hub] LouisHub UI failed to load: " .. tostring(libraryLoadError), 0)
end
print("[Louis Hub] LouisHub UI loaded", Library.Version or "")

local localPlayer = services.Players.LocalPlayer
local userId = localPlayer and localPlayer.UserId or 0
local configFolder = "LouisHubStealAnEgg" .. tostring(userId)
local namedConfigFolder = "LouisHub/StealAnEgg/" .. tostring(userId) .. "/Configs"

local IndonesianText = {
    ["Farm"] = "Farm", ["Automation"] = "Otomatisasi", ["Inventory"] = "Inventaris",
    ["Events (Coming Soon)"] = "Events (Coming Soon)", ["Minigames"] = "Minigame",
    ["ESP"] = "ESP", ["Character"] = "Karakter", ["Combat"] = "Pertarungan",
    ["Servers"] = "Server", ["Misc"] = "Lainnya", ["Configuration"] = "Konfigurasi",
    ["About"] = "Tentang", ["Language"] = "Bahasa", ["General"] = "Umum",
    ["Steal An Egg"] = "Steal An Egg", ["Louis Hub"] = "Louis Hub",

    ["Auto Steal"] = "Auto Curi", ["Steal Egg"] = "Curi Telur",
    ["Steal Rarest Egg"] = "Curi Telur Terlangka", ["Preview Target"] = "Lihat Target",
    ["Target Filters"] = "Filter Target", ["Steal Priority"] = "Prioritas Curi",
    ["Minimum Rarity"] = "Rarity Minimum", ["Rarities"] = "Rarity", ["Areas"] = "Area",
    ["Mutations"] = "Mutasi", ["Species (comma separated)"] = "Species (pisahkan dengan koma)",
    ["Target Specific Eggs (categories)"] = "Target Telur Tertentu (kategori)",
    ["Target Areas"] = "Area Target", ["Minimum Weight (kg)"] = "Berat Minimum (kg)",
    ["Minimum Income /s"] = "Income Minimum /s", ["Drop At Safe Zone"] = "Jatuhkan di Safe Zone",
    ["Wait For Night Reset"] = "Tunggu Reset Malam", ["Skip Guarded Eggs"] = "Lewati Telur yang Dijaga",
    ["Steal Missing Index Eggs"] = "Curi Telur Index yang Belum Punya",
    ["Steal Missing Lab Eggs"] = "Curi Telur Lab yang Belum Punya",
    ["Travel"] = "Perjalanan", ["Travel Method"] = "Metode Travel",
    ["Travel Speed"] = "Kecepatan Travel", ["Drop Carried Egg"] = "Jatuhkan Telur yang Dibawa",
    ["Return Home"] = "Kembali ke Base", ["Stop Route"] = "Stop Rute",
    ["Auto Place"] = "Auto Taruh", ["Auto Place Egg"] = "Auto Taruh Telur",
    ["Place Inventory"] = "Taruh dari Inventory", ["Place Rule"] = "Aturan Taruh",
    ["Place Order"] = "Urutan Taruh", ["Place Rarities"] = "Rarity yang Ditaruh",
    ["Place Specific Eggs (categories)"] = "Taruh Telur Tertentu (kategori)",
    ["Minimum Place Income /s"] = "Income Minimum untuk Ditaruh /s",
    ["Minimum Place Weight"] = "Berat Minimum untuk Ditaruh",
    ["Place Spacing"] = "Jarak Antar Telur", ["Auto Hatch"] = "Auto Menetas",
    ["Hatch Delay"] = "Delay Menetas", ["Hatch Eggs"] = "Menetaskan Telur",
    ["Session"] = "Sesi", ["Stop All Automation"] = "Stop Semua Automation",

    ["Auto Treadmill"] = "Auto Treadmill", ["Treadmill Level Limit"] = "Batas Level Treadmill",
    ["Auto Upgrade Treadmill"] = "Auto Upgrade Treadmill", ["Upgrade Treadmill"] = "Upgrade Treadmill",
    ["Auto Upgrade Pen"] = "Auto Upgrade Pen", ["Upgrade Pen"] = "Upgrade Pen",
    ["Auto Equip"] = "Auto Equip", ["Auto Equip Best"] = "Auto Equip Terbaik",
    ["Equip Best"] = "Equip Terbaik", ["Equip Interval"] = "Interval Equip",
    ["Auto Fuse"] = "Auto Fuse", ["Maximum Rarity"] = "Rarity Maksimum",
    ["Species To Fuse (categories)"] = "Species untuk Fuse (kategori)",
    ["Fuse Priority"] = "Prioritas Fuse", ["Skip Mutated Pets"] = "Lewati Pet Mutasi",
    ["Eject Incomplete Slots"] = "Keluarkan Slot Belum Lengkap", ["Fuse Pets"] = "Fuse Pet",
    ["Auto Favorite"] = "Auto Favorit", ["Favorite Rule"] = "Aturan Favorit",
    ["Favorite Min Rarity"] = "Rarity Minimum Favorit", ["Favorite Mutations"] = "Mutasi Favorit",
    ["Favorite Min Income /s"] = "Income Minimum Favorit /s",
    ["Always Favorite Species (categories)"] = "Species Selalu Favorit (kategori)",
    ["Favorite Pets"] = "Jadikan Pet Favorit", ["Auto Favorite Equipped"] = "Auto Favorit yang Dipakai",
    ["Auto Unfavorite Equipped"] = "Auto Hapus Favorit yang Dipakai",
    ["Unfavorite Equipped Now"] = "Hapus Favorit yang Dipakai Sekarang",
    ["Auto Mutation"] = "Auto Mutasi", ["Mutate Target Eggs (categories)"] = "Target Telur Mutasi (kategori)",
    ["Mutations To Use"] = "Mutasi yang Dipakai", ["Mutate Min Rarity"] = "Rarity Minimum Mutasi",
    ["Mutate Min Income /s"] = "Income Minimum Mutasi /s", ["Mutate Priority"] = "Prioritas Mutasi",
    ["Auto Buy Nitro"] = "Auto Beli Nitro", ["Auto Mutate"] = "Auto Mutasi",
    ["Apply Mutation"] = "Pakai Mutasi",

    ["Sell Eggs"] = "Jual Telur", ["Sell Egg Rule"] = "Aturan Jual Telur",
    ["Egg Max Rarity"] = "Rarity Maksimum Telur", ["Egg Sell Income /s"] = "Income Jual Telur /s",
    ["Keep Mutated Eggs"] = "Simpan Telur Mutasi", ["Keep Halloween Eggs"] = "Simpan Telur Halloween",
    ["Blacklist Sell Eggs (categories)"] = "Blacklist Jual Telur (kategori)",
    ["Auto Sell Eggs"] = "Auto Jual Telur", ["Sell Eggs Now"] = "Jual Telur Sekarang",
    ["Sell Pets"] = "Jual Pet", ["Sell Pet Rule"] = "Aturan Jual Pet",
    ["Pet Max Rarity"] = "Rarity Maksimum Pet", ["Pet Sell Income /s"] = "Income Jual Pet /s",
    ["Keep Mutated Pets"] = "Simpan Pet Mutasi", ["Unequip Before Selling"] = "Lepas Equip Sebelum Jual",
    ["Blacklist Sell Pets (categories)"] = "Blacklist Jual Pet (kategori)",
    ["Keep Best Pets"] = "Simpan Pet Terbaik", ["Auto Sell Pets"] = "Auto Jual Pet",
    ["Sell Pets Now"] = "Jual Pet Sekarang", ["Sell Lab Eggs"] = "Jual Telur Lab",
    ["Lab Egg Rule"] = "Aturan Telur Lab", ["Lab Egg Max Rarity"] = "Rarity Maksimum Telur Lab",
    ["Lab Egg Sell Income /s"] = "Income Jual Telur Lab /s",
    ["Keep Mutated Lab Eggs"] = "Simpan Telur Lab Mutasi",
    ["Keep Lab Pets (categories)"] = "Simpan Pet Lab (kategori)",
    ["Auto Sell Lab Eggs"] = "Auto Jual Telur Lab", ["Sell Lab Eggs Now"] = "Jual Telur Lab Sekarang",
    ["Lab Trade-In"] = "Tukar Lab", ["Lab Banners"] = "Banner Lab",
    ["Auto Reroll Lab Recipe"] = "Auto Reroll Resep Lab", ["Auto Lab"] = "Auto Lab",
    ["Trade In Lab Recipe"] = "Tukar Resep Lab", ["Progression"] = "Progres",
    ["Auto Collect"] = "Auto Ambil", ["Claim Offline & Codex Now"] = "Ambil Offline & Codex Sekarang",
    ["Selected Trails"] = "Trail Terpilih", ["Auto Buy Selected Trails"] = "Auto Beli Trail Terpilih",
    ["Buy Selected Trails"] = "Beli Trail Terpilih", ["Auto Buy All Trails"] = "Auto Beli Semua Trail",
    ["Buy All Cash Trails"] = "Beli Semua Trail Cash", ["Auto Equip Best Trail"] = "Auto Equip Trail Terbaik",
    ["Equip Best Trail"] = "Equip Trail Terbaik", ["Predictors"] = "Prediksi",
    ["Refresh Predictors"] = "Refresh Prediksi",

    ["Minigame Eggs"] = "Telur Minigame", ["Auto Steal Minigame Egg"] = "Auto Curi Telur Minigame",
    ["Capture The Egg"] = "Capture The Egg", ["Auto Capture Event Egg"] = "Auto Capture Telur Event",
    ["Take It From The Holder"] = "Ambil dari yang Membawa", ["Hold Height"] = "Tinggi Membawa",
    ["Keep Away Distance"] = "Jarak Menjauh", ["Butterfly Bloom"] = "Butterfly Bloom",
    ["Auto Butterfly Bloom"] = "Auto Butterfly Bloom", ["Catch Priority"] = "Prioritas Tangkap",
    ["Catch Butterflies"] = "Tangkap Kupu-kupu", ["Butterfly Speed"] = "Kecepatan Kupu-kupu",
    ["Auto Trade Up"] = "Auto Trade Up", ["Auto Craft Essence"] = "Auto Craft Essence",
    ["Quest Automation"] = "Automation Quest", ["Auto Wisp"] = "Auto Wisp",
    ["Auto Banjo Cricket"] = "Auto Banjo Cricket",

    ["Egg ESP"] = "ESP Telur", ["ESP Eggs"] = "ESP Telur", ["Own Base Eggs"] = "Telur Base Sendiri",
    ["Other Base Eggs"] = "Telur Base Orang Lain", ["Highlight Eggs"] = "Highlight Telur",
    ["ESP Min Rarity"] = "Rarity Minimum ESP", ["ESP Min Income /s"] = "Income Minimum ESP /s",
    ["ESP Show Info"] = "Info yang Ditampilkan ESP", ["ESP Egg Rarities"] = "Rarity Telur ESP",
    ["ESP Egg Mutations"] = "Mutasi Telur ESP", ["ESP View Distance"] = "Jarak Pandang ESP",
    ["ESP Label Size"] = "Ukuran Label ESP", ["Other ESP"] = "ESP Lainnya",
    ["ESP Guards"] = "ESP Guard", ["ESP Players"] = "ESP Player", ["Refresh ESP"] = "Refresh ESP",

    ["Movement"] = "Gerakan", ["Walk Speed"] = "Kecepatan Jalan", ["Custom Speed"] = "Speed Custom",
    ["Jump Power"] = "Kekuatan Lompat", ["Custom Jump"] = "Lompat Custom",
    ["Infinite Jump"] = "Lompat Tanpa Batas", ["Safety"] = "Keamanan",
    ["Anti Ragdoll"] = "Anti Ragdoll", ["Anti Void"] = "Anti Void", ["Anti Trap"] = "Anti Trap",
    ["Instant Prompts"] = "Prompt Instan", ["Invisibility"] = "Tidak Terlihat",
    ["Auto Hit"] = "Auto Hit", ["Combat Mode"] = "Mode Pertarungan", ["Hit Player"] = "Player yang Dipukul",
    ["Hit Tween Speed"] = "Kecepatan Tween Pukul", ["Hit Max Speed"] = "Kecepatan Maksimum Pukul",
    ["Hit Lead"] = "Lead Pukulan", ["Hit Sweep"] = "Sweep Pukulan",
    ["Refresh Player List"] = "Refresh Daftar Player",

    ["Server Hop"] = "Pindah Server", ["Hop Mode"] = "Mode Pindah",
    ["Hop Delay"] = "Delay Pindah", ["Find A Server"] = "Cari Server", ["Auto Hop"] = "Auto Pindah Server",
    ["Rejoin Server"] = "Rejoin Server", ["Auto Rejoin When Disconnected"] = "Auto Rejoin saat Terputus",
    ["Copy Job ID"] = "Salin Job ID", ["Server Job ID"] = "Job ID Server",
    ["Paste a JobId"] = "Tempel JobId", ["Join Job ID"] = "Join Job ID",
    ["Egg Finder"] = "Pencari Telur", ["Sync With Auto Steal Filters"] = "Samakan dengan Filter Auto Curi",
    ["Hop Finder Mode"] = "Mode Pencari Pindah", ["Rarity To Wait For"] = "Rarity yang Ditunggu",
    ["Min Rarity"] = "Rarity Minimum", ["Finder Rarities"] = "Rarity Pencari",
    ["Min Value To Find"] = "Value Minimum yang Dicari", ["First Hop Delay"] = "Delay Pindah Pertama",
    ["Auto Hop Finder"] = "Auto Pencari Pindah",

    ["Performance"] = "Performa", ["FPS Cap"] = "Batas FPS",
    ["Disable 3D Render"] = "Matikan Render 3D", ["Background Color"] = "Warna Background",
    ["Optimizer"] = "Optimizer", ["Hide Game UI"] = "Sembunyikan UI Game",
    ["Anti AFK"] = "Anti AFK", ["Utility"] = "Utilitas", ["Unload Louis Hub"] = "Matikan Louis Hub",
    ["Configuration Name"] = "Nama Konfigurasi", ["Select Configuration"] = "Pilih Konfigurasi",
    ["Save Configuration"] = "Simpan Konfigurasi", ["Load Configuration"] = "Muat Konfigurasi",
    ["Delete Configuration"] = "Hapus Konfigurasi", ["Refresh Configurations"] = "Refresh Konfigurasi",
    ["Autoload Configuration"] = "Autoload Konfigurasi", ["Open Language Tab"] = "Buka Tab Bahasa",
    ["English"] = "English", ["Indonesia"] = "Indonesia",

    ["Highest Value"] = "Value Tertinggi", ["Best Rarity"] = "Rarity Terbaik",
    ["Biggest Weight"] = "Berat Terbesar", ["Best Mutation"] = "Mutasi Terbaik",
    ["Lowest Value"] = "Value Terendah", ["Closest"] = "Terdekat", ["Any"] = "Semua",
    ["Off"] = "Mati", ["Walk"] = "Jalan", ["Tween"] = "Tween", ["Step"] = "Step",
    ["Always"] = "Selalu", ["Steal Idle"] = "Saat Auto Curi Idle", ["After Steal"] = "Setelah Curi",
    ["Night Only"] = "Malam Saja", ["Biggest Size"] = "Ukuran Terbesar",
    ["Smallest Size"] = "Ukuran Terkecil", ["Backpack Order"] = "Urutan Backpack",
    ["Match All"] = "Cocok Semua", ["Match Any"] = "Cocok Salah Satu",
    ["Any Mutation"] = "Mutasi Apa Saja", ["Rarity Only"] = "Rarity Saja",
    ["Value Only"] = "Value Saja", ["Rarity And Value"] = "Rarity dan Value",
    ["Rarity Or Value"] = "Rarity atau Value", ["Rarest"] = "Terlangka", ["Nearest"] = "Terdekat",
    ["Name"] = "Nama", ["Rarity"] = "Rarity", ["Mutation"] = "Mutasi", ["Value"] = "Value",
    ["Weight"] = "Berat", ["Size"] = "Ukuran", ["Sell"] = "Harga Jual", ["Distance"] = "Jarak",
    ["Area"] = "Area", ["State"] = "Status", ["Egg Holders"] = "Pembawa Telur",
    ["Specific Player"] = "Player Tertentu", ["Hit Aura"] = "Hit Aura",
    ["Least Players"] = "Player Paling Sedikit", ["Most Players"] = "Player Paling Banyak",
    ["Random"] = "Acak", ["Until An Egg Matches"] = "Sampai Ada Telur yang Cocok",
    ["Steal Then Hop"] = "Curi Lalu Pindah", ["After A Rare Spawns"] = "Setelah yang Langka Muncul",
    ["White"] = "Putih", ["Black"] = "Hitam", ["None"] = "Tidak Ada", ["Normal"] = "Normal",

    ["Steal"] = "Curi", ["Place"] = "Taruh", ["Hatch"] = "Menetas", ["Runtime"] = "Status Script",
    ["Dashboard"] = "Dashboard", ["Treadmill"] = "Treadmill",
    ["TreadmillUpgrade"] = "Upgrade Treadmill", ["PenUpgrade"] = "Upgrade Pen",
    ["Equip"] = "Equip", ["Fuse"] = "Fuse", ["Favorite"] = "Favorit", ["EggSell"] = "Jual Telur",
    ["PetSell"] = "Jual Pet", ["LabSell"] = "Jual Lab", ["Lab"] = "Lab", ["Collect"] = "Ambil",
    ["Trails"] = "Trail", ["EquipTrail"] = "Equip Trail", ["EggPredictor"] = "Prediksi Telur",
    ["LabPredictor"] = "Prediksi Lab", ["FusePredictor"] = "Prediksi Fuse",
    ["Minigame"] = "Minigame", ["Capture"] = "Capture", ["Butterfly"] = "Kupu-kupu",
    ["Wisp"] = "Wisp", ["Banjo"] = "Banjo", ["Server"] = "Server", ["Finder"] = "Pencari Telur",
    ["Data"] = "Data", ["Input"] = "Input", ["Character"] = "Karakter",

    ["On"] = "Nyala", ["Idle"] = "Idle", ["Running"] = "Berjalan", ["Loading"] = "Memuat",
    ["Starting"] = "Mulai", ["Queued"] = "Antre", ["Working"] = "Bekerja",
    ["Already running"] = "Sudah berjalan", ["Loaded"] = "Dimuat", ["Deleted"] = "Dihapus",
    ["Stopped"] = "Berhenti", ["Unloaded"] = "Dimatikan", ["Connected"] = "Terhubung",
    ["Automation stopped"] = "Automation dihentikan", ["Predictors refreshed"] = "Prediksi di-refresh",
    ["Player list refreshed"] = "Daftar player di-refresh", ["ESP active"] = "ESP aktif",
    ["Server movement rules may override local settings"] = "Aturan gerakan server bisa menimpa setting lokal",
    ["Wait for your character to respawn"] = "Tunggu karakter respawn",
    ["Wait for character"] = "Tunggu karakter", ["Waiting for character"] = "Menunggu karakter",
    ["Route is blocked; waiting before trying again"] = "Rute terhalang; menunggu sebelum coba lagi",
    ["Target position unavailable"] = "Posisi target tidak tersedia",
    ["No field eggs are available"] = "Tidak ada telur di field",
    ["No eggs match your filters"] = "Tidak ada telur yang cocok dengan filter",
    ["Target egg disappeared"] = "Telur target hilang",
    ["Route cancelled or target not reached"] = "Rute dibatalkan atau target tidak tercapai",
    ["Route cancelled"] = "Rute dibatalkan",
    ["Egg delivery confirmed in your inventory"] = "Pengiriman telur terkonfirmasi di inventory",
    ["Dropping egg at the safe zone"] = "Menjatuhkan telur di safe zone",
    ["Egg dropped at the safe zone"] = "Telur dijatuhkan di safe zone",
    ["Returning to your plot"] = "Kembali ke plot",
    ["Egg delivery was not confirmed; retrying another egg"] = "Pengiriman telur belum terkonfirmasi; coba telur lain",
    ["Another route is active"] = "Rute lain sedang aktif",
    ["Waiting for the field to reset"] = "Menunggu field reset",
    ["Your plot has not loaded"] = "Plot belum dimuat",
    ["Your plot entrance is not loaded"] = "Pintu masuk plot belum dimuat",
    ["Your pen is not loaded"] = "Pen belum dimuat",
    ["Placement route cancelled or blocked"] = "Rute taruh dibatalkan atau terhalang",
    ["Placement cancelled"] = "Penempatan dibatalkan", ["Placement rejected"] = "Penempatan ditolak",
    ["Waiting for night"] = "Menunggu malam", ["Waiting for Auto Steal"] = "Menunggu Auto Curi",
    ["Waiting for an egg delivery"] = "Menunggu pengiriman telur",
    ["Hatching cancelled"] = "Penetasan dibatalkan", ["Hatch rejected"] = "Penetasan ditolak",
    ["Hatch has not finished"] = "Penetasan belum selesai",
    ["Choose an egg sell rule first"] = "Pilih aturan jual telur dulu",
    ["Choose a pet sell rule first"] = "Pilih aturan jual pet dulu",
    ["Best pets equipped"] = "Pet terbaik sudah di-equip",
    ["Fusion reward claimed"] = "Hadiah fusion diambil", ["Fusion in progress"] = "Fusion sedang berjalan",
    ["Waiting for three matching unequipped pets"] = "Menunggu tiga pet sama yang tidak di-equip",
    ["No placed egg matches the mutation filters"] = "Tidak ada telur terpasang yang cocok dengan filter mutasi",
    ["Buying a mutation token"] = "Membeli token mutasi",
    ["No selected mutation consumable in your bag"] = "Tidak ada consumable mutasi terpilih di tas",
    ["Upgrade limit reached"] = "Batas upgrade tercapai",
    ["Maximum treadmill level reached"] = "Level treadmill maksimum tercapai",
    ["Waiting for enough cash"] = "Menunggu cash cukup",
    ["Maximum pen level reached"] = "Level pen maksimum tercapai",
    ["Pen upgrade requested"] = "Upgrade pen diminta", ["No owned trail"] = "Tidak ada trail yang dimiliki",
    ["No pending offline earnings"] = "Tidak ada penghasilan offline yang menunggu",
    ["Offline earnings claimed"] = "Penghasilan offline diambil",
    ["Lab is unavailable"] = "Lab tidak tersedia", ["Lab is locked on this account"] = "Lab terkunci di akun ini",
    ["Waiting for a selected Lab banner"] = "Menunggu banner Lab terpilih",
    ["Lab reward claimed"] = "Hadiah Lab diambil", ["Rerolled the lab recipe"] = "Resep Lab di-reroll",
    ["Lab trade-in sent"] = "Trade-in Lab terkirim",
    ["Destination position unavailable"] = "Posisi tujuan tidak tersedia",
    ["Travel cancelled or destination not reached"] = "Perjalanan dibatalkan atau tujuan tidak tercapai",
    ["Destination reached"] = "Tujuan tercapai",
    ["Butterfly Bloom is not active"] = "Butterfly Bloom tidak aktif",
    ["Catching a butterfly"] = "Menangkap kupu-kupu", ["Waiting for butterflies"] = "Menunggu kupu-kupu",
    ["Waiting for Capture The Egg"] = "Menunggu Capture The Egg",
    ["Waiting for the event egg"] = "Menunggu telur event", ["Holding the event egg"] = "Memegang telur event",
    ["Taking the event egg"] = "Mengambil telur event",
    ["Chasing the event egg holder"] = "Mengejar pembawa telur event",
    ["Enchanted Tree is locked"] = "Enchanted Tree terkunci",
    ["Waiting for the Banjo sequence"] = "Menunggu urutan Banjo",
    ["Wisp is locked on this account"] = "Wisp terkunci di akun ini",
    ["No target in range"] = "Tidak ada target dalam jangkauan",
    ["Target has no root"] = "Target tidak punya root",
    ["A server hop is already pending"] = "Pindah server sudah menunggu",
    ["No unvisited server with a free slot was found"] = "Tidak ada server belum dikunjungi dengan slot kosong",
    ["Joining server"] = "Join server", ["No minigame event is active"] = "Tidak ada event minigame aktif",
    ["Egg dropped"] = "Telur dijatuhkan", ["Return route cancelled"] = "Rute kembali dibatalkan",
    ["At your plot"] = "Di plot kamu", ["Paused during egg automation"] = "Jeda selama automation telur",
    ["On the treadmill"] = "Di treadmill", ["Choose a favorite rule first"] = "Pilih aturan favorit dulu",
    ["Pick a mutation first"] = "Pilih mutasi dulu", ["Lab data unavailable"] = "Data Lab tidak tersedia",
    ["Lab locked"] = "Lab terkunci", ["Enter a valid JobId"] = "Masukkan JobId yang valid",
    ["Joining target server"] = "Join server target", ["Matching eggs remain"] = "Masih ada telur yang cocok",
    ["Enter a valid configuration name"] = "Masukkan nama konfigurasi yang valid",
    ["Executor configuration files unavailable"] = "File konfigurasi executor tidak tersedia",
    ["Waiting for egg delivery"] = "Menunggu pengiriman telur",
    ["Could not load game modules. Rejoin and execute Louis Hub again."] = "Module game gagal dimuat. Rejoin lalu execute Louis Hub lagi.",
    ["Steal An Egg loaded"] = "Steal An Egg dimuat",
    ["Event features are not included yet."] = "Fitur event belum dimasukkan.",
    ["Use the Language tab to switch English / Indonesia."] = "Pakai tab Bahasa untuk ganti English / Indonesia.",
    ["Version V2.0.0"] = "Versi V2.0.0", ["0 = off"] = "0 = mati",
}

local function translateID(text)
    if type(text) ~= "string" or text == "" then return nil end
    local translated = IndonesianText[text]
    if translated then return translated end

    local count, rest = text:match("^(%d+) eggs submitted for sale$")
    if count then return count .. " telur dikirim untuk dijual" end
    count = text:match("^(%d+) pets submitted for sale$")
    if count then return count .. " pet dikirim untuk dijual" end
    count = text:match("^(%d+) lab eggs submitted for sale$")
    if count then return count .. " telur Lab dikirim untuk dijual" end
    count = text:match("^(%d+) fuse group%(s%) ready$")
    if count then return count .. " grup fuse siap" end
    count = text:match("^(%d+) Wisp quests claimed$")
    if count then return count .. " quest Wisp diambil" end
    count = text:match("^Played (%d+) Banjo notes$")
    if count then return "Memainkan " .. count .. " nada Banjo" end

    local a, b, c, d = text:match("^Eggs: (%d+) | Ready: (%d+) | Growing: (%d+) | In Bag: (%d+)$")
    if a then
        return string.format("Telur: %s | Siap: %s | Tumbuh: %s | Di Tas: %s", a, b, c, d)
    end
    a, b, c, d = text:match("^(.+) | Pity: ([^/]+)/([^|]+) | Free rerolls: (.+)$")
    if a then
        return string.format("%s | Pity: %s/%s | Reroll gratis: %s", a, b, c, d)
    end
    a, b, c = text:match("^Found (%d+) egg%(s%) | (.+) | (.+)$")
    if a then return string.format("Ditemukan %s telur | %s | %s", a, b, c) end
    if text == "No matching egg on this server" then
        return "Tidak ada telur yang cocok di server ini"
    end
    if text == "No matching egg on this server (rare egg present)" then
        return "Tidak ada telur yang cocok di server ini (ada telur langka)"
    end
    a = text:match("^Hopping in ([%d%.]+)s$")
    if a then return "Pindah dalam " .. a .. " detik" end
    a = text:match("^Needs 50B Speed Power %(you have ([%d%.]+)B%)$")
    if a then return "Butuh 50B Speed Power (kamu punya " .. a .. "B)" end
    a, b = text:match("^Hit (.+) | ([%d%.]+) studs$")
    if a then return "Memukul " .. a .. " | " .. b .. " studs" end
    a = text:match("^Waiting for (.+)$")
    if a then return "Menunggu " .. (translateID(a) or a) end
    a = text:match("^Waiting to (.+)$")
    if a then return "Menunggu untuk " .. (translateID(a) or a) end
    a = text:match("^Travelling to (.+)$")
    if a then return "Menuju " .. a end
    a, b = text:match("^Applied (.+) to (.+)$")
    if a then return "Memakai " .. a .. " ke " .. b end
    a = text:match("^Equipped (.+)$")
    if a then return "Equip " .. a end
    a = text:match("^Upgrade requested: (.+)$")
    if a then return "Upgrade diminta: " .. a end
    a = text:match("^Fusion started: (.+)$")
    if a then return "Fusion dimulai: " .. a end
    a, b = text:match("^Need a (.+) egg$")
    if a then return "Butuh telur " .. a end
    a = text:match("^Saved (.+)$")
    if a then return "Tersimpan: " .. a end
    a = text:match("^Loaded (.+)$")
    if a then return "Dimuat: " .. a end
    a = text:match("^Deleted (.+)$")
    if a then return "Dihapus: " .. a end
    a = text:match("^Configuration not found: (.+)$")
    if a then return "Konfigurasi tidak ditemukan: " .. a end
    a = text:match("^Could not load (.+); rejoin and rerun$")
    if a then return "Gagal memuat " .. a .. "; rejoin lalu execute lagi" end
    a = text:match("^(.+): enter a non%-negative number$")
    if a then return (translateID(a) or a) .. ": masukkan angka tidak negatif" end
    a = text:match("^(.+): value is too large$")
    if a then return (translateID(a) or a) .. ": value terlalu besar" end
    a = text:match("^(.+) is unavailable$")
    if a then return a .. " tidak tersedia" end
    a = text:match("^(.+): waiting for the egg to land$")
    if a then return a .. ": menunggu telur mendarat" end
    a = text:match("^(.+): grabbing the minigame egg$")
    if a then return a .. ": mengambil telur minigame" end
    a = text:match("^(.+): moving to the minigame egg$")
    if a then return a .. ": menuju telur minigame" end

    -- Dashboard/status gabungan, misalnya "Steal: Off".
    if text:find("\n", 1, true) then
        local translatedLines = {}
        for line in (text .. "\n"):gmatch("(.-)\n") do
            table.insert(translatedLines, translateID(line) or line)
        end
        return table.concat(translatedLines, "\n")
    end
    a, b = text:match("^([^:]+): (.+)$")
    if a and (IndonesianText[a] or IndonesianText[b]) then
        return (translateID(a) or a) .. ": " .. (translateID(b) or b)
    end
    return nil
end

local function optionsID(values)
    local translated = {}
    for index, value in ipairs(values or {}) do
        translated[index] = translateID(tostring(value)) or tostring(value)
    end
    return translated
end

local ui = {
    Elements = {},
    ElementOrder = {},
    Tabs = {},
    Failures = {},
    Destroyed = false,
}

local function copyValue(value)
    if type(value) ~= "table" then return value end
    local copied = {}
    for key, item in pairs(value) do copied[key] = item end
    return copied
end

local function recordFailure(message)
    table.insert(ui.Failures, tostring(message))
    warn("[Louis Hub] " .. tostring(message))
end

local function hasFileSystem()
    return type(readfile) == "function" and type(writefile) == "function"
        and type(isfile) == "function" and type(isfolder) == "function"
        and type(makefolder) == "function" and type(listfiles) == "function"
        and type(delfile) == "function"
end

local function ensureFolder(path)
    if type(makefolder) ~= "function" or type(isfolder) ~= "function" then
        return false
    end
    local current = ""
    for part in tostring(path):gmatch("[^/]+") do
        current = current == "" and part or (current .. "/" .. part)
        if not isfolder(current) then
            local ok = pcall(makefolder, current)
            if not ok and not isfolder(current) then return false end
        end
    end
    return isfolder(path)
end

local function notify(title, content, notifyType, duration)
    if type(Library.Notify) ~= "function" then return end
    pcall(function()
        Library:Notify({
            Title = title,
            TitleID = translateID(title),
            Content = tostring(content or ""),
            ContentID = translateID(tostring(content or "")),
            Type = notifyType,
            Duration = duration or 4,
        })
    end)
end

local function restoreMenuIcon(window)
    local button = window and window.FloatingButton
    if not button then return end
    local function addBars(parent, width, height, gap)
        if not parent or parent:FindFirstChild("LouisHubMenuBars") then return end
        local holder = Instance.new("Frame")
        holder.Name = "LouisHubMenuBars"
        holder.BackgroundTransparency = 1
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.Position = UDim2.fromScale(0.5, 0.5)
        holder.Size = UDim2.fromOffset(width, height * 3 + gap * 2)
        holder.ZIndex = 20
        holder.Parent = parent
        for index = 0, 2 do
            local bar = Instance.new("Frame")
            bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            bar.BorderSizePixel = 0
            bar.Position = UDim2.fromOffset(0, index * (height + gap))
            bar.Size = UDim2.fromOffset(width, height)
            bar.ZIndex = 21
            bar.Parent = holder
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(1, 0)
            corner.Parent = bar
        end
    end
    pcall(function()
        for _, descendant in ipairs(button:GetDescendants()) do
            if descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
                descendant.Visible = false
            end
        end
        local target = button
        if button:IsA("GuiObject") then
            addBars(button, 26, 3, 8)
        else
            for _, descendant in ipairs(button:GetDescendants()) do
                if descendant:IsA("GuiButton") then
                    target = descendant
                    break
                end
            end
            addBars(target, 26, 3, 8)
        end
    end)
end

local windowOptions = {
    Name = "Louis Hub",
    Subtitle = "Steal An Egg",
    Theme = "Mac Dark",
    Material = "Glass",
    Columns = 2,
    Animation = "Flow",
    Gradient = true,
    Accent = Color3.fromRGB(120, 90, 255),
    ToggleKey = Enum.KeyCode.RightShift,
    AutoSave = true,
    ConfigFolder = configFolder,
    ExampleTabs = false,
    BuiltInTabs = {
        Dashboard = false,
        Playground = false,
        Community = false,
        Server = false,
        Universal = false,
        Language = true,
        Settings = true,
    },
}
-- Default Indonesia hanya untuk user baru. Pilihan bahasa yang sudah
-- tersimpan di settings.json tidak ditimpa.
if not (type(isfile) == "function" and isfile(configFolder .. "/settings.json")) then
    windowOptions.Language = "Indonesia"
end

local windowOk, Window = pcall(function()
    return Library:CreateWindow(windowOptions)
end)
if not windowOk or not Window then
    error("[Louis Hub] Failed to create LouisHub window: " .. tostring(Window), 0)
end
restoreMenuIcon(Window)

-- Ambil alih pending config LouisHub supaya automation tidak menyala
-- sendiri saat execute. Setting tetap bisa dimuat manual dari tab
-- Configuration atau profile di tab Settings bawaan LouisHub.
if type(Library._LoadAutoload) == "function" then
    pcall(Library._LoadAutoload, Library, {AutoLoadConfig = true})
end
if type(Library._pendingConfig) == "table" then
    for flag in pairs(Library._pendingConfig) do
        if type(flag) ~= "string" or flag:sub(1, 2) ~= "__" then
            Library._pendingConfig[flag] = nil
        end
    end
end

local function makeDummyController(options, initial)
    local controller = {
        CurrentValue = copyValue(initial),
        _value = copyValue(initial),
        _options = options,
        _item = {UserVisible = true},
    }
    function controller:GetValue() return copyValue(self._value) end
    function controller:Set(value, _, ignoreCallback)
        self._value = copyValue(value)
        self.CurrentValue = copyValue(value)
        if not ignoreCallback and options and type(options.Callback) == "function" then
            options.Callback(copyValue(value))
        end
    end
    function controller:SetVisible(visible)
        self._visible = visible == true
        self._item.UserVisible = self._visible
    end
    function controller:SetContent(content, contentID)
        self._content = content
        self._contentID = contentID
    end
    function controller:SetDescription(description, descriptionID)
        self._description = description
        self._descriptionID = descriptionID
    end
    function controller:Refresh(values)
        self._options = values
    end
    function controller:Destroy() self._destroyed = true end
    return controller
end

local function makeDummySection(name)
    local section = {Name = name, _dummy = true}
    local function make(kind)
        return function(_, options)
            options = options or {}
            local initial = options.Default
            if kind == "CreateParagraph" then initial = options.Content end
            return makeDummyController(options, initial)
        end
    end
    section.CreateToggle = make("CreateToggle")
    section.CreateSlider = make("CreateSlider")
    section.CreateDropdown = make("CreateDropdown")
    section.CreateMultiDropdown = make("CreateMultiDropdown")
    section.CreateInput = make("CreateInput")
    section.CreateButton = make("CreateButton")
    section.CreateButtonRow = make("CreateButtonRow")
    section.CreateParagraph = make("CreateParagraph")
    return section
end

local function createSection(tab, title, description)
    tab._sectionCount = (tab._sectionCount or 0) + 1
    local column = (tab._sectionCount % 2 == 1) and "Left" or "Right"
    local ok, section = pcall(function()
        return tab._louisTab:CreateSection({
            Name = title,
            NameID = translateID(title),
            Description = description,
            DescriptionID = translateID(description),
            Column = column,
        })
    end)
    if not ok or not section then
        recordFailure("section failed: " .. tostring(tab.Name) .. " / " .. tostring(title)
            .. " (" .. tostring(section) .. ")")
        local retryOk, retrySection = pcall(function()
            return tab._louisTab:CreateSection({
                Name = title,
                NameID = translateID(title),
            })
        end)
        if retryOk and retrySection then
            section = retrySection
        else
            recordFailure("section retry failed: " .. tostring(tab.Name) .. " / "
                .. tostring(title) .. " (" .. tostring(retrySection) .. ")")
            section = makeDummySection(title)
        end
    end
    tab._currentSection = section
    tab._currentSectionName = title
    return section
end

local function ensureSection(tab)
    if not tab._currentSection then
        createSection(tab, "General")
    end
    return tab._currentSection
end

local function wrapControl(controller, kind, flag, initial, callbackState)
    local control = {
        _controller = controller,
        _kind = kind,
        Flag = flag,
        _value = copyValue(initial),
    }
    if callbackState then callbackState.control = control end

    function control:GetValue()
        if controller and type(controller.GetValue) == "function" then
            local ok, value = pcall(function() return controller:GetValue() end)
            if ok then
                control._value = copyValue(value)
                return copyValue(value)
            end
        end
        if controller and controller.CurrentValue ~= nil then
            return copyValue(controller.CurrentValue)
        end
        return copyValue(control._value)
    end

    function control:Set(value, silent)
        control._value = copyValue(value)
        if controller and type(controller.Set) == "function" then
            controller:Set(copyValue(value), silent == true, silent == true)
        elseif not silent and callbackState and type(callbackState.callback) == "function" then
            callbackState.callback(copyValue(value))
        end
    end

    function control:Refresh(values)
        control._values = copyValue(values)
        if controller and type(controller.Refresh) == "function" then
            -- keepValue: pilihan sekarang dipertahankan walau daftar berubah.
            local ok = pcall(function() controller:Refresh(values, true) end)
            if not ok then pcall(function() controller:Refresh(values) end) end
        end
    end

    function control:SetStatus(text)
        text = tostring(text or "")
        control._value = text
        if controller and type(controller.SetContent) == "function" then
            pcall(function() controller:SetContent(text, translateID(text)) end)
        end
    end

    function control:SetTitle(text)
        text = tostring(text or "")
        local _, content = text:match("^([^:]+): (.+)$")
        control:SetStatus(content or text)
    end

    function control:SetVisible(visible)
        control.Visible = visible == true
        if controller and type(controller.SetVisible) == "function" then
            pcall(function() controller:SetVisible(control.Visible) end)
        end
        if controller and controller._item then
            controller._item.UserVisible = control.Visible
        end
    end

    function control:Destroy()
        if flag and ui.Elements[flag] == control then
            ui.Elements[flag] = nil
        end
        if controller and type(controller.Destroy) == "function" then
            pcall(function() controller:Destroy() end)
        end
    end

    setmetatable(control, {
        __index = function(_, field)
            if field == "Value" then return control:GetValue() end
            return nil
        end,
    })

    if flag then
        if not ui.Elements[flag] then
            table.insert(ui.ElementOrder, flag)
        end
        ui.Elements[flag] = control
    end
    return control
end

local function createControl(tab, kind, options)
    options = options or {}
    local section = ensureSection(tab)
    local method = ({
        Toggle = "CreateToggle",
        Slider = "CreateSlider",
        Dropdown = "CreateDropdown",
        MultiDropdown = "CreateMultiDropdown",
        Input = "CreateInput",
        Button = "CreateButton",
        ButtonRow = "CreateButtonRow",
        Paragraph = "CreateParagraph",
    })[kind]
    assert(method, "unknown LouisHub control: " .. tostring(kind))

    local initial = options.Default
    if kind == "Paragraph" then initial = options.Content end
    local callbackState = {callback = options.Callback, control = nil}
    if type(options.Callback) == "function" then
        local originalCallback = options.Callback
        options.Callback = function(value)
            if callbackState.control then
                callbackState.control._value = copyValue(value)
            end
            originalCallback(value)
        end
    end

    local ok, controller = pcall(function()
        return section[method](section, options)
    end)
    if not ok or not controller then
        recordFailure("element failed: " .. tostring(tab.Name) .. " / "
            .. tostring(tab._currentSectionName) .. " / " .. tostring(options.Name)
            .. " (" .. tostring(controller) .. ")")
        local retryOptions = {}
        for key, value in pairs(options) do retryOptions[key] = value end
        retryOptions.Description = nil
        retryOptions.DescriptionID = nil
        retryOptions.Tooltip = nil
        retryOptions.TooltipID = nil
        retryOptions.Icon = nil
        local retryOk, retryController = pcall(function()
            return section[method](section, retryOptions)
        end)
        if retryOk and retryController then
            controller = retryController
        else
            recordFailure("element retry failed: " .. tostring(tab.Name) .. " / "
                .. tostring(tab._currentSectionName) .. " / " .. tostring(options.Name)
                .. " (" .. tostring(retryController) .. ")")
            controller = makeDummyController(options, initial)
        end
    end

    if kind == "Dropdown" and initial == nil and controller
        and type(controller.Set) == "function" then
        pcall(function() controller:Set(nil, true, true) end)
    end
    return wrapControl(controller, kind, options.Flag, initial, callbackState)
end

local configManager = {}

function configManager:AllConfigs()
    if not hasFileSystem() then return {} end
    local ok, files = pcall(listfiles, namedConfigFolder)
    if not ok or type(files) ~= "table" then return {} end
    local names = {}
    for _, path in ipairs(files) do
        local name = tostring(path):match("([^/\\]+)%.json$")
        if name and name ~= "" then table.insert(names, name) end
    end
    table.sort(names)
    return names
end

function configManager:Save(name)
    assert(hasFileSystem(), "Executor configuration files unavailable")
    assert(ensureFolder(namedConfigFolder), "Executor configuration files unavailable")
    local values = {}
    for _, flag in ipairs(ui.ElementOrder) do
        local control = ui.Elements[flag]
        if control then
            local value = control:GetValue()
            if value ~= nil then values[flag] = value end
        end
    end
    local encoded = services.HttpService:JSONEncode({Version = 1, Values = values})
    writefile(namedConfigFolder .. "/" .. name .. ".json", encoded)
    return true
end

function configManager:Load(name)
    assert(hasFileSystem(), "Executor configuration files unavailable")
    local path = namedConfigFolder .. "/" .. name .. ".json"
    assert(isfile(path), "Configuration not found: " .. tostring(name))
    local decoded = services.HttpService:JSONDecode(readfile(path))
    assert(type(decoded) == "table" and type(decoded.Values) == "table",
        "Configuration not found: " .. tostring(name))
    local applied = 0
    -- Setting dulu, switch automation terakhir, supaya job yang
    -- dinyalakan membaca pilihan yang sudah dimuat.
    for pass = 1, 2 do
        for _, flag in ipairs(ui.ElementOrder) do
            local control = ui.Elements[flag]
            local value = decoded.Values[flag]
            local isJob = flag:sub(1, 8) == "Enabled."
            if control and value ~= nil and ((pass == 2) == isJob) then
                local ok = pcall(function() control:Set(copyValue(value)) end)
                if ok then applied = applied + 1 end
            end
        end
    end
    return true, applied
end

function configManager:Delete(name)
    assert(hasFileSystem(), "Executor configuration files unavailable")
    local path = namedConfigFolder .. "/" .. name .. ".json"
    assert(isfile(path), "Configuration not found: " .. tostring(name))
    delfile(path)
    if configManager:GetAutoload() == name then
        configManager:SetAutoload(nil)
    end
    return true
end

function configManager:GetAutoload()
    if not hasFileSystem() then return nil end
    local path = namedConfigFolder .. "/autoload.txt"
    if not isfile(path) then return nil end
    local ok, content = pcall(readfile, path)
    if not ok or type(content) ~= "string" then return nil end
    local name = content:match("^%s*(.-)%s*$")
    if name == "" or not isfile(namedConfigFolder .. "/" .. name .. ".json") then
        return nil
    end
    return name
end

function configManager:SetAutoload(name)
    assert(hasFileSystem(), "Executor configuration files unavailable")
    assert(ensureFolder(namedConfigFolder), "Executor configuration files unavailable")
    local path = namedConfigFolder .. "/autoload.txt"
    if name then
        writefile(path, name)
    elseif isfile(path) then
        delfile(path)
    end
    return true
end

local function clearFilter(window)
    window.SearchQuery = ""
    window.ActiveOnly = false
    if window.SearchBox and window.SearchBox.Text ~= "" then
        pcall(function() window.SearchBox.Text = "" end)
    end
    if window.RefreshActiveChip then
        pcall(window.RefreshActiveChip, true)
    end
end

local function rebalanceTab(tabData)
    local tab = tabData and tabData.Tab
    if not tab or tabData.IsBuiltIn then return end
    local heights = {0, 0}
    for _, section in ipairs(tab._sections or {}) do
        local children = section._visibleChildren or 0
        if section.Card and section.Card.Visible and not section.Full and children > 0 then
            local column = heights[1] <= heights[2] and 1 or 2
            section.ColumnIndex = column
            section.Column = column
            section.RequestedColumns = math.max(section.RequestedColumns or 2, 2)
            heights[column] = heights[column] + 36 + children * 44 + 16
        end
    end
end

local function countVisible(tabData)
    local tab = tabData and tabData.Tab
    if not tab then return 0, 0 end
    local query = string.lower(Window.SearchQuery or "")
    local sectionMatches = {}
    for _, section in ipairs(tab._sections or {}) do
        local aliases = string.lower(table.concat({
            tostring(section.Name or ""),
            tostring(section.NameID or ""),
            tostring(section.Description or ""),
            tostring(section.DescriptionID or ""),
        }, " "))
        sectionMatches[section] = query ~= "" and aliases:find(query, 1, true) ~= nil
    end
    local visible, total = 0, 0
    for _, item in ipairs(tab._elements or {}) do
        if not item.Destroyed and not item.IsSectionHeader then
            total = total + 1
            local matches = query == ""
                or (item.SearchText and item.SearchText:find(query, 1, true) ~= nil)
                or (item.Section and sectionMatches[item.Section])
            local activeOk = not Window.ActiveOnly
                or (item.Instance and item.Instance:GetAttribute("NovaActive") == true)
            if matches and activeOk and item.UserVisible ~= false then
                visible = visible + 1
            end
        end
    end
    return visible, total
end

local function forceTab(tabData)
    local tab = tabData and tabData.Tab
    if not tab or ui.Destroyed then return 0, 0 end
    local visible, total = 0, 0
    for _, section in ipairs(tab._sections or {}) do
        section._visibleChildren = 0
    end
    for _, item in ipairs(tab._elements or {}) do
        if not item.Destroyed and not item.IsSectionHeader then
            total = total + 1
            local show = item.UserVisible ~= false
            item._filterShow = show
            if item.Instance then
                pcall(function() item.Instance.Visible = show end)
            end
            if show then
                visible = visible + 1
                if item.Section then
                    item.Section._visibleChildren =
                        (item.Section._visibleChildren or 0) + 1
                end
            end
        end
    end
    for _, section in ipairs(tab._sections or {}) do
        if section.Card then
            pcall(function() section.Card.Visible = true end)
            if section.CountLabel then
                pcall(function()
                    section.CountLabel.Text = tostring(section._visibleChildren or 0)
                end)
            end
            if section.Body and not section._animating then
                pcall(function() section.Body.Visible = not section.Collapsed end)
            end
        end
    end
    rebalanceTab(tabData)
    if tab._LayoutSections then pcall(tab._LayoutSections, tab) end
    if tab._QueueLayout then pcall(tab._QueueLayout, tab) end
    if Window.CurrentTab == tabData then
        if tabData.Frame then
            pcall(function()
                tabData.Frame.Visible = true
                tabData.Frame.GroupTransparency = 0
                tabData.Frame.Position = UDim2.new(0, 8, 0, 54)
            end)
        end
        if tab.ScrollFrame then
            pcall(function()
                local canvas = tab.ScrollFrame.CanvasSize
                local view = tab.ScrollFrame.AbsoluteSize
                local pos = tab.ScrollFrame.CanvasPosition
                if pos.Y > math.max(0, canvas.Y.Offset - view.Y) then
                    tab.ScrollFrame.CanvasPosition = Vector2.zero
                end
            end)
        end
        if Window._contentMeta then
            local language = nil
            if type(Library.GetLanguage) == "function" then
                local ok, value = pcall(Library.GetLanguage, Library)
                if ok then language = value end
            end
            local suffix = language == "English" and "features" or "fitur"
            pcall(function()
                Window._contentMeta.Text =
                    string.format("%d / %d %s", visible, total, suffix)
            end)
        end
    end
    return visible, total
end

local function refreshUI()
    if ui.Destroyed then return false end
    clearFilter(Window)
    for _, tabData in ipairs(Window.Tabs or {}) do
        forceTab(tabData)
    end
    if Window._ApplyElementFilterNow then
        pcall(Window._ApplyElementFilterNow, Window)
    elseif Window.ApplyElementFilter then
        pcall(Window.ApplyElementFilter, Window)
    end
    if Window.CurrentTab then forceTab(Window.CurrentTab) end
    return true
end

local function selectTab(tab)
    if not tab or ui.Destroyed then return false end
    for _, tabData in ipairs(Window.Tabs or {}) do
        if tabData.Tab == tab._louisTab then
            if type(Window.SelectTab) == "function" then
                local ok = pcall(Window.SelectTab, Window, tabData)
                if ok then return true end
            end
            break
        end
    end
    if type(Window.SelectTabByName) == "function" then
        local ok = pcall(Window.SelectTabByName, Window, tab.Name)
        if ok then return true end
        ok = pcall(Window.SelectTabByName, Window, tab._louisTab)
        if ok then return true end
    end
    return false
end

if type(Window.SelectTab) == "function" and not Window._louisHubSelectWrapped then
    local originalSelectTab = Window.SelectTab
    Window._louisHubSelectWrapped = true
    Window.SelectTab = function(self, tabData, ...)
        if tabData and not tabData.IsBuiltIn then
            clearFilter(self)
        else
            local visible, total = countVisible(tabData)
            if total > 0 and visible == 0
                and ((self.SearchQuery or "") ~= "" or self.ActiveOnly) then
                clearFilter(self)
            end
        end
        local result = originalSelectTab(self, tabData, ...)
        if tabData and not tabData.IsBuiltIn then
            forceTab(tabData)
        end
        if type(task) == "table" and type(task.defer) == "function" then
            task.defer(function()
                if self.CurrentTab ~= tabData or ui.Destroyed then return end
                if tabData and not tabData.IsBuiltIn
                    and (self.SearchQuery or "") == "" and not self.ActiveOnly then
                    forceTab(tabData)
                else
                    rebalanceTab(tabData)
                    local tab = tabData and tabData.Tab
                    if tab and tab._QueueLayout then
                        pcall(tab._QueueLayout, tab)
                    end
                end
                if self._ApplyElementFilterNow then
                    pcall(self._ApplyElementFilterNow, self)
                end
                if tabData and not tabData.IsBuiltIn
                    and (self.SearchQuery or "") == "" and not self.ActiveOnly then
                    forceTab(tabData)
                end
            end)
        end
        if type(task) == "table" and type(task.delay) == "function" then
            task.delay(0.25, function()
                if self.CurrentTab == tabData and not ui.Destroyed
                    and tabData and not tabData.IsBuiltIn
                    and (self.SearchQuery or "") == "" and not self.ActiveOnly then
                    forceTab(tabData)
                    if self._ApplyElementFilterNow then
                        pcall(self._ApplyElementFilterNow, self)
                    end
                    forceTab(tabData)
                end
            end)
        end
        return result
    end
end

local function destroyUI()
    if ui.Destroyed then return end
    if type(Library.Destroy) == "function" then
        Library:Destroy()
    else
        ui.Destroyed = true
        runtime:Destroy()
    end
end

-- Tombol Destroy UI di tab Settings bawaan LouisHub memanggil
-- Library:Destroy langsung; bungkus supaya runtime script ikut bersih.
local originalLibraryDestroy = Library.Destroy
if type(originalLibraryDestroy) == "function"
    and not Library._louisHubStealDestroyWrapped then
    Library._louisHubStealDestroyWrapped = true
    Library.Destroy = function(self, ...)
        if ui.Destroyed then return end
        ui.Destroyed = true
        local result = originalLibraryDestroy(self, ...)
        runtime:Destroy()
        return result
    end
end
runtime:AddCleanup(function()
    if not ui.Destroyed then pcall(destroyUI) end
end)

local MainGroup
local groupOk, groupResult = pcall(function()
    return Window:TabGroup({
        Name = "Steal An Egg",
        NameID = "Steal An Egg",
        Icon = "game",
    })
end)
if groupOk and groupResult then
    MainGroup = groupResult
else
    recordFailure("tab group failed: " .. tostring(groupResult))
    MainGroup = {
        Tab = function(_, options)
            return Window:CreateTab(options.Name, options.Icon, {NameID = options.NameID})
        end,
    }
end

local function makeTab(name, icon)
    local ok, louisTab = pcall(function()
        return MainGroup:Tab({
            Name = name,
            NameID = translateID(name),
            Icon = icon,
        })
    end)
    if not ok or not louisTab then
        recordFailure("tab failed: " .. name .. " (" .. tostring(louisTab) .. ")")
        local retryOk, retryTab = pcall(function()
            return Window:CreateTab(name, icon, {NameID = translateID(name)})
        end)
        if retryOk and retryTab then
            louisTab = retryTab
        else
            recordFailure("tab retry failed: " .. name .. " (" .. tostring(retryTab) .. ")")
            louisTab = {
                _elements = {},
                _sections = {},
                CreateSection = function(_, options)
                    return makeDummySection(options and options.Name or name)
                end,
            }
        end
    end
    local tab = {
        Name = name,
        NameID = translateID(name),
        _louisTab = louisTab,
        _sectionCount = 0,
        _currentSection = nil,
        _currentSectionName = nil,
    }
    ui.Tabs[name] = tab
    return tab
end

local tabs = {
    farm = makeTab("Farm", "game"),
    automation = makeTab("Automation", "bolt"),
    inventory = makeTab("Inventory", "folder"),
    events = makeTab("Events (Coming Soon)", "sparkles"),
    minigames = makeTab("Minigames", "game"),
    esp = makeTab("ESP", "eye"),
    character = makeTab("Character", "player"),
    combat = makeTab("Combat", "combat"),
    server = makeTab("Servers", "server"),
    misc = makeTab("Misc", "settings"),
    config = makeTab("Configuration", "config"),
    info = makeTab("About", "info"),
}

local utils = {
    player = services.Players.LocalPlayer,
    identity = type(getthreadidentity) == "function" and getthreadidentity() or 8,
    modules = {},
    jobs = {},
    controls = {},
    status = {},
    selection = {Cooldowns = {}},
    markers = {},
    originals = setmetatable({}, {__mode = "k"}),
    route = 0,
    pipeline = {Keys = {Steal = true, Place = true, Hatch = true}, Requests = {}, Next = {}, PendingHatches = {}, Owner = nil, Generation = 0},
    navigation = {Zones = setmetatable({}, {__mode = "k"}), Folder = nil, Speed = nil, Restarts = 0},
    started = os.clock(),
    settings = {
        eggs = {Priority = "Closest", Rarities = {}, Areas = {}, Mutations = {}, Species = {}, Specific = {}, TargetAreas = {}, MinRarity = "Any", MinWeight = 0, MinValue = 0, SafeZone = false, AntiGuard = true, NightWait = true, Index = false, Lab = false},
        travel = {Mode = "Tween", Speed = 120},
        place = {Mode = "Always", Order = "Highest Value", Rarities = {}, Mutations = {}, Specific = {}, MinWeight = 0, MinValue = 0, Spacing = 6},
        hatch = {Delay = 1},
        treadmill = {MaxLevel = 100},
        pets = {Interval = 5},
        sell = {
            Pets = {Rule = "Rarity And Value", MaxRarity = "Epic", Value = 0, KeepMutated = true, Blacklist = {}, Unequip = false},
            Eggs = {Rule = "Rarity And Value", MaxRarity = "Epic", Value = 0, KeepMutated = true, Blacklist = {}, ProtectHalloween = true},
            Lab = {Rule = "Rarity And Value", MaxRarity = "Off", Value = 0, KeepMutated = true, KeepPets = {}},
            KeepBest = 1
        },
        fuse = {MaxRarity = "Epic", Species = {}, SkipMutated = true, EjectIncomplete = false, Priority = "Best Rarity"},
        favorite = {Rule = "Match All", MinRarity = "Off", Mutations = {}, Value = 0, Always = {}},
        mutation = {Targets = {}, Mutations = {}, MinRarity = "Any", MinValue = 0, Priority = "Highest Value", BuyNitro = false},
        lab = {Reroll = false, Banners = {}},
        butterfly = {Priority = "Rarest", Species = {}, Speed = 320, TradeUp = false, Essence = false},
        capture = {Auto = false, Take = true, Height = 45, KeepAway = 45},
        trails = {Selected = {}},
        visuals = {Eggs = false, OwnBase = true, OtherBase = false, Guards = false, Players = false, Distance = 1000, MinRarity = "Any", MinValue = 0, Info = {}, Size = 75, Highlight = true, Rarities = {}, Mutations = {}},
        player = {Speed = 18, JumpPower = 50, SpeedEnabled = false, JumpEnabled = false, AntiRagdoll = false, AntiVoid = false, AntiTrap = false, InfiniteJump = false, InstantPrompts = false, Invisibility = false},
        combat = {Mode = "Off", Target = "", Speed = 400, MaxSpeed = 750, Lead = -275, Sweep = 60},
        server = {Mode = "Least Players", Delay = 5, Target = "", Visited = {[game.JobId] = true}, AutoRejoin = false},
        hop = {Mode = "Steal Then Hop", Rare = "Cosmic", Sync = true, MinRarity = "Any", Areas = {}, Specific = {}, Rarities = {}, MinValue = 0, Delay = 5},
        performance = {FpsCap = 240, Disable3D = false, Background = "White", Optimizer = false, AntiAfk = false, HideGameUi = false}
    }
}

function utils.identityReset()
    if type(setthreadidentity) == "function" then setthreadidentity(utils.identity) end
end

function utils.call(callback, ...)
    local result = table.pack(pcall(callback, ...))
    utils.identityReset()
    if not result[1] then error(tostring(result[2]), 0) end
    return table.unpack(result, 2, result.n)
end

function utils.safeRequire(path)
    local success, result = pcall(require, path)
    utils.identityReset()
    if success and type(result) == "table" then return result end
end

function utils.load(name, module)
    local success, result = pcall(require, module)
    utils.identityReset()
    if success then utils.modules[name] = result end
    return success
end


function utils.message(key, message)
    utils.status[key] = tostring(message or "")
    local control = utils.controls[key]
    if control and control.SetStatus then
        pcall(function() control:SetStatus(utils.status[key]) end)
    end
end

function utils.label(tab, key, text)
    local height = 56
    if key == "Dashboard" then
        height = 112
    elseif key == "Movement" then
        height = 72
    end
    local control = createControl(tab, "Paragraph", {
        Name = key,
        NameID = translateID(key),
        Content = tostring(text or "Idle"),
        ContentID = translateID(tostring(text or "Idle")),
        Height = height,
    })
    utils.controls[key] = control
    utils.status[key] = tostring(text or "Idle")
    return control
end

function utils.section(tab, text, description)
    return createSection(tab, text, description)
end

function utils.job(tab, text, key, interval, callback, onStop)
    local job = {Enabled = false, Busy = false, Thread = nil, Generation = 0}
    utils.jobs[key] = job
    local control = createControl(tab, "Toggle", {
        Name = text,
        NameID = translateID(text),
        Default = false,
        Flag = "Enabled." .. key,
        Callback = function(enabled)
            enabled = enabled == true
            job.Enabled = enabled
            job.Generation = job.Generation + 1
            local generation = job.Generation
            if not enabled then
                if job.Thread and coroutine.status(job.Thread) ~= "dead" then
                    pcall(task.cancel, job.Thread)
                    runtime.Threads[job.Thread] = nil
                end
                job.Thread = nil
                job.Busy = false
                if onStop then pcall(onStop) end
                if utils.pipeline.Owner == key then utils.cancelPipeline() end
                utils.message(key, "Off")
                return
            end
            utils.message(key, "Starting")
            job.Thread = runtime:Spawn(function()
                while runtime.Alive and job.Enabled and job.Generation == generation do
                    if not job.Busy then
                        job.Busy = true
                        utils.message(key, "Working")
                        local success, result = pcall(callback)
                        utils.identityReset()
                        job.Busy = false
                        if job.Enabled and job.Generation == generation then
                            utils.message(key, success and tostring(result or "Working") or tostring(result))
                        end
                    end
                    local delay = type(interval) == "function" and interval() or interval
                    task.wait(math.max(0.1, tonumber(delay) or 1))
                end
            end)
        end,
    })
    utils.controls[key .. "Switch"] = control
    return control
end

function utils.action(tab, text, key, callback)
    return createControl(tab, "Button", {
        Name = text,
        NameID = translateID(text),
        Callback = function()
            if utils.jobs[key] and utils.jobs[key].Busy then
                utils.message(key, "Already running")
                return
            end
            if utils.jobs[key] then utils.jobs[key].Busy = true end
            utils.message(key, "Working")
            runtime:Spawn(function()
                local success, result = pcall(callback)
                utils.identityReset()
                if utils.jobs[key] then utils.jobs[key].Busy = false end
                utils.message(key, success and tostring(result or "Working") or tostring(result))
                notify(text, tostring(result or (success and "Working" or "Error")),
                    success and "Success" or "Error", 4)
            end)
        end,
    })
end

function utils.toggleControl(tab, text, default, flag, callback)
    return createControl(tab, "Toggle", {
        Name = text,
        NameID = translateID(text),
        Default = default == true,
        Flag = flag,
        Callback = function(enabled)
            callback(enabled == true)
        end,
    })
end

function utils.toggle(tab, text, settings, key, flag)
    return utils.toggleControl(tab, text, settings[key] == true, flag, function(enabled)
        settings[key] = enabled
    end)
end

function utils.sliderControl(tab, text, minimum, maximum, step, default, flag, callback)
    return createControl(tab, "Slider", {
        Name = text,
        NameID = translateID(text),
        Min = minimum,
        Max = maximum,
        Increment = step,
        Default = default,
        Flag = flag,
        Callback = function(value)
            value = tonumber(value)
            if value then callback(value) end
        end,
    })
end

function utils.slider(tab, text, settings, key, minimum, maximum, step, flag)
    return utils.sliderControl(tab, text, minimum, maximum, step, settings[key], flag,
        function(value) settings[key] = value end)
end

local function cleanValues(values)
    local cleaned, seen = {}, {}
    for _, value in ipairs(type(values) == "table" and values or {}) do
        if type(value) == "string" or type(value) == "number" then
            local text = tostring(value)
            if not seen[text] then
                seen[text] = true
                table.insert(cleaned, text)
            end
        end
    end
    if #cleaned == 0 then cleaned = {"None"} end
    return cleaned
end

function utils.dropdownControl(tab, text, values, default, flag, callback)
    values = cleanValues(values)
    if default ~= nil then
        default = tostring(default)
        if not table.find(values, default) then default = nil end
    end
    return createControl(tab, "Dropdown", {
        Name = text,
        NameID = translateID(text),
        Options = values,
        OptionsID = optionsID(values),
        Default = default,
        Flag = flag,
        Searchable = #values > 8,
        Callback = function(value)
            if type(value) ~= "string" and type(value) ~= "number" then return end
            value = tostring(value)
            if table.find(values, value) then callback(value) end
        end,
    })
end

function utils.dropdown(tab, text, settings, key, values, flag, mapper)
    return utils.dropdownControl(tab, text, values, settings[key], flag, function(value)
        settings[key] = mapper and mapper(value) or value
    end)
end

function utils.inputControl(tab, text, placeholder, default, flag, callback)
    return createControl(tab, "Input", {
        Name = text,
        NameID = translateID(text),
        Placeholder = placeholder,
        PlaceholderID = translateID(placeholder),
        Default = default ~= nil and tostring(default) or "",
        Flag = flag,
        Live = true,
        Callback = function(value)
            callback(tostring(value or ""))
        end,
    })
end

function utils.number(tab, text, settings, key, flag)
    return utils.inputControl(tab, text, "0 = off", settings[key], flag, function(value)
        local raw = value:match("^%s*(.-)%s*$")
        if raw == "" then
            settings[key] = 0
            return
        end
        local suffix = raw:sub(-1):lower()
        local multiplier = suffix == "k" and 1000 or suffix == "m" and 1000000
            or suffix == "b" and 1000000000 or suffix == "t" and 1000000000000 or 1
        if multiplier > 1 then raw = raw:sub(1, -2) end
        local number = tonumber(raw)
        if not number or number < 0 or number ~= number then
            utils.message("Input", text .. ": enter a non-negative number")
            return
        end
        local result = number * multiplier
        if result == math.huge then
            utils.message("Input", text .. ": value is too large")
            return
        end
        settings[key] = result
    end)
end

function utils.textSet(tab, text, settings, key, flag)
    local selected = {}
    for name, enabled in pairs(settings[key] or {}) do
        if enabled then table.insert(selected, name) end
    end
    table.sort(selected)
    return utils.inputControl(tab, text, text, table.concat(selected, ", "), flag,
        function(value)
            table.clear(settings[key])
            for item in value:gmatch("[^,]+") do
                local name = item:match("^%s*(.-)%s*$")
                if name ~= "" then
                    settings[key][utils.normalizeCategory(name)] = true
                end
            end
        end)
end

function utils.normalizeCategory(name)
    local exact = utils.options and utils.options.CategoryByLower
        and utils.options.CategoryByLower[tostring(name):lower()]
    return exact or tostring(name)
end

function utils.multi(tab, text, settings, key, values, flag)
    values = cleanValues(values)
    local selected = {}
    for name, enabled in pairs(settings[key] or {}) do
        if enabled and table.find(values, tostring(name)) then
            table.insert(selected, tostring(name))
        end
    end
    table.sort(selected)
    return createControl(tab, "MultiDropdown", {
        Name = text,
        NameID = translateID(text),
        Options = values,
        OptionsID = optionsID(values),
        Default = selected,
        Flag = flag,
        Searchable = #values > 8,
        Callback = function(value)
            if type(value) ~= "table" then return end
            table.clear(settings[key])
            for _, name in pairs(value) do
                if type(name) == "string" and table.find(values, name) then
                    settings[key][name] = true
                end
            end
        end,
    })
end

function utils.keys(tableValue)
    local keys = {}
    for key in pairs(tableValue) do table.insert(keys, key) end
    table.sort(keys)
    return keys
end

function utils.matches(selection, value)
    return next(selection) == nil or selection[value] == true
end

function utils.mutated(selection, row)
    if next(selection) == nil then return true end
    local mutations = row.Mutations
    local values = {}
    if type(mutations) == "table" then
        for name, enabled in pairs(mutations) do
            if type(name) == "string" and enabled ~= false then table.insert(values, name)
            elseif type(enabled) == "string" then table.insert(values, enabled) end
        end
    elseif type(mutations) == "string" then
        for name in mutations:gmatch("[^,]+") do table.insert(values, name:match("^%s*(.-)%s*$")) end
    end
    if row.BaseMutation and selection[row.BaseMutation] then return true end
    for _, name in ipairs(values) do if selection[name] then return true end end
    return selection.Normal == true and (not row.BaseMutation or row.BaseMutation == "Normal") and #values == 0
end

function utils.character()
    local character = utils.player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if humanoid and root and humanoid.Health > 0 then return character, humanoid, root end
end

function utils.net(path, ...)
    local packages = services.ReplicatedStorage:FindFirstChild("Packages")
    local networking = packages and packages:FindFirstChild("Networking")
    local remote = networking and networking:FindFirstChild(path)
    assert(remote, path .. " is unavailable")
    if remote:IsA("RemoteFunction") then
        local response = table.pack(utils.call(function(...) return remote:InvokeServer(...) end, ...))
        if response[1] == false then error(tostring(response[2] or "Request rejected"), 0) end
        return table.unpack(response, 1, response.n)
    end
    remote:FireServer(...)
    return true
end

function utils.remote(group, name, ...)
    local remote = utils.modules.remotes and utils.modules.remotes[group] and utils.modules.remotes[group][name]
    if not remote then
        local packages = services.ReplicatedStorage:FindFirstChild("Packages")
        local networking = packages and packages:FindFirstChild("Networking")
        remote = networking and (networking:FindFirstChild("RF/" .. group .. "/" .. name) or networking:FindFirstChild("RE/" .. group .. "/" .. name))
    end
    assert(remote, group .. "." .. name .. " is unavailable")
    if remote:IsA("RemoteFunction") then
        local response = table.pack(utils.call(function(...) return remote:InvokeServer(...) end, ...))
        if response[1] == false then error(tostring(response[2] or "Request rejected"), 0) end
        return table.unpack(response, 1, response.n)
    end
    remote:FireServer(...)
    return true
end

function utils.save()
    return utils.modules.save and utils.call(utils.modules.save.Peek) or {}
end

function utils.plot()
    local slot = utils.call(utils.modules.plots.ResolveLocalSlot)
    local folder = services.Workspace:FindFirstChild("Plots")
    return slot and folder and folder:FindFirstChild(tostring(slot))
end

function utils.stop()
    utils.route += 1
    utils.moving = false
    if utils.navigation.Humanoid and utils.navigation.Speed then
        pcall(function() utils.navigation.Humanoid.WalkSpeed = utils.navigation.Speed end)
    end
    if utils.navigation.Humanoid and utils.navigation.Jump then
        pcall(function()
            utils.navigation.Humanoid.JumpPower = utils.navigation.Jump.Power
            utils.navigation.Humanoid.UseJumpPower = utils.navigation.Jump.Enabled
        end)
    end
    utils.navigation.Humanoid = nil
    utils.navigation.Speed = nil
    utils.navigation.Jump = nil
    if utils.navigation.InputEnabled and utils.navigation.Controls then pcall(function() utils.navigation.Controls:Enable() end) end
    utils.navigation.InputEnabled = nil
    if utils.navigation.Connection then utils.navigation.Connection:Disconnect(); utils.navigation.Connection = nil end
    if utils.navigation.Path then utils.navigation.Path:Destroy(); utils.navigation.Path = nil end
    if utils.tween then utils.tween:Cancel(); utils.tween = nil end
    local _, humanoid, root = utils.character()
    if humanoid and root then humanoid:MoveTo(root.Position) end
end

function utils.cancelPipeline()
    utils.pipeline.Generation += 1
    utils.stop()
    if utils.pipeline.Thread and coroutine.status(utils.pipeline.Thread) ~= "dead" then
        pcall(task.cancel, utils.pipeline.Thread)
        runtime.Threads[utils.pipeline.Thread] = nil
    end
    if utils.pipeline.Owner and utils.jobs[utils.pipeline.Owner] then utils.jobs[utils.pipeline.Owner].Busy = false end
    utils.pipeline.Thread = nil
    utils.pipeline.Owner = nil
    utils.featureOwner = nil
end

function utils.pendingWork()
    local work = {Place = 0, Hatch = 0}
    for uid, row in pairs(utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)) do
        if utils.pipeline.PendingHatches[uid] or (row.Placement and utils.call(utils.modules.eggs.IsReadyToHatch, uid)) then work.Hatch += 1 end
        if not row.Placement then
            local info = utils.eggInfo(uid, row)
            if info and utils.matches(utils.settings.place.Rarities, info.Rarity)
                and utils.mutated(utils.settings.place.Mutations, row)
                and info.Weight >= utils.settings.place.MinWeight
                and (utils.settings.place.MinValue <= 0 or info.Income >= utils.settings.place.MinValue) then work.Place += 1 end
        end
    end
    return work
end

function utils.nextPipelineJob()
    if utils.pipeline.Owner or utils.moving then return end
    for _, key in ipairs({"Hatch", "Place", "Steal"}) do
        if utils.pipeline.Requests[key] then return key, utils.pipeline.Requests[key] end
    end
    if not (utils.jobs.Steal.Enabled or utils.jobs.Place.Enabled or utils.jobs.Hatch.Enabled) then return end
    if utils.call(utils.modules.eggs.ReadCarryState).IsCarrying then return "Steal", utils.jobs.Steal.Callback end
    local work = utils.pendingWork()
    for _, key in ipairs({"Hatch", "Place"}) do
        if utils.jobs[key].Enabled and work[key] > 0 then
            if os.clock() >= (utils.pipeline.Next[key] or 0) then return key, utils.jobs[key].Callback end
            return
        end
    end
    if utils.jobs.Steal.Enabled and os.clock() >= (utils.pipeline.Next.Steal or 0) then return "Steal", utils.jobs.Steal.Callback end
end

function utils.pipelineStep()
    local key, callback = utils.nextPipelineJob()
    if not key then return end
    utils.pipeline.Requests[key] = nil
    utils.pipeline.Owner = key
    utils.jobs[key].Busy = true
    utils.featureOwner = key
    local generation = utils.pipeline.Generation
    utils.pipeline.Thread = runtime:Spawn(function()
        local success, result = pcall(callback)
        utils.identityReset()
        if utils.pipeline.Generation ~= generation then return end
        if utils.featureOwner == key then utils.featureOwner = nil end
        utils.jobs[key].Busy = false
        utils.pipeline.Owner = nil
        utils.pipeline.Thread = nil
        utils.pipeline.Next[key] = os.clock() + (success and 0.5 or 3)
        if result ~= nil then utils.message(key, tostring(result)) end
    end)
end

function utils.avoid(instance)
    if not instance or not instance.Parent then return end
    if not instance:IsA("Model") and not instance:IsA("BasePart") then return end
    local frame, size
    if instance:IsA("Model") then frame, size = instance:GetBoundingBox()
    else frame, size = instance.CFrame, instance.Size end
    local zone = utils.navigation.Zones[instance]
    if not zone or not zone.Parent then
        zone = Instance.new("Part")
        zone.Name = "Avoid"
        zone.Anchored = true
        zone.CanCollide = false
        zone.CanTouch = false
        zone.CanQuery = false
        zone.Transparency = 1
        local modifier = Instance.new("PathfindingModifier")
        modifier.Label = "Avoid"
        modifier.Parent = zone
        zone.Parent = utils.navigation.Folder
        utils.navigation.Zones[instance] = zone
    end
    zone.Size = Vector3.new(size.X + 3, math.max(14, size.Y + 4), size.Z + 3)
    zone.CFrame = frame
end

function utils.refreshAvoidance()
    if not utils.navigation.Folder then
        utils.navigation.Folder = Instance.new("Folder")
        utils.navigation.Folder.Name = "ClientNav"
        utils.navigation.Folder.Parent = services.Workspace
    end
    for source, zone in pairs(utils.navigation.Zones) do
        if not source.Parent then zone:Destroy(); utils.navigation.Zones[source] = nil end
    end
    local plots = services.Workspace:FindFirstChild("Plots")
    for _, plot in ipairs(plots and plots:GetChildren() or {}) do
        for _, name in ipairs({"TreadmillBottom", "TreadmillUpgrade", "PlotUpgrade"}) do utils.avoid(plot:FindFirstChild(name)) end
    end
    local renders = services.Workspace:FindFirstChild("__ClientTreadmillRenders")
    for _, model in ipairs(renders and renders:GetChildren() or {}) do utils.avoid(model) end
    local stands = services.Workspace:FindFirstChild("Stands")
    local models = stands and stands:FindFirstChild("Models")
    for _, model in ipairs(models and models:GetChildren() or {}) do utils.avoid(model) end
end

function utils.segmentAvoided(from, destination)
    for _, zone in pairs(utils.navigation.Zones) do
        if zone.Parent then
            local origin = zone.CFrame:PointToObjectSpace(from)
            local delta = zone.CFrame:VectorToObjectSpace(destination - from)
            local half = zone.Size / 2
            local ending = origin + delta
            if math.abs(origin.X) <= half.X and math.abs(origin.Y) <= half.Y and math.abs(origin.Z) <= half.Z
                and (math.abs(ending.X) > half.X or math.abs(ending.Y) > half.Y or math.abs(ending.Z) > half.Z) then continue end
            local entry, exit = 0, 1
            for _, axis in ipairs({"X", "Y", "Z"}) do
                if math.abs(delta[axis]) < 0.0001 then
                    if math.abs(origin[axis]) > half[axis] then entry = 2; break end
                else
                    local a, b = (-half[axis] - origin[axis]) / delta[axis], (half[axis] - origin[axis]) / delta[axis]
                    entry, exit = math.max(entry, math.min(a, b)), math.min(exit, math.max(a, b))
                    if entry > exit then break end
                end
            end
            if entry <= exit and exit >= 0 and entry <= 1 then return true end
        end
    end
    return false
end

function utils.detour(from, destination, route, height, params)
    if Vector3.new(destination.X - from.X, 0, destination.Z - from.Z).Magnitude > 180 then return end
    local overlap = OverlapParams.new()
    overlap.FilterType = params.FilterType
    overlap.FilterDescendantsInstances = params.FilterDescendantsInstances
    overlap.RespectCanCollide = true
    local samples = {}
    local function sample(x, z)
        local key = x .. ":" .. z
        if samples[key] ~= nil then return samples[key] end
        local point = from + Vector3.new(x * 4, 0, z * 4)
        local hit = services.Workspace:Raycast(point + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), params)
        if not hit then samples[key] = false; return false end
        point = Vector3.new(point.X, hit.Position.Y + height, point.Z)
        if utils.segmentAvoided(point, point + Vector3.new(0, 0.1, 0))
            or #services.Workspace:GetPartBoundsInBox(CFrame.new(point), Vector3.new(2, 3.5, 2), overlap) > 0 then
            samples[key] = false
            return false
        end
        samples[key] = point
        return point
    end
    local function clear(a, b)
        return math.abs(a.Y - b.Y) <= 3 and not utils.segmentAvoided(a, b)
            and not services.Workspace:Blockcast(CFrame.new(a), Vector3.new(2, 3.5, 2), b - a, params)
    end
    local open = {{Key = "0:0", X = 0, Z = 0, Point = from, Cost = 0, Score = (destination - from).Magnitude}}
    local best = {["0:0"] = 0}
    local closed = {}
    for iteration = 1, 3500 do
        if not runtime.Alive or utils.route ~= route or #open == 0 then return end
        local lowest = 1
        for index = 2, #open do if open[index].Score < open[lowest].Score then lowest = index end end
        local current = table.remove(open, lowest)
        if closed[current.Key] then continue end
        closed[current.Key] = true
        if (destination - current.Point).Magnitude <= 6 and clear(current.Point, destination) then
            local points = {destination}
            while current.Parent do table.insert(points, 1, current.Point); current = current.Parent end
            return points
        end
        for _, offset in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {-1, -1}, {1, -1}, {-1, 1}}) do
            local x, z = current.X + offset[1], current.Z + offset[2]
            if math.abs(x) > 60 or math.abs(z) > 60 then continue end
            local key = x .. ":" .. z
            if closed[key] then continue end
            local point = sample(x, z)
            if point and clear(current.Point, point) then
                local cost = current.Cost + (point - current.Point).Magnitude
                if cost < (best[key] or math.huge) then
                    best[key] = cost
                    table.insert(open, {Key = key, X = x, Z = z, Point = point, Parent = current, Cost = cost, Score = cost + (destination - point).Magnitude})
                end
            end
        end
        if iteration % 50 == 0 then task.wait() end
    end
end

function utils.safeWaypoints(waypoints, from, route, height, params)
    for _ = 1, 8 do
        local previous = from
        local unsafe
        for index, waypoint in ipairs(waypoints) do
            local point = waypoint.Position + Vector3.new(0, height, 0)
            if utils.segmentAvoided(previous, point) then unsafe = index; break end
            previous = point
        end
        if not unsafe then return waypoints end
        local exit = unsafe
        while exit <= #waypoints do
            local point = waypoints[exit].Position + Vector3.new(0, height, 0)
            if not utils.segmentAvoided(point, point + Vector3.new(0, 0.1, 0)) then break end
            exit += 1
        end
        if exit > #waypoints then return end
        local points = utils.detour(previous, waypoints[exit].Position + Vector3.new(0, height, 0), route, height, params)
        if not points then return end
        local replacement = {}
        for index = 1, unsafe - 1 do table.insert(replacement, waypoints[index]) end
        for _, point in ipairs(points) do table.insert(replacement, {Position = point - Vector3.new(0, height, 0), Action = Enum.PathWaypointAction.Walk}) end
        for index = exit + 1, #waypoints do table.insert(replacement, waypoints[index]) end
        waypoints = replacement
    end
end

function utils.path(point, route)
    local character, humanoid, root = utils.character()
    assert(root, "Wait for your character to respawn")
    utils.refreshAvoidance()
    utils.navigation.Target = point
    local height = humanoid.HipHeight + root.Size.Y / 2
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character, utils.navigation.Folder, utils.visualFolder}
    params.RespectCanCollide = true
    for attempt = 1, 4 do
        if not runtime.Alive or utils.route ~= route then return false end
        local path = services.PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = attempt > 1, WaypointSpacing = 3, Costs = {Avoid = math.huge}})
        local computed = pcall(function() path:ComputeAsync(root.Position, point) end)
        local retry = not computed or path.Status ~= Enum.PathStatus.Success
        utils.navigation.Reason = retry and "No path" or nil
        if not retry then
            local waypoints = utils.safeWaypoints(path:GetWaypoints(), root.Position, route, height, params)
            if not waypoints then
                retry = true
                utils.navigation.Reason = "No safe detour"
            else
                local smooth, previous, index = {}, root.Position, 1
                while index <= #waypoints do
                    local selected = index
                    for nextIndex = index + 1, math.min(index + 20, #waypoints) do
                        if waypoints[nextIndex - 1].Action == Enum.PathWaypointAction.Jump or waypoints[nextIndex].Action == Enum.PathWaypointAction.Jump then break end
                        local target = waypoints[nextIndex].Position + Vector3.new(0, height, 0)
                        if math.abs(target.Y - previous.Y) > 3 or utils.segmentAvoided(previous, target)
                            or services.Workspace:Blockcast(CFrame.new(previous), Vector3.new(2, 3.5, 2), target - previous, params) then break end
                        selected = nextIndex
                    end
                    table.insert(smooth, waypoints[selected])
                    previous = waypoints[selected].Position + Vector3.new(0, height, 0)
                    index = selected + 1
                end
                waypoints = smooth
            end
            local index, blocked = 1, false
            local connection = path.Blocked:Connect(function(obstacle) if obstacle >= index then blocked = true end end)
            utils.navigation.Connection = connection
            utils.navigation.Path = path
            for waypointIndex, waypoint in ipairs(waypoints or {}) do
                index = waypointIndex
                if not runtime.Alive or utils.route ~= route or utils.player.Character ~= character then break end
                local target = waypoint.Position + Vector3.new(0, height, 0)
                utils.navigation.Waypoint = target
                local best, progress = math.huge, os.clock()
                local started = os.clock()
                if utils.segmentAvoided(root.Position, target) then utils.navigation.Reason = "Unsafe segment"; retry = true; break end
                if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
                humanoid:MoveTo(waypoint.Position)
                while true do
                    if not runtime.Alive or utils.route ~= route or utils.player.Character ~= character then break end
                    local offset = target - root.Position
                    local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
                    if distance <= 2.5 and math.abs(offset.Y) <= 5 then break end
                    if utils.settings.travel.Mode == "Walk" then
                        local speed = utils.settings.player.SpeedEnabled and math.min(utils.settings.player.Speed, 50) or math.min(utils.settings.travel.Speed, 50)
                        humanoid.WalkSpeed = math.min(speed, math.max(16, distance * 8))
                    elseif utils.settings.travel.Mode ~= "Walk" and waypoint.Action ~= Enum.PathWaypointAction.Jump then
                        local step = math.min(offset.Magnitude, utils.settings.travel.Mode == "Step" and 4 or utils.settings.travel.Speed * 0.03)
                        local delta = offset.Magnitude > 0 and offset.Unit * step or Vector3.zero
                        if utils.segmentAvoided(root.Position, root.Position + delta)
                            or services.Workspace:Blockcast(CFrame.new(root.Position), Vector3.new(2, 3.5, 2), delta, params) then retry = true; break end
                        character:PivotTo(character:GetPivot() + delta)
                        root.AssemblyLinearVelocity = Vector3.zero
                    end
                    if distance < best - 0.25 then best, progress = distance, os.clock() end
                    if blocked or humanoid.Health <= 0 or os.clock() - progress > 1.5 or os.clock() - started > 12 then
                        utils.navigation.Reason = blocked and "Path changed" or "No movement"
                        retry = true
                        break
                    end
                    task.wait(0.03)
                end
                if retry or utils.route ~= route then break end
            end
            connection:Disconnect()
            utils.navigation.Connection = nil
            utils.navigation.Path = nil
        end
        path:Destroy()
        if not runtime.Alive or utils.route ~= route or utils.player.Character ~= character then return false end
        if not retry and (root.Position - point).Magnitude < 7 then return true end
        utils.navigation.Restarts += 1
        pcall(utils.remote, "Treadmill", "AskDoff")
        humanoid.Sit = false
        humanoid:MoveTo(root.Position)
        task.wait(0.35)
    end
    error("Route is blocked; waiting before trying again", 0)
end

function utils.move(point, route)
    assert(typeof(point) == "Vector3", "Target position unavailable")
    local _, humanoid = utils.character()
    assert(humanoid, "Wait for your character to respawn")
    route = route or utils.route
    if not utils.navigation.Controls then
        local success, controls = pcall(function() return require(utils.player.PlayerScripts.PlayerModule):GetControls() end)
        utils.identityReset()
        if success then utils.navigation.Controls = controls end
    end
    if utils.navigation.Controls then
        utils.navigation.InputEnabled = utils.navigation.Controls.controlsEnabled ~= false
        utils.navigation.Controls:Disable()
    end
    utils.navigation.Humanoid = humanoid
    utils.navigation.Speed = humanoid.WalkSpeed
    utils.navigation.Jump = {Power = humanoid.JumpPower, Enabled = humanoid.UseJumpPower}
    local walkSpeed = math.min(utils.settings.travel.Speed, 50)
    humanoid.WalkSpeed = utils.settings.player.SpeedEnabled and math.min(utils.settings.player.Speed, 50) or walkSpeed
    humanoid.UseJumpPower = true
    humanoid.JumpPower = math.min(humanoid.JumpPower, 50)
    pcall(utils.remote, "Treadmill", "AskDoff")
    local success, result = pcall(utils.path, point, route)
    if utils.route == route then
        if utils.navigation.Speed and humanoid.Parent then humanoid.WalkSpeed = utils.navigation.Speed end
        if utils.navigation.Jump and humanoid.Parent then
            humanoid.JumpPower = utils.navigation.Jump.Power
            humanoid.UseJumpPower = utils.navigation.Jump.Enabled
        end
        utils.navigation.Humanoid, utils.navigation.Speed = nil, nil
        utils.navigation.Jump = nil
        if utils.navigation.InputEnabled and utils.navigation.Controls then utils.navigation.Controls:Enable() end
        utils.navigation.InputEnabled = nil
    end
    if not success then error(result, 0) end
    return result
end


function utils.flyTo(point, route, speed)
    assert(typeof(point) == "Vector3", "Target position unavailable")
    local character, humanoid, root = utils.character()
    assert(root, "Wait for your character to respawn")
    route = route or utils.route
    speed = speed or 400
    local started = os.clock()
    while runtime.Alive and utils.route == route and os.clock() - started < 25 do
        local offset = point - root.Position
        if offset.Magnitude <= 3 then return true end
        local step = math.min(offset.Magnitude, speed * 0.03)
        local target = root.Position + offset.Unit * step
        pcall(function() character:PivotTo(CFrame.new(root.Position, target)) end)
        root.CFrame = CFrame.new(target)
        root.AssemblyLinearVelocity = Vector3.zero
        task.wait(0.03)
    end
    return utils.route == route and (root.Position - point).Magnitude <= 5
end

function utils.flySafe(point, route, speed)
    assert(typeof(point) == "Vector3", "Target position unavailable")
    local character, humanoid, root = utils.character()
    assert(root, "Wait for your character to respawn")
    route = route or utils.route
    speed = math.min(speed or 120, 120)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character, utils.navigation.Folder, utils.visualFolder}
    params.RespectCanCollide = true
    local started = os.clock()
    while runtime.Alive and utils.route == route and os.clock() - started < 30 do
        local delta = point - root.Position
        if Vector3.new(delta.X, 0, delta.Z).Magnitude <= 4 and math.abs(delta.Y) <= 8 then return true end
        local horizontal = Vector3.new(delta.X, 0, delta.Z)
        local step = math.min(horizontal.Magnitude, math.max(4, speed * 0.03))
        local ahead = root.Position + horizontal.Unit * step
        local ground = services.Workspace:Raycast(ahead + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0), params)
        if not ground then return false end
        local nextY = ground.Position.Y + humanoid.HipHeight + root.Size.Y / 2 + 0.5
        local destination = Vector3.new(ahead.X, nextY, ahead.Z)
        pcall(function() character:PivotTo(CFrame.new(destination)) end)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        task.wait(0.03)
    end
    return utils.route == route and (root.Position - point).Magnitude <= 8
end

function utils.eggItem(row)
    return {Category = row.AssetCategory, Scale = row.AssetScale or 1, Mutations = row.Mutations or {}, BaseMutation = row.BaseMutation, ColorIndex = row.AssetColorIndex or 0}
end

function utils.eggValue(row)
    local config = utils.modules.assets and utils.modules.assets.Directory[row.AssetCategory]
    if not config then return 0 end
    local scale = tonumber(row.AssetScale) or 1
    local scaleFactor = scale > 5 and (scale / 5) ^ 1.2 * 19.637875755794113 or scale ^ 1.85
    local mutations = 1
    local mutationModule = utils.modules.mutations
    if mutationModule and type(mutationModule.EarningsFor) == "function" then
        local success, result = pcall(mutationModule.EarningsFor, type(row.Mutations) == "table" and row.Mutations or {})
        if success and type(result) == "number" and result > 0 then mutations = result end
    end
    return (tonumber(config.EarningRate) or 0) * scaleFactor * mutations
end

function utils.eggInfo(uid, row)
    local config = utils.modules.assets.Directory[row.AssetCategory]
    if not config then return end
    return {
        Uid = uid, Row = row, Category = row.AssetCategory,
        Rarity = config.Rarity._id, Rank = config.Rarity.Rank,
        Weight = utils.call(utils.modules.eggRecords.WeightKg, row),
        Value = utils.call(utils.modules.eggRecords.SellPrice, row),
        Income = utils.eggValue(row),
        Position = typeof(row.BottomCFrame) == "CFrame" and row.BottomCFrame.Position or nil,
        Placed = row.Placement ~= nil,
        Scale = row.AssetScale or 1
    }
end

function utils.rarityRank(name)
    local rarities = utils.modules.rarities and utils.modules.rarities.Rarities or {}
    local config = rarities[name]
    return config and tonumber(config.Rank) or 0
end

function utils.matchesFilters(info, row, settings, specific, areas)
    specific = specific or settings.Specific
    areas = areas or settings.TargetAreas
    if not info then return false end
    if settings.MinRarity and settings.MinRarity ~= "Any" and info.Rank < utils.rarityRank(settings.MinRarity) then return false end
    if not utils.matches(settings.Rarities, info.Rarity) then return false end
    if areas and next(areas) ~= nil and not areas[row.AreaId] then return false end
    if not utils.matches(settings.Areas, row.AreaId) then return false end
    if not utils.matches(settings.Species, row.AssetCategory) then return false end
    if specific and next(specific) ~= nil and not specific[row.AssetCategory] then return false end
    if not utils.mutated(settings.Mutations, row) then return false end
    if info.Weight < (settings.MinWeight or 0) then return false end
    if info.Income < (settings.MinValue or 0) then return false end
    return true
end

function utils.guardAwake(areaId)
    local world = services.Workspace:FindFirstChild("World") or services.Workspace:FindFirstChild("__OBJECTS")
    local areas = world and world:FindFirstChild("Areas")
    local guardAreas = areas and areas:FindFirstChild("GuardAreas")
    local area = guardAreas and guardAreas:FindFirstChild(tostring(areaId))
    local guard = area and area:FindFirstChild("Guard")
    if guard then
        local state = guard:GetAttribute("GuardState")
        local target = guard:GetAttribute("TargetPlayer")
        return (state == "Chasing" and target == utils.player.UserId) or state == "Waking"
    end
    return false
end

function utils.indexNeeds()
    local save = utils.save()
    local needed = {}
    local index = type(save.Index) == "table" and save.Index or {}
    local directory = utils.modules.areas and utils.modules.areas.Directory or {}
    for _, area in pairs(directory) do
        for _, entry in pairs(type(area) == "table" and area.DropTable or {}) do
            local category = type(entry) == "table" and entry[1] or nil
            if type(category) == "string" and index[category] ~= true then
                needed[category] = true
            end
        end
    end
    return needed
end

function utils.labNeeds()
    if utils.labNeedsCache and os.clock() - utils.labNeedsCache.At < 10 then return utils.labNeedsCache.Set end
    local state = utils.labState()
    local set = {}
    if state and type(state.Requirements) == "table" then
        for _, category in ipairs(state.Requirements) do set[tostring(category)] = true end
    end
    utils.labNeedsCache = {At = os.clock(), Set = set}
    return set
end

function utils.fieldRecord(uid)
    local snapshot = utils.call(utils.modules.eggs.ReadFieldEggs)
    for _, row in pairs(snapshot.Records or {}) do
        if row.Uid == uid then return row end
    end
end

function utils.fieldEggs(priority, unfiltered)
    local snapshot = utils.call(utils.modules.eggs.ReadFieldEggs)
    local entries = {}
    local _, _, root = utils.character()
    local indexNeeds = utils.settings.eggs.Index and utils.indexNeeds() or nil
    local labNeeds = utils.settings.eggs.Lab and utils.labNeeds() or nil
    for _, row in pairs(snapshot.Records or {}) do
        local starter = tostring(row.Uid):find("^FirstAreaEgg_") ~= nil
        if (row.State == "Slot" or row.State == "Dropped") and not starter and (utils.selection.Cooldowns[row.Uid] or 0) <= os.clock() then
            local info = utils.eggInfo(row.Uid, row)
            local forced = (indexNeeds and indexNeeds[row.AssetCategory]) or (labNeeds and labNeeds[row.AssetCategory])
            if info and info.Position and not (utils.settings.eggs.AntiGuard and utils.guardAwake(row.AreaId))
                and (unfiltered or forced or utils.matchesFilters(info, row, utils.settings.eggs)) then
                info.Distance = root and (root.Position - info.Position).Magnitude or math.huge
                table.insert(entries, info)
            end
        end
    end
    table.sort(entries, function(a, b)
        local order = priority or utils.settings.eggs.Priority
        local av, bv
        if order == "Closest" then av, bv = -a.Distance, -b.Distance
        elseif order == "Rarity" or order == "Best Rarity" then av, bv = a.Rank, b.Rank
        elseif order == "Weight" or order == "Biggest Weight" then av, bv = a.Weight, b.Weight
        elseif order == "Lowest Value" then av, bv = -a.Income, -b.Income
        else av, bv = a.Income, b.Income end
        if av == bv then
            if order == "Rarity" or order == "Best Rarity" then
                if a.Income ~= b.Income then return a.Income > b.Income end
                if a.Distance ~= b.Distance then return a.Distance < b.Distance end
            elseif order == "Best Mutation" then
                if a.Income ~= b.Income then return a.Income > b.Income end
            end
            return a.Uid < b.Uid
        end
        return av > bv
    end)
    return entries
end

function utils.grab(uid, slot)
    local success, accepted, reason = pcall(utils.modules.eggs.CarryFieldEgg, uid, slot)
    if success and accepted ~= false then return true end
    local folder = services.Workspace:FindFirstChild("AreaEggSlotsClient")
    local model = folder and folder:FindFirstChild(uid)
    local promptPart = model and model:FindFirstChild("SmartPromptPart", true)
    if not promptPart then
        local smart = services.Workspace:FindFirstChild("SmartPromptPart")
        if smart then promptPart = smart end
    end
    local prompt = promptPart and promptPart:FindFirstChild("CarryAreaEgg")
    if not prompt and model then prompt = model:FindFirstChild("CarryAreaEgg", true) end
    if prompt and type(fireproximityprompt) == "function" then
        pcall(function() prompt.HoldDuration = 0 end)
        pcall(fireproximityprompt, prompt)
        task.wait(0.15)
    end
    local success2, accepted2, reason2 = pcall(utils.modules.eggs.CarryFieldEgg, uid, slot)
    if success2 then return accepted2, reason2 end
    return false, reason2 or reason or "Egg pickup rejected"
end

function utils.drop()
    local success, result = pcall(utils.modules.eggs.DropFieldEgg, "PlayerRequest")
    utils.identityReset()
    if not success then error(result, 0) end
    return result
end

function utils.isNight()
    local cycle = utils.modules.areaCycle
    if cycle and type(cycle.IsNightPhase) == "function" then
        local success, result = pcall(cycle.IsNightPhase, services.Workspace:GetServerTimeNow())
        if success then return result == true end
    end
    return false
end

function utils.wallSealed()
    local wall = utils.modules.areaWall
    if wall then
        if type(wall.IsSealed) == "function" then
            local success, result = pcall(wall.IsSealed)
            if success then return result == true end
        end
        if type(wall.Sealed) == "boolean" then return wall.Sealed end
    end
    return false
end

function utils.ownedCount()
    local count = 0
    for _ in pairs(utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)) do count += 1 end
    return count
end

function utils.chooseEgg(priority, unfiltered)
    local target = utils.fieldEggs(priority, unfiltered)[1]
    assert(target, unfiltered and "No field eggs are available" or "No eggs match your filters")
    return target
end

function utils.eggSlot(target)
    local firstArea = utils.call(utils.modules.slotIdentity.LooksLikeFirstAreaUid, target.Uid)
    if not firstArea then return nil end
    return utils.call(utils.modules.slotIdentity.SlotKey, target.Row.AreaId, target.Row.NestId)
end

function utils.refreshEgg(target)
    local row = utils.fieldRecord(target.Uid)
    if not row or typeof(row.BottomCFrame) ~= "CFrame" then return false end
    target.Row = row
    target.Position = row.BottomCFrame.Position
    return true
end

function utils.pickupEgg(target, route)
    utils.selection.Target = target.Uid
    utils.message("Steal", "Travelling to " .. target.Category)
    pcall(utils.net, "RF/Treadmill/AskDoff")
    local reason = "Egg pickup rejected"
    for _ = 1, 5 do
        if not utils.refreshEgg(target) then error("Target egg disappeared", 0) end
        assert(utils.travelTo(target.Position + Vector3.new(0, 1, 0), route), "Route cancelled or target not reached")
        assert(runtime.Alive and utils.route == route, "Route cancelled")
        if not utils.refreshEgg(target) then error("Target egg disappeared", 0) end
        local slot = utils.eggSlot(target)
        utils.selection.TargetSlot = slot
        local accepted, message = utils.grab(target.Uid, slot)
        if accepted then return end
        reason = message or reason
        local _, _, root = utils.character()
        if not root or (root.Position - target.Position).Magnitude > 14 then
            task.wait(0.1)
        else
            break
        end
    end
    error(reason, 0)
end

function utils.safeZonePosition()
    local _, _, root = utils.character()
    assert(root, "Wait for your character to respawn")
    local ground = services.Workspace:Raycast(Vector3.new(600, 500, -325), Vector3.new(0, -1000, 0))
    return ground and (ground.Position + Vector3.new(0, 3, 0)) or Vector3.new(600, root.Position.Y, -325)
end

function utils.deliverEgg(route, before)
    if utils.ownedCount() > before then return "Egg delivery confirmed in your inventory" end
    if utils.settings.eggs.SafeZone then
        utils.message("Steal", "Dropping egg at the safe zone")
        local arrived = utils.travelTo(utils.safeZonePosition(), route)
        if not arrived then pcall(utils.flyTo, utils.safeZonePosition(), route, 200) end
        local deadline = os.clock() + 2
        repeat
            if not utils.call(utils.modules.eggs.ReadCarryState).IsCarrying then break end
            pcall(utils.drop)
            task.wait(0.2)
        until os.clock() >= deadline or not runtime.Alive
        if utils.selection.Target then utils.selection.Cooldowns[utils.selection.Target] = os.clock() + 900 end
        return "Egg dropped at the safe zone"
    end

    utils.message("Steal", "Returning to your plot")
    local destination = utils.homePosition()
    local arrived = utils.travelTo(destination, route)
    if not arrived then pcall(utils.flySafe, destination, route, 120) end
    task.wait(0.4)
    if utils.ownedCount() > before then return "Egg delivery confirmed in your inventory" end
    if utils.call(utils.modules.eggs.ReadCarryState).IsCarrying then pcall(utils.drop) end

    local deadline = os.clock() + 4
    repeat
        if utils.ownedCount() > before then return "Egg delivery confirmed in your inventory" end
        if not utils.call(utils.modules.eggs.ReadCarryState).IsCarrying then
            task.wait(0.2)
        end
        task.wait(0.2)
    until os.clock() >= deadline or not runtime.Alive or utils.route ~= route
    pcall(utils.drop)
    error("Egg delivery was not confirmed; retrying another egg", 0)
end

function utils.steal(priority, unfiltered)
    assert(not utils.moving, "Another route is active")
    if utils.settings.eggs.NightWait and (utils.isNight() or utils.wallSealed()) then
        error("Waiting for the field to reset", 0)
    end
    utils.stop()
    utils.moving = true
    local route = utils.route
    local success, result = pcall(function()
        local before = 0
        for _ in pairs(utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)) do before += 1 end
        if not utils.call(utils.modules.eggs.ReadCarryState).IsCarrying then
            utils.pickupEgg(utils.chooseEgg(priority, unfiltered), route)
        end
        return utils.deliverEgg(route, before)
    end)
    if utils.route == route then utils.moving = false end
    if not success then
        if utils.selection.Target then utils.selection.Cooldowns[utils.selection.Target] = os.clock() + 30 end
        if utils.route == route then utils.stop() end
        error(result, 0)
    end
    utils.lastStealAt = os.clock()
    return result
end

function utils.placementCandidates(area, occupied)
    for index = #(utils.pipeline.RejectedPositions or {}), 1, -1 do
        local rejected = utils.pipeline.RejectedPositions[index]
        if rejected.Expires <= os.clock() then table.remove(utils.pipeline.RejectedPositions, index) end
    end
    local candidates = {}
    local _, _, root = utils.character()
    local spacing = utils.settings.place.Spacing
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {utils.player.Character, utils.navigation.Folder, utils.visualFolder}
    params.RespectCanCollide = true
    for x = -area.Size.X / 2 + 3, area.Size.X / 2 - 3, spacing do
        for z = -area.Size.Z / 2 + 3, area.Size.Z / 2 - 3, spacing do
            local point = area.CFrame:PointToWorldSpace(Vector3.new(x, area.Size.Y / 2, z))
            local clear = true
            for _, used in ipairs(occupied) do
                if Vector3.new(used.X - point.X, 0, used.Z - point.Z).Magnitude < spacing - 0.05 then clear = false; break end
            end
            if clear then
                for _, rejected in ipairs(utils.pipeline.RejectedPositions or {}) do
                    if rejected.Expires > os.clock() and (rejected.Point - point).Magnitude < 1 then clear = false; break end
                end
            end
            if clear and not utils.segmentAvoided(point + Vector3.new(0, 3, 0), point + Vector3.new(0, 3.1, 0)) then
                local parts = services.Workspace:GetPartBoundsInBox(CFrame.new(point + Vector3.new(0, 3.1, 0)), Vector3.new(3, 4, 3), params)
                if #parts == 0 then table.insert(candidates, {Point = point, Distance = root and (root.Position - point).Magnitude or 0}) end
            end
        end
    end
    table.sort(candidates, function(a, b) return a.Distance < b.Distance end)
    return candidates
end

function utils.travelTo(point, route, speed)
    local mode = utils.settings.travel.Mode
    if mode == "Tween" then
        return utils.flySafe(point, route, speed or utils.settings.travel.Speed)
    end
    local success, result = pcall(utils.move, point, route)
    if success and result then return true end
    return utils.flySafe(point, route, math.min(speed or utils.settings.travel.Speed, 120))
end

function utils.homePosition()
    local plot = utils.plot()
    assert(plot and plot:FindFirstChild("SpawnPoint"), "Your plot has not loaded")
    local _, humanoid, root = utils.character()
    assert(root, "Wait for your character to respawn")
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {utils.player.Character, utils.navigation.Folder, utils.visualFolder}
    params.RespectCanCollide = true
    local point = plot.SpawnPoint.Position
    local ground = services.Workspace:Raycast(point + Vector3.new(0, 3, 0), Vector3.new(0, -40, 0), params)
    assert(ground, "Your plot entrance is not loaded")
    return ground.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end

function utils.home(route)
    return utils.travelTo(utils.homePosition(), route or utils.route)
end


function utils.placeAtPen(route)
    utils.refreshAvoidance()
    local plot = utils.plot()
    local center = plot and plot:FindFirstChild("CenterPoint")
    local area = plot and plot:FindFirstChild("PetArea", true)
    assert(center and area, "Your pen is not loaded")
    local owned = utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)
    local occupied = {}
    local count = 0
    local failures = {}
    local eggs = {}
    for uid, row in pairs(owned) do
        if row.Placement and typeof(row.Placement.LocalCFrame) == "CFrame" then
            table.insert(occupied, (center.CFrame * row.Placement.LocalCFrame).Position)
        elseif not row.Placement then
            local info = utils.eggInfo(uid, row)
            if info then
                local specific = {}
                for category, enabled in pairs(utils.settings.place.Specific or {}) do if enabled then specific[category] = true end end
                if next(specific) == nil or specific[row.AssetCategory] then
                    if (utils.settings.place.MinValue <= 0 or info.Income >= utils.settings.place.MinValue)
                        and (next(utils.settings.place.Rarities) == nil or utils.settings.place.Rarities[info.Rarity])
                        and utils.mutated(utils.settings.place.Mutations, row) and info.Weight >= utils.settings.place.MinWeight then
                        table.insert(eggs, {Uid = uid, Row = row, Info = info})
                    end
                end
            end
        end
    end
    table.sort(eggs, function(a, b)
        local mode = utils.settings.place.Order
        if mode == "Biggest Size" then return (a.Info.Scale) > (b.Info.Scale) end
        if mode == "Smallest Size" then return (a.Info.Scale) < (b.Info.Scale) end
        if mode == "Highest Value" then return (a.Info.Income) > (b.Info.Income) end
        return tostring(a.Uid) < tostring(b.Uid)
    end)
    for _, entry in ipairs(eggs) do
        if not runtime.Alive then break end
        local candidates = utils.placementCandidates(area, occupied)
        if #candidates == 0 then return count .. " placed; no accessible space left in the pen" end
        local placed, reason = false, "No accessible placement found"
        for index = 1, math.min(12, #candidates) do
            local point = candidates[index].Point
            placed, reason = pcall(function()
                assert(utils.travelTo(point + Vector3.new(0, 3, 0), route), "Placement route cancelled or blocked")
                assert(runtime.Alive and utils.route == route, "Placement cancelled")
                local accepted, message = utils.call(utils.modules.eggs.PlantEgg, entry.Uid, center.CFrame:ToObjectSpace(CFrame.new(point)))
                assert(accepted, message or "Placement rejected")
            end)
            utils.identityReset()
            if placed then count += 1; table.insert(occupied, point); break end
            utils.pipeline.RejectedPositions = utils.pipeline.RejectedPositions or {}
            table.insert(utils.pipeline.RejectedPositions, {Point = point, Expires = os.clock() + 20})
            if not runtime.Alive or utils.route ~= route then break end
        end
        if not placed then table.insert(failures, tostring(reason)) end
        if not runtime.Alive or utils.route ~= route then return count .. " eggs placed; cancelled" end
        task.wait(0.35)
    end
    if #failures > 0 then
        if count == 0 then error(failures[1], 0) end
        return count .. " eggs placed; " .. #failures .. " waiting to retry"
    end
    return count .. " eggs placed"
end

function utils.place()
    assert(not utils.moving, "Another route is active")
    local mode = utils.settings.place.Mode
    if mode == "Night Only" and not utils.isNight() then return "Waiting for night" end
    if mode == "Steal Idle" then
        local carrying = false
        local success, carry = pcall(utils.call, utils.modules.eggs.ReadCarryState)
        if success and type(carry) == "table" then carrying = carry.IsCarrying == true end
        if carrying or (utils.jobs.Steal and utils.jobs.Steal.Enabled) then return "Waiting for Auto Steal" end
    elseif mode == "After Steal" then
        if not utils.lastStealAt or os.clock() - utils.lastStealAt > 12 then return "Waiting for an egg delivery" end
    end
    utils.stop()
    utils.moving = true
    local route = utils.route
    local success, result = pcall(utils.placeAtPen, route)
    if utils.route == route then utils.moving = false end
    if not success then
        if utils.route == route then utils.stop() end
        error(result, 0)
    end
    return result
end

function utils.hatchAtPen(route)
    local count = 0
    local failures = {}
    local owned = utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)
    for uid in pairs(utils.pipeline.PendingHatches) do if not owned[uid] then utils.pipeline.PendingHatches[uid] = nil end end
    for uid in pairs(owned) do
        if not runtime.Alive or utils.route ~= route then break end
        if utils.pipeline.PendingHatches[uid] or utils.call(utils.modules.eggs.IsReadyToHatch, uid) then
            local hatched, reason = pcall(function()
                assert(runtime.Alive and utils.route == route, "Hatching cancelled")
                if not utils.pipeline.PendingHatches[uid] then
                    local accepted, message, token = utils.call(utils.modules.eggs.BeginHatch, uid)
                    assert(accepted, message or "Hatch rejected")
                    utils.pipeline.PendingHatches[uid] = {Token = token or uid, Due = os.clock() + utils.settings.hatch.Delay}
                end
                local pending = utils.pipeline.PendingHatches[uid]
                while os.clock() < pending.Due do
                    assert(runtime.Alive and utils.route == route, "Hatching cancelled")
                    task.wait(0.1)
                end
                local finished, message = utils.call(utils.modules.eggs.FinishHatch, pending.Token)
                assert(finished, message or "Hatch has not finished")
                utils.pipeline.PendingHatches[uid] = nil
                count += 1
            end)
            utils.identityReset()
            if not hatched then table.insert(failures, tostring(reason)) end
        end
    end
    if #failures > 0 then
        if count == 0 then error(failures[1], 0) end
        return count .. " eggs hatched; " .. #failures .. " waiting to retry"
    end
    return count .. " eggs hatched"
end

function utils.hatch()
    assert(not utils.moving, "Another route is active")
    utils.stop()
    utils.moving = true
    local route = utils.route
    local success, result = pcall(utils.hatchAtPen, route)
    if utils.route == route then utils.moving = false end
    if not success then
        if utils.route == route then utils.stop() end
        error(result, 0)
    end
    return result
end
function utils.rulePasses(rule, rarityBelow, valueBelow)
    if rule == "Rarity Only" then return rarityBelow end
    if rule == "Value Only" then return valueBelow end
    if rule == "Rarity Or Value" then return rarityBelow or valueBelow end
    return rarityBelow and valueBelow
end

function utils.sellEggs()
    local settings = utils.settings.sell.Eggs
    assert(settings.MaxRarity ~= "Off" or settings.Value > 0, "Choose an egg sell rule first")
    local selection = {}
    for uid, row in pairs(utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)) do
        local info = utils.eggInfo(uid, row)
        local halloween = row.AssetCategory and utils.modules.halloweenPets and utils.modules.halloweenPets.Specs and utils.modules.halloweenPets.Specs[row.AssetCategory]
        local protected = settings.Blacklist[row.AssetCategory]
        if info and not row.Placement and not row.IsFavorite and not protected
            and not (settings.KeepMutated and #utils.mutationNames(row) > 0)
            and not (settings.ProtectHalloween and halloween)
            and utils.rulePasses(settings.Rule, settings.MaxRarity == "Off" or info.Rank <= utils.rarityRank(settings.MaxRarity), settings.Value > 0 and info.Income < settings.Value) then
            table.insert(selection, uid)
        end
    end
    if #selection > 0 then utils.remote("PetSatchel", "SellSelection", {Assets = {}, Eggs = selection}) end
    return #selection .. " eggs submitted for sale"
end

function utils.sellPets()
    local settings = utils.settings.sell.Pets
    assert(settings.MaxRarity ~= "Off" or settings.Value > 0, "Choose a pet sell rule first")
    local save = utils.save()
    local ranked, protected, selection = {}, {}, {}
    for uid, item in pairs(save.Inventory or {}) do
        table.insert(ranked, {Uid = uid, Item = item, Income = utils.call(utils.modules.earnings.RatePerSecond, item)})
    end
    table.sort(ranked, function(a, b) return a.Income == b.Income and a.Uid < b.Uid or a.Income > b.Income end)
    for index = 1, math.min(utils.settings.sell.KeepBest, #ranked) do protected[ranked[index].Uid] = true end
    for _, entry in ipairs(ranked) do
        local config = utils.modules.assets.Directory[entry.Item.Category]
        if config and not protected[entry.Uid] and not entry.Item.IsFavorite and not entry.Item.InFuse
            and not settings.Blacklist[entry.Item.Category]
            and not (settings.KeepMutated and #utils.mutationNames(entry.Item) > 0)
            and utils.rulePasses(settings.Rule, settings.MaxRarity == "Off" or config.Rarity.Rank <= utils.rarityRank(settings.MaxRarity), settings.Value > 0 and entry.Income < settings.Value) then
            if table.find(save.EquippedAssets or {}, entry.Uid) then
                if utils.settings.sell.Unequip then utils.remote("PenRoster", "AskDoff", entry.Uid)
                else continue end
            end
            table.insert(selection, entry.Uid)
        end
    end
    if #selection > 0 then
        for index = 1, #selection, 50 do
            local batch = table.move(selection, index, math.min(index + 49, #selection), 1, {})
            utils.remote("PetSatchel", "SellSelection", {Assets = batch, Eggs = {}})
            task.wait(0.3)
        end
    end
    return #selection .. " pets submitted for sale"
end

function utils.sellLabEggs()
    local settings = utils.settings.sell.Lab
    local save = utils.save()
    local selection = {}
    local reserved = utils.labReserved or {}
    local banners = utils.modules.scramble and utils.modules.scramble.Banners or {}
    local skins, keepBanner = {}, {}
    for _, banner in pairs(banners) do
        if banner.EggSkin then skins[banner.EggSkin] = true end
        for _, pet in ipairs(banner.Pets or {}) do
            if pet.AssetId then keepBanner[pet.AssetId] = true end
        end
    end
    for _, row in pairs(save.EggInventory or {}) do
        local uid = row.Uid or row._id
        local skin = row.EggSkin
        if uid and skin and skins[skin] and not row.Placement and not row.IsFavorite
            and not reserved[uid]
            and not (settings.KeepMutated and #utils.mutationNames(row) > 0)
            and not settings.KeepPets[row.AssetCategory] and not keepBanner[row.AssetCategory] then
            local info = utils.eggInfo(uid, row)
            if info and utils.rulePasses(settings.Rule, settings.MaxRarity == "Off" or info.Rank <= utils.rarityRank(settings.MaxRarity), settings.Value > 0 and info.Income < settings.Value) then
                table.insert(selection, uid)
            end
        end
    end
    if #selection > 0 then utils.remote("PetSatchel", "SellSelection", {Assets = {}, Eggs = selection}) end
    return #selection .. " lab eggs submitted for sale"
end

function utils.favouriteSettingsActive(settings)
    return settings.MinRarity ~= "Off" or next(settings.Mutations) ~= nil or settings.Value > 0 or next(settings.Always) ~= nil
end

function utils.favouriteMatches(row, info)
    local settings = utils.settings.favorite
    if settings.Always[row.AssetCategory] then return true end
    local checks, passed = 0, 0
    if settings.MinRarity ~= "Off" then
        checks += 1
        if info.Rank >= utils.rarityRank(settings.MinRarity) then passed += 1 end
    end
    if settings.Mutations["Any Mutation"] or next(settings.Mutations) ~= nil then
        checks += 1
        local values = {}
        if type(row.Mutations) == "table" then
            for name, enabled in pairs(row.Mutations) do
                if type(name) == "string" and enabled ~= false then table.insert(values, name)
                elseif type(enabled) == "string" then table.insert(values, enabled) end
            end
        elseif type(row.Mutations) == "string" then
            for name in row.Mutations:gmatch("[^,]+") do table.insert(values, name:match("^%s*(.-)%s*$")) end
        end
        local hasAny = (row.BaseMutation and row.BaseMutation ~= "Normal") or #values > 0
        if settings.Mutations["Any Mutation"] then
            if hasAny then passed += 1 end
        else
            local found = false
            if row.BaseMutation and settings.Mutations[row.BaseMutation] then found = true end
            for _, name in ipairs(values) do if settings.Mutations[name] then found = true end end
            if found then passed += 1 end
        end
    end
    if settings.Value > 0 then
        checks += 1
        if info.Income >= settings.Value then passed += 1 end
    end
    if checks == 0 then return false end
    return settings.Rule == "Match Any" and passed > 0 or passed == checks
end

function utils.favouritePets(unfavourite, equippedOnly)
    local save = utils.save()
    local settings = utils.settings.favorite
    local count = 0
    local equipped = {}
    for _, uid in ipairs(save.EquippedAssets or {}) do equipped[uid] = true end
    for uid, item in pairs(save.Inventory or {}) do
        if count >= 25 then break end
        if equippedOnly and not equipped[uid] then continue end
        if equipped[uid] and not unfavourite and not equippedOnly then continue end
        if unfavourite and not item.IsFavorite then continue end
        local config = utils.modules.assets.Directory[item.Category]
        local info = config and {Rank = config.Rarity.Rank, Income = utils.call(utils.modules.earnings.RatePerSecond, item)} or nil
        local matches = info and utils.favouriteMatches(item, info) or false
        if (unfavourite and not matches) or ((not unfavourite) and matches and not item.IsFavorite) then
            utils.remote("PetSatchel", "WriteFavourite", uid, not unfavourite)
            count += 1
            task.wait(0.12)
        end
    end
    return count .. (unfavourite and " pets unfavorited" or " pets favorited")
end

function utils.equipBest()
    assert(not utils.moving, "Another route is active")
    local success, result = pcall(utils.net, "RF/Haul/WearBest")
    assert(success, tostring(result))
    return "Best pets equipped"
end

function utils.fuse()
    local save = utils.save()
    if save.FusionEggReward then utils.net("RF/Fusery/FinishReveal"); return "Fusion reward claimed" end
    if save.FusionLocked then return "Fusion in progress" end
    local groups = {}
    local limit = utils.rarityRank(utils.settings.fuse.MaxRarity)
    for uid, item in pairs(save.Inventory or {}) do
        local config = utils.modules.assets.Directory[item.Category]
        if config and config.Rarity.Rank <= limit and not item.InFuse and not item.IsFavorite
            and not table.find(save.EquippedAssets or {}, uid)
            and utils.matches(utils.settings.fuse.Species, item.Category)
            and (not utils.settings.fuse.SkipMutated or #utils.mutationNames(item) == 0) then
            groups[item.Category] = groups[item.Category] or {}
            table.insert(groups[item.Category], uid)
        end
    end
    local slots = save.FusionSlots or {}
    local category = slots[1] and save.Inventory[slots[1]] and save.Inventory[slots[1]].Category
    local names = utils.keys(groups)
    if utils.settings.fuse.Priority == "Highest Value" then
        table.sort(names, function(a, b)
            local ai = utils.modules.assets.Directory[a]
            local bi = utils.modules.assets.Directory[b]
            return (ai and ai.EarningRate or 0) > (bi and bi.EarningRate or 0)
        end)
    end
    for _, name in ipairs(names) do
        local group = groups[name]
        if (not category or category == name) and #group + #slots >= 3 then
            utils.net("RF/Fusery/ConfirmBriefing")
            for index = 1, 3 - #slots do
                utils.net("RF/Fusery/LoadPet", group[index], false)
                task.wait(0.3)
            end
            utils.net("RF/Fusery/BeginFuse")
            return "Fusion started: " .. name
        end
    end
    if utils.settings.fuse.EjectIncomplete then
        for _, uid in ipairs(slots) do utils.net("RF/Fusery/EjectPet", uid) end
    end
    return "Waiting for three matching unequipped pets"
end

function utils.mutationTools()
    local tools = {}
    local character = utils.player.Character
    local backpack = utils.player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({character, backpack}) do
        for _, tool in ipairs(container and container:GetChildren() or {}) do
            if tool:IsA("Tool") and tostring(tool:GetAttribute("ItemType")) == "MutationConsumable" then
                local id = tostring(tool:GetAttribute("MutationId") or tool:GetAttribute("MutationTemplate") or "")
                local uses = tonumber(tool:GetAttribute("Uses")) or tonumber(tostring(tool.Name):match("%[X(%d+)%]")) or 1
                if id ~= "" and uses > 0 then
                    tools[id] = tools[id] or {Tool = tool, Uses = 0}
                    tools[id].Uses += uses
                end
            end
        end
    end
    return tools
end

function utils.useMutation()
    local save = utils.save()
    local targets = {}
    for uid, row in pairs(utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)) do
        if row.Placement then
            local info = utils.eggInfo(uid, row)
            if info then
                local categoryOk = next(utils.settings.mutation.Targets) == nil or utils.settings.mutation.Targets[row.AssetCategory]
                if categoryOk
                    and (utils.settings.mutation.MinRarity == "Any" or info.Rank >= utils.rarityRank(utils.settings.mutation.MinRarity))
                    and (utils.settings.mutation.MinValue <= 0 or info.Income >= utils.settings.mutation.MinValue) then
                    table.insert(targets, {Uid = uid, Info = info})
                end
            end
        end
    end
    assert(#targets > 0, "No placed egg matches the mutation filters")
    if utils.settings.mutation.Priority == "Best Rarity" then
        table.sort(targets, function(a, b) return a.Info.Rank > b.Info.Rank end)
    else
        table.sort(targets, function(a, b) return a.Info.Income > b.Info.Income end)
    end
    local tools = utils.mutationTools()
    local selected = nil
    for id, entry in pairs(tools) do
        local wanted = utils.settings.mutation.Mutations[id] or (id == "Boss" and utils.settings.mutation.Mutations.Fractured)
        if wanted and (not selected or entry.Uses > selected.Uses) then selected = {Id = id, Tool = entry.Tool} end
    end
    if not selected then
        if utils.settings.mutation.BuyNitro then
            pcall(utils.net, "RF/RaceRally/AskBuy", "MutationToken")
            return "Buying a mutation token"
        end
        error("No selected mutation consumable in your bag")
    end
    local character, humanoid = utils.character()
    assert(character, "Wait for your character to respawn")
    local tool = selected.Tool
    if tool.Parent ~= character then humanoid:EquipTool(tool) end
    task.wait(0.2)
    local target = targets[1]
    local success, result = pcall(utils.net, "RF/BossMastery/AskUseMutationConsumable", target.Uid)
    humanoid:UnequipTools()
    assert(success, tostring(result))
    return "Applied " .. selected.Id .. " to " .. target.Info.Category
end

function utils.upgradeTreadmill()
    local save = utils.save()
    if (save.TreadmillUpgradeLevel or 0) >= utils.settings.treadmill.MaxLevel then return "Upgrade limit reached" end
    local config = utils.call(utils.modules.treadmills.GetByUpgradeLevel, (save.TreadmillUpgradeLevel or 0) + 1)
    if not config then return "Maximum treadmill level reached" end
    if (save.Money or 0) < config.Price then return "Waiting for enough cash" end
    utils.net("RF/Treadmill/AskTierRaise", config._id)
    return "Upgrade requested: " .. config._id
end

function utils.upgradePen()
    local save = utils.save()
    local config = utils.modules.bases.BASES[(save.BaseUpgradeLevel or 0) + 1]
    if not config then return "Maximum pen level reached" end
    if (save.Money or 0) < config.Cost then return "Waiting for enough cash" end
    utils.remote("Homestead", "AskBaseTierRaise")
    return "Pen upgrade requested"
end

function utils.buyTrails(all)
    local count = 0
    for name, config in pairs(utils.modules.trails.Directory) do
        if not runtime.Alive then break end
        local save = utils.save()
        if (all or utils.settings.trails.Selected[name]) and config.Price and config.Price > 0
            and not (save.TrailInventory or {})[name] and (save.Money or 0) >= config.Price then
            utils.net("RF/Trailwear/AskPurchase", name)
            count += 1
            task.wait(0.5)
        end
    end
    return count .. " cash trails purchased"
end

function utils.equipTrail()
    local save = utils.save()
    local best
    for name, owned in pairs(save.TrailInventory or {}) do
        local config = owned and utils.modules.trails.Directory[name]
        if config and (not best or config.SpeedMultiplier > best.SpeedMultiplier) then best = config end
    end
    if not best then return "No owned trail" end
    utils.remote("Trailwear", "AskChoose", best._id)
    return "Equipped " .. (best.DisplayName or best._id)
end

function utils.claimOffline()
    local summary = utils.net("RF/AwayEarnings/PendingCheck")
    local pending = tonumber(summary) or (type(summary) == "table" and tonumber(summary.TotalAmount)) or 0
    if summary == true then pending = math.max(pending, 1) end
    if pending <= 0 then
        local save = utils.save()
        pending = tonumber(save.PendingOfflineMoney) or 0
    end
    if pending <= 0 then return "No pending offline earnings" end
    utils.net("RF/AwayEarnings/AskCollect", {Kind = "Claim"})
    return "Offline earnings claimed"
end

function utils.claimCodex()
    local count = 0
    local success = pcall(utils.net, "RF/Codex/AskRedeemAll")
    if success then count += 1 end
    local save = utils.save()
    for _, entry in ipairs({{Gear = "GravityDisruptor", Id = "LimitedEgg"}, {Gear = "BeeLauncher", Id = "BrainrotEgg"}, {Gear = "BeeLauncher", Id = "MonsterEgg"}}) do
        if ((save.GearInventory or {})[entry.Gear] or 0) > 0 then
            local claimed = pcall(utils.net, "RF/Codex/AskRedeemLimitedEgg", entry.Id)
            if claimed then count += 1 end
        end
    end
    return count .. " codex rewards claimed"
end

function utils.labState()
    local success, result = pcall(utils.net, "RF/ScrambleTradeIn/AskState")
    if success and type(result) == "table" then return result end
    return nil
end

function utils.labTrade()
    local state = utils.labState()
    assert(state, "Lab is unavailable")
    if state.Unlocked ~= true then return "Lab is locked on this account" end
    local banners = utils.settings.lab.Banners
    if next(banners) ~= nil then
        local banner = tostring(state.BannerDisplayName or state.BannerId or "")
        if not banners[banner] and not banners[tostring(state.BannerId or "")] then
            return "Waiting for a selected Lab banner"
        end
    end
    if state.PendingReward ~= nil then
        utils.net("RF/ScrambleTradeIn/AskFinishReveal")
        return "Lab reward claimed"
    end
    local save = utils.save()
    local owned = save.EggInventory or {}
    local used, uids = {}, {}
    local missing
    for _, requirement in ipairs(state.Requirements or {}) do
        local chosen
        for uid, row in pairs(owned) do
            if not used[uid] and row.Placement == nil and tostring(row.AssetCategory) == tostring(requirement) then
                if not chosen or (row.BaseMutation and not chosen.BaseMutation)
                    or (tonumber(row.AssetScale) or 0) > (tonumber(chosen.AssetScale) or 0) then chosen = row; chosen.Uid = chosen.Uid or uid end
            end
        end
        if not chosen then missing = tostring(requirement); break end
        used[chosen.Uid] = true
        table.insert(uids, chosen.Uid)
    end
    if missing then
        if utils.settings.lab.Reroll and (tonumber(state.FreeRefreshesRemaining) or 0) > 0 then
            utils.net("RF/ScrambleTradeIn/AskRefresh")
            return "Rerolled the lab recipe"
        end
        return "Need a " .. missing .. " egg"
    end
    utils.net("RF/ScrambleTradeIn/AskTradeIn", uids)
    utils.labReserved = used
    return "Lab trade-in sent"
end

function utils.worldPosition(instance)
    if not instance then return end
    if instance:IsA("BasePart") then return instance.Position end
    if instance:IsA("Model") then return instance:GetPivot().Position end
    if instance:IsA("Attachment") then return instance.WorldPosition end
end
function utils.equipToolByName(names)
    local character, humanoid = utils.character()
    if not character then return end
    local backpack = utils.player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({character, backpack}) do
        for _, tool in ipairs(container and container:GetChildren() or {}) do
            if tool:IsA("Tool") then
                if table.find(names, tool.Name) or (tool:GetAttribute("ButterflyNet") == true) then
                    if tool.Parent ~= character then pcall(function() humanoid:EquipTool(tool) end) end
                    return tool
                end
            end
        end
    end
end

function utils.findBat()
    local character, humanoid = utils.character()
    if not character then return end
    local backpack = utils.player:FindFirstChildOfClass("Backpack")
    local best, bestRange
    for _, container in ipairs({character, backpack}) do
        for _, tool in ipairs(container and container:GetChildren() or {}) do
            if tool:IsA("Tool") then
                local name = tostring(tool:GetAttribute("GearName") or tool.Name):lower()
                local config = utils.modules.gears and utils.modules.gears.Directory and utils.modules.gears.Directory[tool:GetAttribute("GearName") or tool.Name]
                local bonus = config and config.BatControllerData and tonumber(config.BatControllerData.RangeBonus) or 0
                local isBat = tool:GetAttribute("IsBat") == true or config and config.BatControllerData or name:find("bat") or name:find("katana") or name:find("sword") or name:find("axe") or name:find("hammer")
                if isBat and (not bestRange or bonus > bestRange) then best, bestRange = tool, bonus end
            end
        end
    end
    if best and best.Parent ~= character then pcall(function() humanoid:EquipTool(best) end) end
    return best
end

function utils.swing(tool)
    if tool and tool.Parent then pcall(function() tool:Activate() end) end
    pcall(utils.net, "RE/ToolTrigger/Trigger", tool)
end

function utils.butterfly()
    local settings = utils.settings.butterfly
    if services.Workspace:GetAttribute("Event_ButterflyBloom") ~= true then return "Butterfly Bloom is not active" end
    local character, humanoid, root = utils.character()
    if not root then return "Wait for your character to respawn" end
    local net = utils.equipToolByName({"Butterfly Net"})
    if not net then
        local success = pcall(utils.net, "RF/Butterflies/AskClaimNet")
        return success and "Claiming the Butterfly Net" or "Butterfly Net not owned"
    end
    local swarm = services.Workspace:FindFirstChild("ButterflyBloomSwarm")
    local best, bestScore
    for _, container in ipairs({swarm, services.Workspace}) do
        for _, model in ipairs(container and container:GetChildren() or {}) do
            if model:IsA("Model") and (model.Name:find("Butterfly") or model:GetAttribute("Tier")) then
                local position = utils.worldPosition(model)
                local tier = tostring(model:GetAttribute("Tier") or model.Name)
                if position then
                    local score = (position - root.Position).Magnitude
                    if settings.Priority == "Rarest" or settings.Priority == "Rarest First" then
                        if tier:find("Golden") or tier:find("Radiant") then score -= 400
                        elseif tier:find("Purple") or tier:find("Amethyst") then score -= 200 end
                    end
                    if (next(settings.Species) == nil or settings.Species[model.Name] or settings.Species[tier])
                        and (not bestScore or score < bestScore) then best, bestScore = model, score end
                end
            end
        end
        if best then break end
    end
    if best then
        local position = utils.worldPosition(best)
        if position and (position - root.Position).Magnitude > 6 then
            utils.flyTo(position, utils.route, settings.Speed)
        end
        if humanoid then humanoid.WalkSpeed = settings.Speed end
        pcall(function() character:PivotTo(CFrame.lookAt(root.Position, position)) end)
        return "Catching a butterfly"
    end
    if settings.TradeUp then pcall(utils.net, "RF/Butterflies/AskTradeUp", "ButterflyMachine", "Green") end
    if settings.Essence then pcall(utils.net, "RF/Butterflies/AskCraftEssence", "MutationShrine") end
    return "Waiting for butterflies"
end

function utils.captureEgg()
    local settings = utils.settings.capture
    if services.Workspace:GetAttribute("Event_CaptureTheEgg") ~= true and services.Workspace:GetAttribute("Event_CaptureTheEggGameplay") ~= true then
        return "Waiting for Capture The Egg"
    end
    local uid = services.Workspace:GetAttribute("Event_CaptureTheEggUid")
    if not uid then return "Waiting for the event egg" end
    local row = utils.fieldRecord(uid)
    if not row then return "Waiting for the event egg" end
    if row.CarrierUserId == utils.player.UserId then
        local _, _, root = utils.character()
        if root then
            local nearest, nearestDistance
            for _, player in ipairs(services.Players:GetPlayers()) do
                if player ~= utils.player and player.Character then
                    local theirRoot = player.Character:FindFirstChild("HumanoidRootPart")
                    if theirRoot then
                        local distance = (theirRoot.Position - root.Position).Magnitude
                        if not nearestDistance or distance < nearestDistance then nearest, nearestDistance = theirRoot, distance end
                    end
                end
            end
            local destination = root.Position
            if nearest and nearestDistance < settings.KeepAway then
                local away = (root.Position - nearest.Position).Unit
                destination = root.Position + away * (settings.KeepAway - nearestDistance + 12)
            end
            destination = Vector3.new(destination.X, root.Position.Y + settings.Height, destination.Z)
            utils.flyTo(destination, utils.route, 220)
            local _, humanoid = utils.character()
            if humanoid then humanoid.WalkSpeed = 220 end
        end
        return "Holding the event egg"
    end
    if not row.CarrierUserId or settings.Take then
        local position = utils.eggInfo(uid, row) and utils.eggInfo(uid, row).Position
        if position then
            utils.flyTo(position + Vector3.new(0, 3, 0), utils.route, 400)
            local slot = utils.call(utils.modules.slotIdentity.LooksLikeFirstAreaUid, uid)
                and utils.call(utils.modules.slotIdentity.SlotKey, row.AreaId, row.NestId) or nil
            utils.grab(uid, slot)
            return "Taking the event egg"
        end
    end
    return "Chasing the event egg holder"
end

function utils.banjo()
    local save = utils.save()
    if save.EnchantedTreeUnlocked ~= true then return "Enchanted Tree is locked" end
    local state = utils.banjoState or {}
    utils.banjoState = state
    if state.Solved then
        local success = pcall(utils.net, "RF/BanjoCricket/AskClaim")
        state.Solved = false
        return success and "Claimed the Banjo Cricket reward" or "Waiting to claim Banjo Cricket"
    end
    if type(state.Notes) ~= "table" or #state.Notes == 0 then return "Waiting for the Banjo sequence" end
    local mushrooms = {}
    for _, model in ipairs(services.CollectionService:GetTagged("BanjoCricketMushroom")) do
        local index = tonumber(model:GetAttribute("MushroomIndex"))
        if index then mushrooms[index] = model:FindFirstChild("Hitbox") or model:FindFirstChild("Hitbox Part") or model end
    end
    local played = 0
    for _, note in ipairs(state.Notes) do
        local mushroom = mushrooms[note]
        if mushroom then
            local position = utils.worldPosition(mushroom)
            if position then
                utils.flyTo(position + Vector3.new(0, 2, 0), utils.route, 400)
                local prompt = mushroom:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt and type(fireproximityprompt) == "function" then
                    pcall(function() prompt.HoldDuration = 0 end)
                    pcall(fireproximityprompt, prompt)
                end
                pcall(utils.net, "RE/BanjoCricket/Aim", note)
                played += 1
                task.wait(0.35)
            end
        end
    end
    state.Notes = {}
    return played > 0 and ("Played " .. played .. " Banjo notes") or "Banjo mushrooms are not loaded"
end

function utils.wisp()
    local save = utils.save()
    local state = save.WispCompanion or {}
    if not state.Unlocked then return "Wisp is locked on this account" end
    if not state.Accepted then
        local speedPower = tonumber(save.SpeedPower) or 0
        if speedPower < 50000000000 then
            return string.format("Needs 50B Speed Power (you have %.2fB)", speedPower / 1000000000)
        end
        local world = services.Workspace:FindFirstChild("World")
        local build = world and world:FindFirstChild("Build")
        local forest = build and build:FindFirstChild("EnchantedForestZone")
        local spawn = forest and forest:FindFirstChild("WispSpawn")
        if spawn then
            utils.flyTo(utils.worldPosition(spawn) + Vector3.new(0, 3, 0), utils.route, 400)
        end
        local success, result = pcall(utils.net, "RF/WispCompanion/Request", "Accept")
        return success and "Wisp accepted" or tostring(result)
    end
    local stage = tonumber(state.Stage) or 1
    local stageCount = tonumber(utils.modules.wisp.StageCount) or 4
    if stage >= stageCount then
        local world = services.Workspace:FindFirstChild("World")
        local build = world and world:FindFirstChild("Build")
        local forest = build and build:FindFirstChild("EnchantedForestZone")
        local props = forest and forest:FindFirstChild("Zone13Props")
        local tree = props and props:FindFirstChild("EnchantedTree")
        local anchor = tree and tree:FindFirstChild("WispAnchor")
        if anchor then utils.flyTo(utils.worldPosition(anchor) + Vector3.new(0, 3, 0), utils.route, 400) end
        local success, result = pcall(utils.net, "RF/WispCompanion/Request", "Return")
        return success and "Wisp returned" or tostring(result)
    end
    local count = 0
    for _, quest in ipairs(utils.modules.wisp.List) do
        if not (state.Claimed or {})[quest.Id] and (state.Progress or {})[quest.Id] and (state.Progress or {})[quest.Id] >= quest.Target then
            utils.net("RF/WispCompanion/Request", "Claim", quest.Id)
            count += 1
            task.wait(0.5)
        end
    end
    return count > 0 and (count .. " Wisp quests claimed") or "Waiting for Wisp quest progress"
end
function utils.remember(instance, property, value)
    utils.originals[instance] = utils.originals[instance] or {}
    if utils.originals[instance][property] == nil then utils.originals[instance][property] = instance[property] end
    instance[property] = value
end

function utils.restore(property)
    for instance, properties in pairs(utils.originals) do
        if properties[property] ~= nil then
            if instance.Parent then pcall(function() instance[property] = properties[property] end) end
            properties[property] = nil
        end
    end
end

function utils.mark(key, model, text, color, distance, size, highlight)
    if not model or not model:IsA("Model") then return end
    local marker = utils.markers[key]
    if marker and marker.Model ~= model then marker.Highlight:Destroy(); marker.Gui:Destroy(); utils.markers[key] = nil; marker = nil end
    if not marker then
        local highlightInstance = Instance.new("Highlight")
        highlightInstance.Name = "Highlight"
        highlightInstance.Adornee = model
        highlightInstance.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlightInstance.FillTransparency = 0.82
        highlightInstance.OutlineColor = color
        highlightInstance.FillColor = color
        highlightInstance.Parent = utils.visualFolder
        local gui = Instance.new("BillboardGui")
        gui.Name = "Label"
        gui.Adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
        gui.Size = UDim2.fromOffset(250, 52)
        gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
        gui.AlwaysOnTop = true
        gui.LightInfluence = 0
        gui.Parent = utils.visualFolder
        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
        label.BackgroundTransparency = 0.25
        label.Font = Enum.Font.GothamMedium
        label.TextSize = 13
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeTransparency = 0.6
        label.TextWrapped = true
        label.Parent = gui
        marker = {Model = model, Highlight = highlightInstance, Gui = gui, Label = label}
        utils.markers[key] = marker
    end
    marker.Highlight.Enabled = highlight ~= false
    local scale = (utils.settings.visuals.Size or 75) / 75
    marker.Gui.Size = UDim2.fromOffset(250 * scale, 52 * scale)
    marker.Gui.MaxDistance = distance or utils.settings.visuals.Distance
    marker.Gui.StudsOffsetWorldSpace = Vector3.new(0, (size or 4), 0)
    marker.Label.Text = text
    marker.Seen = utils.visualRevision
end

function utils.mutationNames(row)
    local values = {}
    if type(row.Mutations) == "table" then
        for name, enabled in pairs(row.Mutations) do
            if type(name) == "string" and enabled ~= false then table.insert(values, name)
            elseif type(enabled) == "string" then table.insert(values, enabled) end
        end
    elseif type(row.Mutations) == "string" then
        for name in row.Mutations:gmatch("[^,]+") do table.insert(values, name:match("^%s*(.-)%s*$")) end
    end
    if row.BaseMutation and row.BaseMutation ~= "Normal" then table.insert(values, row.BaseMutation) end
    return values
end

function utils.eggInfoText(info, row)
    local infoSettings = utils.settings.visuals.Info
    local lines = {}
    local chosen = {}
    if next(infoSettings) == nil then
        chosen = {Name = true, Rarity = true, Value = true}
    else
        chosen = infoSettings
    end
    local parts = {}
    local mutations = utils.mutationNames(row)
    if chosen.Name then table.insert(parts, info.Category) end
    if chosen.Rarity then table.insert(parts, info.Rarity) end
    if chosen.Mutation then table.insert(parts, #mutations > 0 and table.concat(mutations, ",") or "Normal") end
    if chosen.Value then table.insert(parts, string.format("$%.0f/s", info.Income)) end
    if chosen.Weight then table.insert(parts, string.format("%.1f kg", info.Weight)) end
    if chosen.Size then table.insert(parts, string.format("x%.2f", info.Scale)) end
    if chosen.Sell then table.insert(parts, string.format("$%.0f", info.Value)) end
    if chosen.Distance then table.insert(parts, string.format("%.0f st", info.Distance or 0)) end
    if chosen.Area then table.insert(parts, tostring(row.AreaId or "?")) end
    if chosen.State then table.insert(parts, tostring(row.State or "?")) end
    table.insert(lines, table.concat(parts, " | "))
    if chosen.Mutation and #mutations > 0 then table.insert(lines, table.concat(mutations, ", ")) end
    return table.concat(lines, "\n")
end

function utils.esp()
    utils.visualRevision = (utils.visualRevision or 0) + 1
    local _, _, root = utils.character()
    if not root then return "Waiting for character" end
    local settings = utils.settings.visuals
    if settings.Eggs then
        local snapshots = {}
        table.insert(snapshots, {Rows = utils.call(utils.modules.eggs.ReadFieldEggs).Records or {}, Folder = services.Workspace:FindFirstChild("AreaEggSlotsClient"), Wild = true})
        local owners = {}
        if settings.OwnBase then table.insert(owners, utils.player.UserId) end
        if settings.OtherBase then for _, player in ipairs(services.Players:GetPlayers()) do if player ~= utils.player then table.insert(owners, player.UserId) end end end
        for _, userId in ipairs(owners) do
            table.insert(snapshots, {Rows = utils.call(utils.modules.eggs.ReadOwnerEggs, userId), Folder = services.Workspace:FindFirstChild("PlacedEggRenders"), Owner = userId})
        end
        for _, snapshot in ipairs(snapshots) do
            for key, row in pairs(snapshot.Rows) do
                local uid = row.Uid or key
                local info = utils.eggInfo(uid, row)
                local model = snapshot.Folder and snapshot.Folder:FindFirstChild(snapshot.Wild and tostring(uid) or tostring(snapshot.Owner) .. "_" .. tostring(uid))
                if info and info.Position and model and model:IsA("Model") then
                    info.Distance = (model:GetPivot().Position - root.Position).Magnitude
                    local rarityOk = settings.MinRarity == "Any" or info.Rank >= utils.rarityRank(settings.MinRarity)
                    if info.Distance <= settings.Distance and rarityOk and (settings.MinValue <= 0 or info.Income >= settings.MinValue)
                        and utils.matches(settings.Rarities, info.Rarity) and utils.mutated(settings.Mutations, row) then
                        local color = utils.modules.rarities.Rarities[info.Rarity] and utils.modules.rarities.Rarities[info.Rarity].Color or Color3.fromRGB(255, 255, 255)
                        utils.mark("egg:" .. tostring(uid), model, utils.eggInfoText(info, row), color, settings.Distance, 4, settings.Highlight)
                    end
                end
            end
        end
    end
    if settings.Guards then
        local world = services.Workspace:FindFirstChild("World") or services.Workspace:FindFirstChild("__OBJECTS")
        local areas = world and world:FindFirstChild("Areas")
        local guardAreas = areas and areas:FindFirstChild("GuardAreas")
        for _, area in ipairs(guardAreas and guardAreas:GetChildren() or {}) do
            for _, model in ipairs(area:GetChildren()) do
                if model:IsA("Model") and model.Name == "Guard" then
                    local position = model:GetPivot().Position
                    if (position - root.Position).Magnitude <= settings.Distance then
                        local state = tostring(model:GetAttribute("GuardState") or "Guard")
                        local target = model:GetAttribute("TargetPlayer")
                        if state == "Chasing" and target then
                            local name = target == utils.player.UserId and "You" or tostring(target)
                            state = "Chasing " .. name
                        end
                        utils.mark("guard:" .. model:GetFullName(), model, area.Name .. " Guard\n" .. state, Color3.fromRGB(255, 120, 100), settings.Distance, 6, true)
                    end
                end
            end
        end
    end
    if settings.Players then
        for _, player in ipairs(services.Players:GetPlayers()) do
            if player ~= utils.player then
                local character = player.Character
                local head = character and character:FindFirstChild("Head")
                if head and character:FindFirstChild("HumanoidRootPart") then
                    local tool = character:FindFirstChildOfClass("Tool")
                    local info = player.DisplayName .. " (@" .. player.Name .. ")"
                    if tool then info ..= "\n" .. tool.Name end
                    utils.mark("player:" .. player.UserId, character, info, Color3.fromRGB(72, 207, 255), settings.Distance, 5, true)
                end
            end
        end
    end
    for key, marker in pairs(utils.markers) do
        if marker.Seen ~= utils.visualRevision or not marker.Model.Parent then
            marker.Highlight:Destroy(); marker.Gui:Destroy(); utils.markers[key] = nil
        end
    end
    return "ESP active"
end

function utils.eggHolders()
    local holders = {}
    local success, result = pcall(utils.call, utils.modules.eggs.ReadFieldEggs)
    if not success then return holders end
    for _, row in pairs(result.Records or {}) do
        if row.State == "Carried" and row.CarrierUserId then
            holders[row.CarrierUserId] = row.Uid
        end
    end
    return holders
end

function utils.combatTarget()
    local mode = utils.settings.combat.Mode
    if mode == "Off" then return end
    local _, _, root = utils.character()
    if not root then return end
    local range = 18
    if services.Workspace:GetAttribute("DragonEggEventActive") == true then range *= 2.5 end
    if services.Workspace:GetAttribute("PvPDisabled") == true then return end
    local best, bestDistance
    local holders = mode == "Egg Holders" and utils.eggHolders() or nil
    for _, player in ipairs(services.Players:GetPlayers()) do
        if player ~= utils.player and player.Character then
            local character = player.Character
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local theirRoot = character:FindFirstChild("HumanoidRootPart")
            if humanoid and theirRoot and humanoid.Health > 0 then
                local allowed = true
                if mode == "Specific Player" and utils.settings.combat.Target ~= "" and player.Name ~= utils.settings.combat.Target then allowed = false end
                if holders and not holders[player.UserId] then allowed = false end
                if allowed then
                    local distance = (theirRoot.Position - root.Position).Magnitude
                    if distance <= range + (mode == "Hit Aura" and 24 or 0) and (not bestDistance or distance < bestDistance) then
                        best, bestDistance = player, distance
                    end
                end
            end
        end
    end
    return best, bestDistance
end

function utils.combatTick()
    local settings = utils.settings.combat
    if settings.Mode == "Off" then return end
    local target, distance = utils.combatTarget()
    if not target then return "No target in range" end
    local character, humanoid, root = utils.character()
    if not root then return "Wait for character" end
    local theirRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not theirRoot then return "Target has no root" end
    local velocity = theirRoot.AssemblyLinearVelocity or Vector3.zero
    local predicted = theirRoot.Position + velocity * (settings.Lead / 1000)
    local offset = predicted - root.Position
    local direction = offset.Magnitude > 0 and offset.Unit or Vector3.new(0, 0, -1)
    local right = Vector3.new(-direction.Z, 0, direction.X).Unit
    local sweep = math.sin(os.clock() * 2 * math.pi / 1.1) * (settings.Sweep / 100) * 2.5
    local goal = predicted + right * sweep
    offset = goal - root.Position
    if offset.Magnitude > 8 then
        local step = offset.Unit * math.min(offset.Magnitude, math.min(settings.Speed, settings.MaxSpeed) * 0.1)
        pcall(function() character:PivotTo(CFrame.lookAt(root.Position + step, goal)) end)
        root.AssemblyLinearVelocity = Vector3.zero
    end
    local tool = utils.findBat()
    if tool then
        pcall(function() tool:Activate() end)
        local token = string.format("%d:%d:%d", utils.player.UserId, math.floor(settings.Sweep), math.floor(services.Workspace:GetServerTimeNow() * 1000))
        pcall(utils.net, "RE/BatSwing/Trigger", target, token)
    end
    return "Hit " .. target.Name .. string.format(" | %.0f studs", distance or 0)
end

function utils.applyCharacter()
    local settings = utils.settings.player
    if not (settings.SpeedEnabled or settings.JumpEnabled or settings.AntiRagdoll or settings.AntiVoid or settings.Invisibility) then return end
    local character, humanoid, root = utils.character()
    if not humanoid then return end
    if settings.SpeedEnabled and not utils.moving then utils.remember(humanoid, "WalkSpeed", settings.Speed) end
    if settings.JumpEnabled then
        utils.remember(humanoid, "UseJumpPower", true)
        utils.remember(humanoid, "JumpPower", utils.moving and math.min(50, settings.JumpPower) or settings.JumpPower)
    end
    if settings.AntiRagdoll then
        local state = humanoid:GetState()
        if state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.Physics or state == Enum.HumanoidStateType.FallingDown then
            pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            humanoid.PlatformStand = false
        end
    end
    if settings.AntiVoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then humanoid.Health = humanoid.MaxHealth end
    if settings.Invisibility and root then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then part.LocalTransparencyModifier = 1 end
        end
    elseif not settings.Invisibility then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") and part.LocalTransparencyModifier == 1 then part.LocalTransparencyModifier = 0 end
        end
    end
end

function utils.antiTrap()
    local enabled = utils.settings.player.AntiTrap
    if not enabled and not utils.antiTrapWasEnabled then return end
    utils.antiTrapWasEnabled = enabled
    for _, instance in ipairs(services.CollectionService:GetTagged("PlacedTrap")) do
        local owner = instance:GetAttribute("Owner")
        if enabled and owner ~= utils.player.Name then
            for _, part in ipairs(instance:GetDescendants()) do
                if part:IsA("BasePart") then utils.remember(part, "CanTouch", false) end
            end
        end
    end
    if not enabled then utils.restore("CanTouch") end
end

function utils.serverHop(mode)
    assert(not utils.hopping, "A server hop is already pending")
    utils.hopping = true
    local success, result = pcall(function()
        local cursor, servers = "", {}
        local base = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder="
            .. (mode == "Most Players" and "Desc" or "Asc") .. "&excludeFullGames=true&limit=100"
        for _ = 1, mode == "Least Players" and 3 or 6 do
            local url = base .. (cursor ~= "" and "&cursor=" .. services.HttpService:UrlEncode(cursor) or "")
            local response = services.HttpService:JSONDecode(game:HttpGet(url))
            for _, server in ipairs(response.data or {}) do
                if server.id ~= game.JobId and not utils.settings.server.Visited[server.id] and server.playing < server.maxPlayers then
                    table.insert(servers, server)
                end
            end
            cursor = response.nextPageCursor
            if not cursor then break end
        end
        assert(#servers > 0, "No unvisited server with a free slot was found")
        table.sort(servers, function(a, b)
            if mode == "Most Players" then return a.playing > b.playing end
            return a.playing < b.playing
        end)
        local selected = mode == "Random" and servers[math.random(1, #servers)] or servers[1]
        utils.settings.server.Visited[selected.id] = true
        services.TeleportService:TeleportToPlaceInstance(game.PlaceId, selected.id, utils.player)
        return "Joining server"
    end)
    if not success then utils.hopping = false; error(result, 0) end
    return result
end

function utils.applyFpsCap()
    local cap = utils.settings.performance.FpsCap
    if utils.settings.performance.Disable3D then cap = math.min(cap, 40) end
    if type(setfpscap) == "function" then pcall(setfpscap, cap) end
end

function utils.set3d(enabled)
    local backdrop = utils.renderBackdrop
    if type(services.RunService.Set3dRenderingEnabled) == "function" then pcall(function() services.RunService:Set3dRenderingEnabled(enabled) end) end
    if enabled then
        if backdrop then backdrop:Destroy(); utils.renderBackdrop = nil end
    else
        if not backdrop then
            local gui = Instance.new("ScreenGui")
            gui.Name = "Overlay"
            gui.IgnoreGuiInset = true
            gui.ResetOnSpawn = false
            gui.DisplayOrder = -1000
            local frame = Instance.new("Frame")
            frame.Size = UDim2.fromScale(1, 1)
            frame.BorderSizePixel = 0
            frame.BackgroundColor3 = utils.settings.performance.Background == "Black" and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
            frame.Parent = gui
            local parent = gethui and gethui() or utils.player:FindFirstChildOfClass("PlayerGui") or services.StarterGui
            gui.Parent = parent
            utils.renderBackdrop = gui
        end
    end
    utils.applyFpsCap()
end

function utils.setOptimizer(enabled)
    local saved = utils.optimizerSaved
    if enabled then
        if saved then return end
        saved = {}
        utils.optimizerSaved = saved
        saved.Lighting = {
            GlobalShadows = services.Lighting.GlobalShadows,
            ShadowSoftness = services.Lighting.ShadowSoftness,
            FogEnd = services.Lighting.FogEnd,
            Technology = services.Lighting.Technology
        }
        services.Lighting.GlobalShadows = false
        services.Lighting.ShadowSoftness = 0
        services.Lighting.FogEnd = 9e9
        local terrain = services.Workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            saved.TerrainDecoration = terrain.Decoration
            terrain.Decoration = false
        end
        local count = 0
        for _, instance in ipairs(services.Workspace:GetDescendants()) do
            count += 1
            if count % 500 == 0 then task.wait() end
            if instance:IsA("ParticleEmitter") then saved[instance] = {Enabled = instance.Enabled}; instance.Enabled = false
            elseif instance:IsA("Trail") or instance:IsA("Beam") then saved[instance] = {Enabled = instance.Enabled}; instance.Enabled = false
            elseif instance:IsA("PointLight") or instance:IsA("SpotLight") or instance:IsA("SurfaceLight") then saved[instance] = {Enabled = instance.Enabled}; instance.Enabled = false
            elseif instance:IsA("Decal") or instance:IsA("Texture") then saved[instance] = {Transparency = instance.Transparency}; instance.Transparency = 1
            elseif instance:IsA("MeshPart") then saved[instance] = {TextureID = instance.TextureID, CastShadow = instance.CastShadow}; instance.TextureID = ""; instance.CastShadow = false
            elseif instance:IsA("BasePart") then saved[instance] = {CastShadow = instance.CastShadow}; instance.CastShadow = false
            elseif instance:IsA("PostEffect") then saved[instance] = {Enabled = instance.Enabled}; instance.Enabled = false end
        end
    elseif saved then
        for instance, value in pairs(saved) do
            if typeof(instance) == "Instance" and instance.Parent then
                for property, original in pairs(value) do pcall(function() instance[property] = original end) end
            end
        end
        local lighting = saved.Lighting
        if lighting then
            services.Lighting.GlobalShadows = lighting.GlobalShadows
            services.Lighting.ShadowSoftness = lighting.ShadowSoftness
            services.Lighting.FogEnd = lighting.FogEnd
        end
        local terrain = services.Workspace:FindFirstChildOfClass("Terrain")
        if terrain and saved.TerrainDecoration ~= nil then terrain.Decoration = saved.TerrainDecoration end
        utils.optimizerSaved = nil
    end
end

function utils.antiAfk()
    if utils.settings.performance.AntiAfk then
        pcall(function()
            local virtualUser = game:GetService("VirtualUser")
            virtualUser:CaptureController()
            virtualUser:ClickButton2(Vector2.new())
        end)
    end
end
function utils.minigameEgg()
    local events = {{Flag = "Event_RedLightGreenLight", Prefix = "RLGL", Name = "Red Light Green Light"}, {Flag = "Event_TrexRun", Prefix = "TrexRun", Name = "T-Rex Run"}}
    for _, event in ipairs(events) do
        local position = services.Workspace:GetAttribute(event.Prefix .. "_EggPosition")
        local active = services.Workspace:GetAttribute(event.Flag) == true or typeof(position) == "Vector3"
        if active then
            if typeof(position) ~= "Vector3" then return event.Name .. ": waiting for the egg to land" end
            local snapshot = utils.call(utils.modules.eggs.ReadFieldEggs)
            local target
            for _, row in pairs(snapshot.Records or {}) do
                if row.State ~= "Claimed" and typeof(row.BottomCFrame) == "CFrame" then
                    local distance = (row.BottomCFrame.Position - position).Magnitude
                    if distance <= 20 and (not target or distance < target.Distance) then target = {Uid = row.Uid, Row = row, Distance = distance} end
                end
            end
            if target then
                local record = utils.eggInfo(target.Uid, target.Row)
                if record and record.Position then
                    utils.flySafe(record.Position + Vector3.new(0, 3, 0), utils.route, 120)
                    local slot = utils.call(utils.modules.slotIdentity.LooksLikeFirstAreaUid, target.Uid)
                        and utils.call(utils.modules.slotIdentity.SlotKey, target.Row.AreaId, target.Row.NestId) or nil
                    utils.grab(target.Uid, slot)
                    return event.Name .. ": grabbing the minigame egg"
                end
            end
            utils.flySafe(position + Vector3.new(0, 3, 0), utils.route, 120)
            return event.Name .. ": moving to the minigame egg"
        end
    end
    return "No minigame event is active"
end

function utils.findPath(path)
    local instance = services.ReplicatedStorage
    for part in tostring(path):gmatch("[^.]+") do
        instance = instance and instance:FindFirstChild(part)
    end
    return instance
end

function utils.loadModules()
    for name, path in pairs({
        remotes = "Shared.Remotes",
        save = "Shared.Save",
        eggs = "Client.EggState",
        plots = "Client.PlotState",
        roster = "Client.AssetRoster",
        assets = "Data.Assets",
        rarities = "Data.Rarity",
        areas = "Data.Areas",
        trails = "Data.Trails",
        bases = "Data.Bases",
        treadmills = "Data.Treadmills",
        eggRecords = "Shared.Util.EggRecords",
        assetItems = "Shared.Util.AssetItems",
        earnings = "Shared.Util.AssetEarnings",
        slotIdentity = "Shared.Util.AreaEggSlotIdentity",
        mutations = "Shared.Modules.Mutations",
        wisp = "Data.WispQuests"
    }) do
        local module = utils.findPath(path)
        if not module or not utils.load(name, module) then
            utils.message("Data", "Could not load " .. name .. "; rejoin and rerun")
            return false
        end
    end
    local optional = {
        scramble = "Data.ScrambleTradeIn",
        gears = "Data.Gears",
        halloweenPets = "Data.HalloweenPets",
        ragdoll = "Shared.Modules.Ragdoll",
        areaCycle = "Data.AreaEggResetCycle",
        areaWall = "Client.AreaEggResetWall"
    }
    for name, path in pairs(optional) do
        local module = utils.findPath(path)
        if module then
            local success, result = pcall(require, module)
            utils.identityReset()
            if success then utils.modules[name] = result end
        end
    end
    utils.message("Data", "Loaded")
    return true
end

function utils.buildOptions()
    local options = {Rarities = utils.keys(utils.modules.rarities.Rarities), Species = utils.keys(utils.modules.assets.Directory), Areas = {}, Mutations = {"Normal"}, Specific = {}, SpecificMap = {}, RarityLabels = {"Any"}, RarityRank = {}, RarityLabelMap = {["Any"] = "Any"}}
    for name in pairs(utils.call(utils.modules.mutations.Ids)) do table.insert(options.Mutations, name) end
    table.sort(options.Mutations)
    for _, row in pairs(utils.call(utils.modules.eggs.ReadFieldEggs).Records or {}) do
        if row.AreaId and not table.find(options.Areas, row.AreaId) then table.insert(options.Areas, row.AreaId) end
    end
    table.sort(options.Areas)
    for _, name in ipairs(options.Rarities) do
        local config = utils.modules.rarities.Rarities[name]
        if config then
            local label = tostring(config.Rank) .. " - " .. tostring(config.DisplayName or name)
            table.insert(options.RarityLabels, label)
            options.RarityRank[name] = config.Rank
            options.RarityLabelMap[label] = name
        end
    end
    options.RarityChoices = {"Any"}
    options.RarityChoicesOff = {"Off"}
    for _, name in ipairs(options.Rarities) do
        table.insert(options.RarityChoices, name)
        table.insert(options.RarityChoicesOff, name)
    end
    local used = {}
    for category, config in pairs(utils.modules.assets.Directory) do
        local rarity = config.Rarity and (config.Rarity.DisplayName or config.Rarity._id) or "?"
        local label = string.format("%s [%s]", config.DisplayName or category, rarity)
        if used[label] then label = label .. " (" .. tostring(category) .. ")" end
        used[label] = true
        table.insert(options.Specific, label)
        options.SpecificMap[label] = category
    end
    table.sort(options.Specific)
    options.Trails = utils.keys(utils.modules.trails.Directory)
    options.LabBanners = {}
    local scramble = utils.modules.scramble
    if scramble then
        for id, banner in pairs(scramble.Banners or {}) do
            table.insert(options.LabBanners, tostring(banner.DisplayName or id))
        end
        table.sort(options.LabBanners)
    end
    options.PlayerNames = {}
    options.CategoryByLower = {}
    for category in pairs(utils.modules.assets.Directory) do
        options.CategoryByLower[tostring(category):lower()] = tostring(category)
    end
    for _, player in ipairs(services.Players:GetPlayers()) do
        if player ~= utils.player then table.insert(options.PlayerNames, player.Name) end
    end
    table.sort(options.PlayerNames)
    utils.options = options
end

function utils.multiSpecific(tab, text, settings, key, flag)
    if #utils.options.Specific == 0 then utils.options.Specific = {"None"} end
    local selected = {}
    for category, enabled in pairs(settings[key] or {}) do
        if enabled then
            for label, mapped in pairs(utils.options.SpecificMap) do
                if mapped == category then table.insert(selected, label) end
            end
        end
    end
    table.sort(selected)
    return createControl(tab, "MultiDropdown", {
        Name = text,
        NameID = translateID(text),
        Options = utils.options.Specific,
        OptionsID = optionsID(utils.options.Specific),
        Default = selected,
        Flag = flag,
        Searchable = true,
        Callback = function(values)
            if type(values) ~= "table" then return end
            table.clear(settings[key])
            for _, label in pairs(values) do
                local category = utils.options.SpecificMap[label]
                if category then settings[key][category] = true end
            end
        end,
    })
end

function utils.rarityLabel(name)
    if name == "Any" or name == "Off" then return name end
    for label, mapped in pairs(utils.options.RarityLabelMap) do
        if mapped == name then return label end
    end
    return "Any"
end

function utils.buildFarm()
    utils.section(tabs.farm, "Auto Steal")
    utils.label(tabs.farm, "Steal", "Off")
    utils.job(tabs.farm, "Auto Steal", "Steal", 2, utils.steal, utils.stop)
    utils.action(tabs.farm, "Steal Egg", "Steal", utils.steal)
    utils.action(tabs.farm, "Steal Rarest Egg", "Steal", function() return utils.steal("Best Rarity", true) end)
    utils.action(tabs.farm, "Preview Target", "Steal", function()
        local target = utils.fieldEggs()[1]
        assert(target, "No eggs match your filters")
        utils.selection.Target = target.Uid
        return string.format("%s | %s | %.2f kg | %.0f studs", target.Category, target.Rarity, target.Weight, target.Distance)
    end)

    utils.section(tabs.farm, "Target Filters")
    utils.dropdown(tabs.farm, "Steal Priority", utils.settings.eggs, "Priority", {"Highest Value", "Best Rarity", "Biggest Weight", "Best Mutation", "Lowest Value", "Closest"}, "Eggs.Priority")
    tabs.farm.minRarity = utils.dropdown(tabs.farm, "Minimum Rarity", utils.settings.eggs, "MinRarity", utils.options.RarityChoices, "Eggs.MinRarity")
    utils.multi(tabs.farm, "Rarities", utils.settings.eggs, "Rarities", utils.options.Rarities, "Eggs.Rarities")
    utils.multi(tabs.farm, "Areas", utils.settings.eggs, "Areas", utils.options.Areas, "Eggs.Areas")
    utils.multi(tabs.farm, "Mutations", utils.settings.eggs, "Mutations", utils.options.Mutations, "Eggs.Mutations")
    utils.textSet(tabs.farm, "Species (comma separated)", utils.settings.eggs, "Species", "Eggs.Species")
    utils.textSet(tabs.farm, "Target Specific Eggs (categories)", utils.settings.eggs, "Specific", "Eggs.Specific")
    utils.multi(tabs.farm, "Target Areas", utils.settings.eggs, "TargetAreas", utils.options.Areas, "Eggs.TargetAreas")
    utils.number(tabs.farm, "Minimum Weight (kg)", utils.settings.eggs, "MinWeight", "Eggs.MinWeight")
    utils.number(tabs.farm, "Minimum Income /s", utils.settings.eggs, "MinValue", "Eggs.MinValue")
    utils.toggle(tabs.farm, "Drop At Safe Zone", utils.settings.eggs, "SafeZone", "Eggs.SafeZone")
    utils.toggle(tabs.farm, "Wait For Night Reset", utils.settings.eggs, "NightWait", "Eggs.NightWait")
    utils.toggle(tabs.farm, "Skip Guarded Eggs", utils.settings.eggs, "AntiGuard", "Eggs.AntiGuard")
    utils.toggle(tabs.farm, "Steal Missing Index Eggs", utils.settings.eggs, "Index", "Eggs.Index")
    utils.toggle(tabs.farm, "Steal Missing Lab Eggs", utils.settings.eggs, "Lab", "Eggs.Lab")

    utils.section(tabs.farm, "Travel")
    utils.dropdown(tabs.farm, "Travel Method", utils.settings.travel, "Mode", {"Walk", "Tween", "Step"}, "Travel.Mode")
    utils.slider(tabs.farm, "Travel Speed", utils.settings.travel, "Speed", 20, 500, 5, "Travel.Speed")
    utils.action(tabs.farm, "Drop Carried Egg", "Steal", function() utils.drop(); return "Egg dropped" end)
    utils.action(tabs.farm, "Return Home", "Steal", function()
        utils.stop()
        assert(utils.home(), "Return route cancelled")
        return "At your plot"
    end)
    utils.action(tabs.farm, "Stop Route", "Steal", function() utils.stop(); return "Stopped" end)

    utils.section(tabs.farm, "Auto Place")
    utils.label(tabs.farm, "Place", "Off")
    utils.job(tabs.farm, "Auto Place Egg", "Place", 3, utils.place, utils.stop)
    utils.action(tabs.farm, "Place Inventory", "Place", utils.place)
    utils.dropdown(tabs.farm, "Place Rule", utils.settings.place, "Mode", {"Always", "Steal Idle", "After Steal", "Night Only"}, "Place.Mode")
    utils.dropdown(tabs.farm, "Place Order", utils.settings.place, "Order", {"Highest Value", "Biggest Size", "Smallest Size", "Backpack Order"}, "Place.Order")
    utils.multi(tabs.farm, "Place Rarities", utils.settings.place, "Rarities", utils.options.Rarities, "Place.Rarities")
    utils.textSet(tabs.farm, "Place Specific Eggs (categories)", utils.settings.place, "Specific", "Place.Specific")
    utils.number(tabs.farm, "Minimum Place Income /s", utils.settings.place, "MinValue", "Place.MinValue")
    utils.number(tabs.farm, "Minimum Place Weight", utils.settings.place, "MinWeight", "Place.MinWeight")
    utils.slider(tabs.farm, "Place Spacing", utils.settings.place, "Spacing", 2, 16, 1, "Place.Spacing")

    utils.section(tabs.farm, "Auto Hatch")
    utils.slider(tabs.farm, "Hatch Delay", utils.settings.hatch, "Delay", 0, 10, 0.1, "Hatch.Delay")
    utils.label(tabs.farm, "Hatch", "Off")
    utils.job(tabs.farm, "Auto Hatch", "Hatch", 2, utils.hatch)
    utils.action(tabs.farm, "Hatch Eggs", "Hatch", utils.hatch)

    utils.section(tabs.farm, "Session")
    utils.label(tabs.farm, "Runtime", "Running")
    utils.label(tabs.farm, "Dashboard", "Loading")
    utils.action(tabs.farm, "Stop All Automation", "Runtime", function()
        for key, job in pairs(utils.jobs) do
            if utils.controls[key .. "Switch"] then utils.controls[key .. "Switch"]:Set(false) else job.Enabled = false end
            if job.Thread and coroutine.status(job.Thread) ~= "dead" then
                pcall(task.cancel, job.Thread)
                runtime.Threads[job.Thread] = nil
            end
            job.Thread = nil
            job.Busy = false
        end
        utils.featureOwner = nil
        table.clear(utils.pipeline.Requests)
        utils.cancelPipeline()
        utils.message("Runtime", "Automation stopped")
        return "Stopped"
    end)
end

function utils.buildAutomation()
    utils.section(tabs.automation, "Auto Treadmill")
    utils.label(tabs.automation, "Treadmill", "Off")
    utils.job(tabs.automation, "Auto Treadmill", "Treadmill", 3, function()
        assert(not utils.moving, "Paused during egg automation")
        utils.net("RF/Treadmill/AskWearStill")
        return "On the treadmill"
    end, function() pcall(utils.net, "RF/Treadmill/AskDoff") end)
    utils.slider(tabs.automation, "Treadmill Level Limit", utils.settings.treadmill, "MaxLevel", 1, 100, 1, "Treadmill.MaxLevel")
    utils.label(tabs.automation, "TreadmillUpgrade", "Off")
    utils.job(tabs.automation, "Auto Upgrade Treadmill", "TreadmillUpgrade", 3, utils.upgradeTreadmill)
    utils.action(tabs.automation, "Upgrade Treadmill", "TreadmillUpgrade", utils.upgradeTreadmill)
    utils.label(tabs.automation, "PenUpgrade", "Off")
    utils.job(tabs.automation, "Auto Upgrade Pen", "PenUpgrade", 4, utils.upgradePen)
    utils.action(tabs.automation, "Upgrade Pen", "PenUpgrade", utils.upgradePen)

    utils.section(tabs.automation, "Auto Equip")
    utils.label(tabs.automation, "Equip", "Off")
    utils.job(tabs.automation, "Auto Equip Best", "Equip", function() return utils.settings.pets.Interval end, utils.equipBest)
    utils.action(tabs.automation, "Equip Best", "Equip", utils.equipBest)
    utils.slider(tabs.automation, "Equip Interval", utils.settings.pets, "Interval", 5, 60, 1, "Pets.Interval")

    utils.section(tabs.automation, "Auto Fuse")
    utils.dropdown(tabs.automation, "Maximum Rarity", utils.settings.fuse, "MaxRarity", utils.options.Rarities, "Fuse.MaxRarity")
    utils.textSet(tabs.automation, "Species To Fuse (categories)", utils.settings.fuse, "Species", "Fuse.Species")
    utils.dropdown(tabs.automation, "Fuse Priority", utils.settings.fuse, "Priority", {"Best Rarity", "Highest Value"}, "Fuse.Priority")
    utils.toggle(tabs.automation, "Skip Mutated Pets", utils.settings.fuse, "SkipMutated", "Fuse.SkipMutated")
    utils.toggle(tabs.automation, "Eject Incomplete Slots", utils.settings.fuse, "EjectIncomplete", "Fuse.EjectIncomplete")
    utils.label(tabs.automation, "Fuse", "Off")
    utils.job(tabs.automation, "Auto Fuse", "Fuse", 5, utils.fuse)
    utils.action(tabs.automation, "Fuse Pets", "Fuse", utils.fuse)

    utils.section(tabs.automation, "Auto Favorite")
    utils.dropdown(tabs.automation, "Favorite Rule", utils.settings.favorite, "Rule", {"Match All", "Match Any"}, "Favorite.Rule")
    tabs.automation.favoriteRarity = utils.dropdown(tabs.automation, "Favorite Min Rarity", utils.settings.favorite, "MinRarity", utils.options.RarityChoicesOff, "Favorite.MinRarity")
    local favoriteMutations = table.clone(utils.options.Mutations)
    table.insert(favoriteMutations, 1, "Any Mutation")
    utils.multi(tabs.automation, "Favorite Mutations", utils.settings.favorite, "Mutations", favoriteMutations, "Favorite.Mutations")
    utils.number(tabs.automation, "Favorite Min Income /s", utils.settings.favorite, "Value", "Favorite.Value")
    utils.textSet(tabs.automation, "Always Favorite Species (categories)", utils.settings.favorite, "Always", "Favorite.Always")
    utils.label(tabs.automation, "Favorite", "Off")
    utils.job(tabs.automation, "Auto Favorite", "Favorite", 4, function()
        if not utils.favouriteSettingsActive(utils.settings.favorite) then return "Choose a favorite rule first" end
        return utils.favouritePets(false)
    end)
    utils.action(tabs.automation, "Favorite Pets", "Favorite", function() return utils.favouritePets(false) end)
    utils.job(tabs.automation, "Auto Favorite Equipped", "FavoriteEquipped", 4, function()
        return utils.favouritePets(false, true)
    end)
    utils.job(tabs.automation, "Auto Unfavorite Equipped", "UnfavoriteEquipped", 4, function()
        return utils.favouritePets(true, true)
    end)
    utils.action(tabs.automation, "Unfavorite Equipped Now", "Favorite", function() return utils.favouritePets(true, true) end)

    utils.section(tabs.automation, "Auto Mutation")
    utils.textSet(tabs.automation, "Mutate Target Eggs (categories)", utils.settings.mutation, "Targets", "Mutation.Targets")
    utils.multi(tabs.automation, "Mutations To Use", utils.settings.mutation, "Mutations", {"Fractured", "Scrambled", "Enchanted", "Nitro"}, "Mutation.Mutations")
    tabs.automation.mutationRarity = utils.dropdown(tabs.automation, "Mutate Min Rarity", utils.settings.mutation, "MinRarity", utils.options.RarityChoices, "Mutation.MinRarity")
    utils.number(tabs.automation, "Mutate Min Income /s", utils.settings.mutation, "MinValue", "Mutation.MinValue")
    utils.dropdown(tabs.automation, "Mutate Priority", utils.settings.mutation, "Priority", {"Highest Value", "Best Rarity", "Biggest Size"}, "Mutation.Priority")
    utils.toggle(tabs.automation, "Auto Buy Nitro", utils.settings.mutation, "BuyNitro", "Mutation.BuyNitro")
    utils.label(tabs.automation, "Mutation", "Off")
    utils.job(tabs.automation, "Auto Mutate", "Mutation", 1, function()
        if next(utils.settings.mutation.Mutations) == nil then return "Pick a mutation first" end
        return utils.useMutation()
    end)
    utils.action(tabs.automation, "Apply Mutation", "Mutation", utils.useMutation)


end

function utils.predictorText()
    local owned = utils.call(utils.modules.eggs.ReadOwnerEggs, utils.player.UserId)
    local ready, growing, bag = 0, 0, 0
    for uid, row in pairs(owned) do
        if row.Placement then
            if utils.call(utils.modules.eggs.IsReadyToHatch, uid) then ready += 1 else growing += 1 end
        else
            bag += 1
        end
    end
    return string.format("Eggs: %d | Ready: %d | Growing: %d | In Bag: %d", ready + growing + bag, ready, growing, bag)
end

function utils.labPredictorText()
    local state = utils.labState()
    if not state then return "Lab data unavailable" end
    if state.Unlocked ~= true then return "Lab locked" end
    return string.format("%s | Pity: %s/%s | Free rerolls: %s",
        tostring(state.BannerDisplayName or state.BannerId or "Unknown banner"),
        tostring(state.PityCount or 0), tostring(state.PityThreshold or 0),
        tostring(state.FreeRefreshesRemaining or 0))
end

function utils.fusePredictorText()
    local save = utils.save()
    local groups = {}
    local limit = utils.rarityRank(utils.settings.fuse.MaxRarity)
    for _, item in pairs(save.Inventory or {}) do
        local config = utils.modules.assets.Directory[item.Category]
        if config and config.Rarity.Rank <= limit and not item.InFuse and not item.IsFavorite then
            groups[item.Category] = (groups[item.Category] or 0) + 1
        end
    end
    local ready = 0
    for _, count in pairs(groups) do if count >= 3 then ready += 1 end end
    return ready .. " fuse group(s) ready"
end

function utils.buildInventory()
    utils.section(tabs.inventory, "Sell Eggs")
    utils.dropdown(tabs.inventory, "Sell Egg Rule", utils.settings.sell.Eggs, "Rule", {"Rarity Only", "Value Only", "Rarity And Value", "Rarity Or Value"}, "Sell.Eggs.Rule")
    utils.dropdown(tabs.inventory, "Egg Max Rarity", utils.settings.sell.Eggs, "MaxRarity", {"Off", table.unpack(utils.options.Rarities)}, "Sell.Eggs.MaxRarity")
    utils.number(tabs.inventory, "Egg Sell Income /s", utils.settings.sell.Eggs, "Value", "Sell.Eggs.Value")
    utils.toggle(tabs.inventory, "Keep Mutated Eggs", utils.settings.sell.Eggs, "KeepMutated", "Sell.Eggs.KeepMutated")
    utils.toggle(tabs.inventory, "Keep Halloween Eggs", utils.settings.sell.Eggs, "ProtectHalloween", "Sell.Eggs.ProtectHalloween")
    utils.textSet(tabs.inventory, "Blacklist Sell Eggs (categories)", utils.settings.sell.Eggs, "Blacklist", "Sell.Eggs.Blacklist")
    utils.label(tabs.inventory, "EggSell", "Off")
    utils.job(tabs.inventory, "Auto Sell Eggs", "EggSell", 5, utils.sellEggs)
    utils.action(tabs.inventory, "Sell Eggs Now", "EggSell", utils.sellEggs)

    utils.section(tabs.inventory, "Sell Pets")
    utils.dropdown(tabs.inventory, "Sell Pet Rule", utils.settings.sell.Pets, "Rule", {"Rarity Only", "Value Only", "Rarity And Value", "Rarity Or Value"}, "Sell.Pets.Rule")
    utils.dropdown(tabs.inventory, "Pet Max Rarity", utils.settings.sell.Pets, "MaxRarity", {"Off", table.unpack(utils.options.Rarities)}, "Sell.Pets.MaxRarity")
    utils.number(tabs.inventory, "Pet Sell Income /s", utils.settings.sell.Pets, "Value", "Sell.Pets.Value")
    utils.toggle(tabs.inventory, "Keep Mutated Pets", utils.settings.sell.Pets, "KeepMutated", "Sell.Pets.KeepMutated")
    utils.toggle(tabs.inventory, "Unequip Before Selling", utils.settings.sell.Pets, "Unequip", "Sell.Pets.Unequip")
    utils.textSet(tabs.inventory, "Blacklist Sell Pets (categories)", utils.settings.sell.Pets, "Blacklist", "Sell.Pets.Blacklist")
    utils.slider(tabs.inventory, "Keep Best Pets", utils.settings.sell, "KeepBest", 1, 30, 1, "Sell.KeepBest")
    utils.label(tabs.inventory, "PetSell", "Off")
    utils.job(tabs.inventory, "Auto Sell Pets", "PetSell", 5, utils.sellPets)
    utils.action(tabs.inventory, "Sell Pets Now", "PetSell", utils.sellPets)

    utils.section(tabs.inventory, "Sell Lab Eggs")
    utils.dropdown(tabs.inventory, "Lab Egg Rule", utils.settings.sell.Lab, "Rule", {"Rarity Only", "Value Only", "Rarity And Value", "Rarity Or Value"}, "Sell.Lab.Rule")
    utils.dropdown(tabs.inventory, "Lab Egg Max Rarity", utils.settings.sell.Lab, "MaxRarity", {"Off", table.unpack(utils.options.Rarities)}, "Sell.Lab.MaxRarity")
    utils.number(tabs.inventory, "Lab Egg Sell Income /s", utils.settings.sell.Lab, "Value", "Sell.Lab.Value")
    utils.toggle(tabs.inventory, "Keep Mutated Lab Eggs", utils.settings.sell.Lab, "KeepMutated", "Sell.Lab.KeepMutated")
    utils.textSet(tabs.inventory, "Keep Lab Pets (categories)", utils.settings.sell.Lab, "KeepPets", "Sell.Lab.KeepPets")
    utils.label(tabs.inventory, "LabSell", "Off")
    utils.job(tabs.inventory, "Auto Sell Lab Eggs", "LabSell", 5, utils.sellLabEggs)
    utils.action(tabs.inventory, "Sell Lab Eggs Now", "LabSell", utils.sellLabEggs)

    utils.section(tabs.inventory, "Lab Trade-In")
    utils.label(tabs.inventory, "Lab", "Idle")
    utils.multi(tabs.inventory, "Lab Banners", utils.settings.lab, "Banners", utils.options.LabBanners, "Lab.Banners")
    utils.toggle(tabs.inventory, "Auto Reroll Lab Recipe", utils.settings.lab, "Reroll", "Lab.Reroll")
    utils.job(tabs.inventory, "Auto Lab", "Lab", 2, function()
        return utils.labTrade()
    end)
    utils.action(tabs.inventory, "Trade In Lab Recipe", "Lab", utils.labTrade)

    utils.section(tabs.inventory, "Progression")
    utils.label(tabs.inventory, "Collect", "Off")
    utils.job(tabs.inventory, "Auto Collect", "Collect", 15, function()
        local messages = {}
        local success, result = pcall(utils.claimOffline)
        table.insert(messages, success and result or tostring(result))
        local codexSuccess, codex = pcall(utils.claimCodex)
        if codexSuccess then table.insert(messages, codex) end
        return table.concat(messages, " | ")
    end)
    utils.action(tabs.inventory, "Claim Offline & Codex Now", "Collect", function()
        local success, result = pcall(utils.claimOffline)
        local codexSuccess, codex = pcall(utils.claimCodex)
        return tostring(success and result or result) .. " | " .. tostring(codexSuccess and codex or codex)
    end)
    utils.label(tabs.inventory, "Trails", "Off")
    utils.multi(tabs.inventory, "Selected Trails", utils.settings.trails, "Selected", utils.options.Trails, "Trails.Selected")
    utils.job(tabs.inventory, "Auto Buy Selected Trails", "Trails", 5, function() return utils.buyTrails(false) end)
    utils.action(tabs.inventory, "Buy Selected Trails", "Trails", function() return utils.buyTrails(false) end)
    utils.job(tabs.inventory, "Auto Buy All Trails", "AllTrails", 5, function() return utils.buyTrails(true) end)
    utils.action(tabs.inventory, "Buy All Cash Trails", "AllTrails", function() return utils.buyTrails(true) end)
    utils.label(tabs.inventory, "EquipTrail", "Off")
    utils.job(tabs.inventory, "Auto Equip Best Trail", "EquipTrail", 10, utils.equipTrail)
    utils.action(tabs.inventory, "Equip Best Trail", "EquipTrail", utils.equipTrail)

    utils.section(tabs.inventory, "Predictors")
    utils.label(tabs.inventory, "EggPredictor", "Loading")
    utils.label(tabs.inventory, "LabPredictor", "Loading")
    utils.label(tabs.inventory, "FusePredictor", "Loading")
    utils.action(tabs.inventory, "Refresh Predictors", "Predictor", function()
        utils.message("EggPredictor", utils.predictorText())
        utils.message("LabPredictor", utils.labPredictorText())
        utils.message("FusePredictor", utils.fusePredictorText())
        return "Predictors refreshed"
    end)
end

function utils.buildEvents()
    utils.section(tabs.events, "Events (Coming Soon)")
    createControl(tabs.events, "Paragraph", {
        Name = "Events (Coming Soon)",
        NameID = "Events (Coming Soon)",
        Content = "Event features are not included yet.",
        ContentID = translateID("Event features are not included yet."),
        Height = 64,
    })
end

function utils.buildMinigames()
    utils.section(tabs.minigames, "Minigame Eggs")
    utils.label(tabs.minigames, "Minigame", "Off")
    utils.job(tabs.minigames, "Auto Steal Minigame Egg", "Minigame", 1, utils.minigameEgg)

    utils.section(tabs.minigames, "Capture The Egg")
    utils.label(tabs.minigames, "Capture", "Off")
    utils.job(tabs.minigames, "Auto Capture Event Egg", "Capture", 1, function()
        return utils.captureEgg()
    end)
    utils.toggle(tabs.minigames, "Take It From The Holder", utils.settings.capture, "Take", "Capture.Take")
    utils.slider(tabs.minigames, "Hold Height", utils.settings.capture, "Height", 20, 120, 5, "Capture.Height")
    utils.slider(tabs.minigames, "Keep Away Distance", utils.settings.capture, "KeepAway", 20, 150, 5, "Capture.KeepAway")

    utils.section(tabs.minigames, "Butterfly Bloom")
    utils.label(tabs.minigames, "Butterfly", "Off")
    utils.job(tabs.minigames, "Auto Butterfly Bloom", "Butterfly", 1, function()
        return utils.butterfly()
    end)
    utils.dropdown(tabs.minigames, "Catch Priority", utils.settings.butterfly, "Priority", {"Rarest", "Nearest"}, "Butterfly.Priority")
    utils.multi(tabs.minigames, "Catch Butterflies", utils.settings.butterfly, "Species", {"Radiant Butterfly", "Amethyst Butterfly", "Sapphire Butterfly", "Emerald Butterfly"}, "Butterfly.Species")
    utils.slider(tabs.minigames, "Butterfly Speed", utils.settings.butterfly, "Speed", 100, 600, 10, "Butterfly.Speed")
    utils.toggle(tabs.minigames, "Auto Trade Up", utils.settings.butterfly, "TradeUp", "Butterfly.TradeUp")
    utils.toggle(tabs.minigames, "Auto Craft Essence", utils.settings.butterfly, "Essence", "Butterfly.Essence")

    utils.section(tabs.minigames, "Quest Automation")
    utils.job(tabs.minigames, "Auto Wisp", "Wisp", 10, function()
        return utils.wisp()
    end)
    utils.label(tabs.minigames, "Wisp", "Off")
    utils.job(tabs.minigames, "Auto Banjo Cricket", "Banjo", 3, function()
        return utils.banjo()
    end)
    utils.label(tabs.minigames, "Banjo", "Off")


end

function utils.buildEsp()
    utils.section(tabs.esp, "Egg ESP")
    utils.toggle(tabs.esp, "ESP Eggs", utils.settings.visuals, "Eggs", "ESP.Eggs")
    utils.toggle(tabs.esp, "Own Base Eggs", utils.settings.visuals, "OwnBase", "ESP.OwnBase")
    utils.toggle(tabs.esp, "Other Base Eggs", utils.settings.visuals, "OtherBase", "ESP.OtherBase")
    utils.toggle(tabs.esp, "Highlight Eggs", utils.settings.visuals, "Highlight", "ESP.Highlight")
    tabs.esp.rarity = utils.dropdown(tabs.esp, "ESP Min Rarity", utils.settings.visuals, "MinRarity", utils.options.RarityChoices, "ESP.MinRarity")
    utils.number(tabs.esp, "ESP Min Income /s", utils.settings.visuals, "MinValue", "ESP.MinValue")
    utils.multi(tabs.esp, "ESP Show Info", utils.settings.visuals, "Info", {"Name", "Rarity", "Mutation", "Value", "Weight", "Size", "Sell", "Distance", "Area", "State"}, "ESP.Info")
    utils.multi(tabs.esp, "ESP Egg Rarities", utils.settings.visuals, "Rarities", utils.options.Rarities, "ESP.Rarities")
    utils.multi(tabs.esp, "ESP Egg Mutations", utils.settings.visuals, "Mutations", utils.options.Mutations, "ESP.Mutations")
    utils.slider(tabs.esp, "ESP View Distance", utils.settings.visuals, "Distance", 50, 10000, 50, "ESP.Distance")
    utils.slider(tabs.esp, "ESP Label Size", utils.settings.visuals, "Size", 50, 200, 5, "ESP.Size")

    utils.section(tabs.esp, "Other ESP")
    utils.toggle(tabs.esp, "ESP Guards", utils.settings.visuals, "Guards", "ESP.Guards")
    utils.toggle(tabs.esp, "ESP Players", utils.settings.visuals, "Players", "ESP.Players")
    utils.label(tabs.esp, "ESP", "Off")
    utils.action(tabs.esp, "Refresh ESP", "ESP", function() return utils.esp() end)
end

function utils.buildCharacter()
    utils.section(tabs.character, "Movement")
    utils.slider(tabs.character, "Walk Speed", utils.settings.player, "Speed", 8, 2000, 1, "Player.Speed")
    utils.toggle(tabs.character, "Custom Speed", utils.settings.player, "SpeedEnabled", "Player.SpeedEnabled")
    utils.slider(tabs.character, "Jump Power", utils.settings.player, "JumpPower", 20, 400, 1, "Player.JumpPower")
    utils.toggle(tabs.character, "Custom Jump", utils.settings.player, "JumpEnabled", "Player.JumpEnabled")
    utils.toggle(tabs.character, "Infinite Jump", utils.settings.player, "InfiniteJump", "Player.InfiniteJump")
    utils.section(tabs.character, "Safety")
    utils.toggle(tabs.character, "Anti Ragdoll", utils.settings.player, "AntiRagdoll", "Player.AntiRagdoll")
    utils.toggle(tabs.character, "Anti Void", utils.settings.player, "AntiVoid", "Player.AntiVoid")
    utils.toggle(tabs.character, "Anti Trap", utils.settings.player, "AntiTrap", "Player.AntiTrap")
    utils.toggle(tabs.character, "Instant Prompts", utils.settings.player, "InstantPrompts", "Player.InstantPrompts")
    utils.toggle(tabs.character, "Invisibility", utils.settings.player, "Invisibility", "Player.Invisibility")
    utils.label(tabs.character, "Movement", "Server movement rules may override local settings")
end

function utils.buildCombat()
    utils.section(tabs.combat, "Auto Hit")
    utils.dropdown(tabs.combat, "Combat Mode", utils.settings.combat, "Mode", {"Off", "Nearest", "Egg Holders", "Specific Player", "Hit Aura"}, "Combat.Mode")
    tabs.combat.target = utils.dropdown(tabs.combat, "Hit Player", utils.settings.combat, "Target", utils.options.PlayerNames, "Combat.Target")
    utils.slider(tabs.combat, "Hit Tween Speed", utils.settings.combat, "Speed", 100, 1000, 10, "Combat.Speed")
    utils.slider(tabs.combat, "Hit Max Speed", utils.settings.combat, "MaxSpeed", 100, 1000, 10, "Combat.MaxSpeed")
    utils.slider(tabs.combat, "Hit Lead", utils.settings.combat, "Lead", -400, 100, 1, "Combat.Lead")
    utils.slider(tabs.combat, "Hit Sweep", utils.settings.combat, "Sweep", 0, 250, 1, "Combat.Sweep")
    utils.label(tabs.combat, "Combat", "Off")
    utils.action(tabs.combat, "Refresh Player List", "Combat", function()
        local names = {}
        for _, player in ipairs(services.Players:GetPlayers()) do if player ~= utils.player then table.insert(names, player.Name) end end
        table.sort(names)
        utils.options.PlayerNames = names
        tabs.combat.target:Refresh(names)
        return "Player list refreshed"
    end)
end
function utils.hopMatches(info, row)
    local settings = utils.settings.hop
    if not info then return false end
    if settings.Sync then
        return utils.matchesFilters(info, row, utils.settings.eggs)
    end
    if settings.MinRarity ~= "Any" and info.Rank < utils.rarityRank(settings.MinRarity) then return false end
    if next(settings.Rarities) ~= nil and not settings.Rarities[info.Rarity] then return false end
    if next(settings.Areas) ~= nil and not settings.Areas[row.AreaId] then return false end
    if next(settings.Specific) ~= nil and not settings.Specific[row.AssetCategory] then return false end
    if info.Income < settings.MinValue then return false end
    return true
end

function utils.eggFinderStatus()
    local snapshot = utils.call(utils.modules.eggs.ReadFieldEggs)
    local _, _, root = utils.character()
    local best, count = nil, 0
    for key, row in pairs(snapshot.Records or {}) do
        if row.State == "Slot" or row.State == "Dropped" then
            local info = utils.eggInfo(row.Uid or key, row)
            if info and info.Position and utils.hopMatches(info, row) then
                info.Distance = root and (info.Position - root.Position).Magnitude or 0
                count += 1
                if not best or info.Income > best.Income then best = info end
            end
        end
    end
    local rareRank = utils.rarityRank(utils.settings.hop.Rare)
    local rare = false
    for _, row in pairs(snapshot.Records or {}) do
        local info = utils.eggInfo(row.Uid, row)
        if info and (row.State == "Slot" or row.State == "Dropped" or row.State == "Carried") and info.Rank >= rareRank then rare = true; break end
    end
    if best then
        return string.format("Found %d egg(s) | %s | %s | $%.0f/s", count, best.Category, best.Rarity, best.Income), true, best
    end
    return string.format("No matching egg on this server%s", rare and " (rare egg present)" or ""), false, nil, rare
end

function utils.autoHopTick()
    local settings = utils.settings.hop
    local status, found, best, rare = utils.eggFinderStatus()
    if found then return status end
    if utils.moving then return "Waiting for egg delivery" end
    if settings.Mode == "After A Rare Spawns" and not rare then return "Waiting for a " .. settings.Rare .. " egg" end
    if utils.settings.hop.NextHop and os.clock() < utils.settings.hop.NextHop then
        return string.format("Hopping in %.1fs", utils.settings.hop.NextHop - os.clock())
    end
    utils.settings.hop.NextHop = os.clock() + settings.Delay
    local success, result = pcall(utils.serverHop, "Least Players")
    if not success then utils.settings.hop.NextHop = os.clock() + 5; return tostring(result) end
    return result
end

function utils.rejoin()
    services.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, utils.player)
    return "Rejoining server"
end

function utils.joinJob(jobId)
    assert(jobId:match("^[%x]+%-%x+%-%x+%-%x+%-%x+$"), "Enter a valid JobId")
    services.TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, utils.player)
    return "Joining target server"
end

function utils.buildServer()
    utils.section(tabs.server, "Server Hop")
    utils.label(tabs.server, "Server", "Off")
    utils.dropdown(tabs.server, "Hop Mode", utils.settings.server, "Mode", {"Least Players", "Most Players", "Random"}, "Server.Mode")
    utils.slider(tabs.server, "Hop Delay", utils.settings.server, "Delay", 5, 120, 1, "Server.Delay")
    utils.action(tabs.server, "Find A Server", "Server", function() return utils.serverHop(utils.settings.server.Mode) end)
    utils.job(tabs.server, "Auto Hop", "AutoHop", function() return utils.settings.server.Delay end, function()
        if utils.fieldEggs()[1] then return "Matching eggs remain" end
        return utils.serverHop(utils.settings.server.Mode)
    end)
    utils.action(tabs.server, "Rejoin Server", "Rejoin", utils.rejoin)
    utils.job(tabs.server, "Auto Rejoin When Disconnected", "Rejoin", 30, function()
        if not utils.settings.server.AutoRejoin then return "Off" end
        if services.Players.LocalPlayer.Parent == nil then return utils.rejoin() end
        return "Connected"
    end)
    utils.action(tabs.server, "Copy Job ID", "Server", function()
        if type(setclipboard) == "function" then pcall(setclipboard, game.JobId) end
        return game.JobId
    end)
    utils.tabsServerInput = utils.inputControl(tabs.server, "Server Job ID", "Paste a JobId",
        utils.settings.server.Target, "Server.Target", function(value)
            utils.settings.server.Target = tostring(value):match("^%s*(.-)%s*$")
        end)
    utils.action(tabs.server, "Join Job ID", "Server", function() return utils.joinJob(utils.settings.server.Target) end)

    utils.section(tabs.server, "Egg Finder")
    utils.label(tabs.server, "Finder", "Idle")
    utils.toggle(tabs.server, "Sync With Auto Steal Filters", utils.settings.hop, "Sync", "Hop.Sync")
    utils.dropdown(tabs.server, "Hop Finder Mode", utils.settings.hop, "Mode", {"Until An Egg Matches", "Steal Then Hop", "After A Rare Spawns"}, "Hop.Mode")
    utils.dropdown(tabs.server, "Rarity To Wait For", utils.settings.hop, "Rare", utils.options.Rarities, "Hop.Rare")
    utils.dropdown(tabs.server, "Min Rarity", utils.settings.hop, "MinRarity", utils.options.RarityChoices, "Hop.MinRarity")
    utils.multi(tabs.server, "Target Areas", utils.settings.hop, "Areas", utils.options.Areas, "Hop.Areas")
    utils.textSet(tabs.server, "Target Specific Eggs (categories)", utils.settings.hop, "Specific", "Hop.Specific")
    utils.multi(tabs.server, "Finder Rarities", utils.settings.hop, "Rarities", utils.options.Rarities, "Hop.Rarities")
    utils.number(tabs.server, "Min Value To Find", utils.settings.hop, "MinValue", "Hop.MinValue")
    utils.slider(tabs.server, "First Hop Delay", utils.settings.hop, "Delay", 3, 30, 0.5, "Hop.Delay")
    utils.job(tabs.server, "Auto Hop Finder", "AutoHopFinder", 1, utils.autoHopTick)
end

function utils.buildMisc()
    utils.section(tabs.misc, "Performance")
    utils.controls.FpsCap = utils.sliderControl(tabs.misc, "FPS Cap", 30, 1000, 1,
        utils.settings.performance.FpsCap, "Performance.FpsCap", function(value)
            utils.settings.performance.FpsCap = value
            utils.applyFpsCap()
        end)
    utils.tabs3d = utils.toggleControl(tabs.misc, "Disable 3D Render",
        utils.settings.performance.Disable3D, "Performance.Disable3D", function(enabled)
            utils.settings.performance.Disable3D = enabled
            utils.set3d(not enabled)
        end)
    utils.dropdown(tabs.misc, "Background Color", utils.settings.performance, "Background", {"White", "Black"}, "Performance.Background")
    utils.tabsOptimizer = utils.toggleControl(tabs.misc, "Optimizer", false,
        "Performance.Optimizer", function(enabled)
            utils.settings.performance.Optimizer = enabled
            utils.setOptimizer(enabled)
        end)
    utils.toggle(tabs.misc, "Hide Game UI", utils.settings.performance, "HideGameUi", "Performance.HideGameUi")
    utils.toggle(tabs.misc, "Anti AFK", utils.settings.performance, "AntiAfk", "Performance.AntiAfk")
    utils.section(tabs.misc, "Utility")
    utils.action(tabs.misc, "Stop All Automation", "Runtime", function()
        for key, job in pairs(utils.jobs) do
            if utils.controls[key .. "Switch"] then utils.controls[key .. "Switch"]:Set(false) else job.Enabled = false end
            if job.Thread and coroutine.status(job.Thread) ~= "dead" then pcall(task.cancel, job.Thread); runtime.Threads[job.Thread] = nil end
            job.Thread, job.Busy = nil, false
        end
        table.clear(utils.pipeline.Requests)
        utils.cancelPipeline()
        return "Stopped"
    end)
    utils.action(tabs.misc, "Unload Louis Hub", "Runtime", function()
        runtime:Destroy()
        return "Unloaded"
    end)
    utils.label(tabs.misc, "Session", "Running")
end

function utils.buildConfig()
    utils.configManager = configManager
    utils.settings.config = {Name = "", Selected = nil}
    utils.section(tabs.config, "Configuration")
    function utils.configName()
        local name = tostring(utils.settings.config.Name or ""):match("^%s*(.-)%s*$")
        if name == "" then name = utils.settings.config.Selected end
        assert(type(name) == "string" and #name > 0 and #name <= 48
            and name:match("^[%w _%-]+$"), "Enter a valid configuration name")
        return name
    end
    function utils.refreshConfigs()
        local names = configManager:AllConfigs()
        table.sort(names)
        if tabs.config.dropdown then tabs.config.dropdown:Refresh(names) end
        return names
    end
    local function refreshAutoloadToggle()
        if tabs.config.autoloadToggle then
            local selected = utils.settings.config.Selected
            tabs.config.autoloadToggle:Set(
                selected ~= nil and configManager:GetAutoload() == selected, true)
        end
    end
    utils.inputControl(tabs.config, "Configuration Name", "Configuration Name", "", nil,
        function(value) utils.settings.config.Name = value end)
    tabs.config.dropdown = utils.dropdownControl(tabs.config, "Select Configuration",
        utils.refreshConfigs(), nil, nil, function(value)
            utils.settings.config.Selected = value
            refreshAutoloadToggle()
        end)
    utils.action(tabs.config, "Save Configuration", "Configuration", function()
        local name = utils.configName()
        configManager:Save(name)
        utils.settings.config.Selected = name
        utils.refreshConfigs()
        tabs.config.dropdown:Set(name, true)
        refreshAutoloadToggle()
        return "Saved " .. name
    end)
    utils.action(tabs.config, "Load Configuration", "Configuration", function()
        local name = utils.configName()
        configManager:Load(name)
        utils.settings.config.Selected = name
        tabs.config.dropdown:Set(name, true)
        refreshAutoloadToggle()
        return "Loaded " .. name
    end)
    utils.action(tabs.config, "Delete Configuration", "Configuration", function()
        local name = utils.configName()
        configManager:Delete(name)
        if utils.settings.config.Selected == name then
            utils.settings.config.Selected = nil
            tabs.config.dropdown:Set(nil, true)
        end
        utils.refreshConfigs()
        refreshAutoloadToggle()
        return "Deleted " .. name
    end)
    tabs.config.autoloadToggle = utils.toggleControl(tabs.config,
        "Autoload Configuration", false, nil, function(enabled)
            local selected = utils.settings.config.Selected
            assert(selected, "Enter a valid configuration name")
            configManager:SetAutoload(enabled and selected or nil)
            if enabled then configManager:Save(selected) end
        end)
    utils.action(tabs.config, "Refresh Configurations", "Configuration", function()
        local names = utils.refreshConfigs()
        refreshAutoloadToggle()
        return #names .. " configuration(s)"
    end)
    utils.label(tabs.config, "Configuration", "Idle")
    local autoload = configManager:GetAutoload()
    if autoload then
        utils.settings.config.Selected = autoload
        tabs.config.dropdown:Set(autoload, true)
        refreshAutoloadToggle()
    end
end

function utils.buildInfo()
    utils.section(tabs.info, "About")
    createControl(tabs.info, "Paragraph", {
        Name = "Louis Hub",
        NameID = "Louis Hub",
        Content = "Steal An Egg\nVersion V2.0.0",
        ContentID = "Steal An Egg\n" .. (translateID("Version V2.0.0") or "Version V2.0.0"),
        Height = 72,
    })
    createControl(tabs.info, "Paragraph", {
        Name = "Language",
        NameID = translateID("Language"),
        Content = "Use the Language tab to switch English / Indonesia.",
        ContentID = translateID("Use the Language tab to switch English / Indonesia."),
        Height = 64,
    })
    createControl(tabs.info, "ButtonRow", {
        Name = "Language",
        NameID = translateID("Language"),
        Buttons = {
            {
                Text = "English",
                TextID = "English",
                Callback = function()
                    if type(Library.SetLanguage) == "function" then
                        pcall(Library.SetLanguage, Library, "English")
                    end
                end,
            },
            {
                Text = "Indonesia",
                TextID = "Indonesia",
                Callback = function()
                    if type(Library.SetLanguage) == "function" then
                        pcall(Library.SetLanguage, Library, "Indonesia")
                    end
                end,
            },
        },
    })
    createControl(tabs.info, "Button", {
        Name = "Open Language Tab",
        NameID = translateID("Open Language Tab"),
        Callback = function()
            if type(Window.SelectTabByName) == "function" then
                local ok = pcall(Window.SelectTabByName, Window, "Language")
                if ok then return end
                ok = pcall(Window.SelectTabByName, Window, "Bahasa")
                if ok then return end
            end
            for _, tabData in ipairs(Window.Tabs or {}) do
                local tab = tabData.Tab
                local name = tabData.Name or (tab and tab.Name)
                if name == "Language" or name == "Bahasa" then
                    if type(Window.SelectTab) == "function" then
                        pcall(Window.SelectTab, Window, tabData)
                    end
                    return
                end
            end
        end,
    })
end

function utils.bindNet(path, callback)
    local packages = services.ReplicatedStorage:FindFirstChild("Packages")
    local networking = packages and packages:FindFirstChild("Networking")
    local remote = networking and networking:FindFirstChild(path)
    if remote and remote:IsA("RemoteEvent") then
        runtime:Connect(remote.OnClientEvent, callback)
        return true
    end
    return false
end

utils.visualFolder = Instance.new("Folder")
utils.visualFolder.Name = "ClientFX"
utils.visualFolder.Parent = services.Workspace
local loaded = utils.loadModules()
if not loaded then
    notify("Steal An Egg", "Could not load game modules. Rejoin and execute Louis Hub again.", "Error", 8)
    return
end

utils.buildOptions()
utils.buildFarm()
utils.buildAutomation()
utils.buildInventory()
utils.buildEvents()
utils.buildMinigames()
utils.buildEsp()
utils.buildCharacter()
utils.buildCombat()
utils.buildServer()
utils.buildMisc()
utils.buildConfig()
utils.buildInfo()

refreshUI()
selectTab(tabs.farm)
if #ui.Failures > 0 then
    notify("Louis Hub", "Some UI elements failed to load: " .. tostring(ui.Failures[1]),
        "Warning", 8)
end

utils.banjoState = {}
utils.bindNet("RE/BanjoCricket/Effect", function(payload)
    if type(payload) ~= "table" then return end
    local kind = payload.Type or payload.Kind or payload.Event
    if kind == "Playback" then
        local notes = {}
        for _, note in ipairs(payload.Notes or {}) do table.insert(notes, tonumber(note)) end
        utils.banjoState.Notes = notes
    elseif kind == "Reset" then
        utils.banjoState.Notes = nil
    elseif kind == "StageComplete" then
        utils.banjoState.Cleared = tonumber(payload.Cleared) or utils.banjoState.Cleared
    elseif kind == "Solved" then
        utils.banjoState.Solved = true
    end
end)

runtime:Connect(services.UserInputService.JumpRequest, function()
    if utils.settings.player.InfiniteJump and not services.UserInputService:GetFocusedTextBox() then
        local _, humanoid = utils.character()
        if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)
runtime:Connect(services.ProximityPromptService.PromptShown, function(prompt)
    if utils.settings.player.InstantPrompts then utils.remember(prompt, "HoldDuration", 0) end
end)
runtime:Connect(utils.player.CharacterAdded, function()
    utils.stop()
    utils.pipeline.PendingHatches = {}
    task.wait(0.5)
    utils.applyCharacter()
end)
runtime:Connect(services.Players.PlayerAdded, function()
    local names = {}
    for _, player in ipairs(services.Players:GetPlayers()) do if player ~= utils.player then table.insert(names, player.Name) end end
    table.sort(names)
    utils.options.PlayerNames = names
    if tabs.combat.target then pcall(function() tabs.combat.target:Refresh(names) end) end
end)
runtime:Connect(services.Players.PlayerRemoving, function(player)
    local names = {}
    for _, other in ipairs(services.Players:GetPlayers()) do if other ~= utils.player and other ~= player then table.insert(names, other.Name) end end
    table.sort(names)
    utils.options.PlayerNames = names
    if tabs.combat.target then pcall(function() tabs.combat.target:Refresh(names) end) end
end)

runtime:Spawn(function()
    while runtime.Alive do
        local success, result = pcall(utils.pipelineStep)
        utils.identityReset()
        if not success then utils.message("Runtime", tostring(result)) end
        task.wait(0.25)
    end
end)

runtime:Spawn(function()
    while runtime.Alive do
        local success, result = pcall(utils.esp)
        utils.identityReset()
        if not success then utils.message("ESP", tostring(result)) end
        task.wait(1)
    end
end)

runtime:Spawn(function()
    while runtime.Alive do
        local success, result = pcall(utils.applyCharacter)
        utils.identityReset()
        if not success then utils.message("Character", tostring(result)) end
        task.wait(0.25)
    end
end)

runtime:Spawn(function()
    while runtime.Alive do
        pcall(utils.antiTrap)
        pcall(utils.antiAfk)
        local playerGui = utils.player:FindFirstChildOfClass("PlayerGui")
        local hud = playerGui and playerGui:FindFirstChild("HUD")
        if hud and hud:IsA("ScreenGui") then hud.Enabled = not utils.settings.performance.HideGameUi end
        task.wait(2)
    end
end)

runtime:Spawn(function()
    while runtime.Alive do
        if utils.settings.combat.Mode ~= "Off" then
            local success, result = pcall(utils.combatTick)
            utils.identityReset()
            if not success then utils.message("Combat", tostring(result)) else utils.message("Combat", result) end
        else
            utils.status.Combat = "Off"
        end
        task.wait(0.1)
    end
end)

runtime:Spawn(function()
    while runtime.Alive do
        local success, eggText = pcall(utils.predictorText)
        if success then utils.message("EggPredictor", eggText) end
        local fuseSuccess, fuseText = pcall(utils.fusePredictorText)
        if fuseSuccess then utils.message("FusePredictor", fuseText) end
        task.wait(5)
    end
end)

runtime:Spawn(function()
    while runtime.Alive do
        utils.message("Runtime", "Running")
        utils.message("Session", string.format("%.0fs", os.clock() - utils.started))
        utils.message("Dashboard", table.concat({
            "Steal: " .. (utils.status.Steal or "Off"),
            "Place: " .. (utils.status.Place or "Off"),
            "Hatch: " .. (utils.status.Hatch or "Off"),
            "Treadmill: " .. (utils.status.Treadmill or "Off"),
            "Mutation: " .. (utils.status.Mutation or "Off")
        }, "\n"))
        local finderOk, finderStatus = pcall(utils.eggFinderStatus)
        utils.identityReset()
        if finderOk then utils.message("Finder", finderStatus) end
        utils.message("Combat", utils.settings.combat.Mode == "Off" and "Off" or (utils.status.Combat or "Idle"))
        task.wait(1)
    end
end)

utils.setOptimizer(false)

local autoloadConfig = configManager:GetAutoload()
if autoloadConfig then
    local ok, result = pcall(function()
        return configManager:Load(autoloadConfig)
    end)
    utils.message("Configuration", ok and ("Loaded " .. autoloadConfig) or tostring(result))
    if not ok then
        notify("Configuration", tostring(result), "Error", 8)
    end
end

runtime:AddCleanup(function()
    utils.stop()
    if utils.visualFolder then utils.visualFolder:Destroy() end
    if utils.navigation.Folder then utils.navigation.Folder:Destroy() end
    for instance, properties in pairs(utils.originals) do
        if instance.Parent then
            for property, value in pairs(properties) do
                pcall(function() instance[property] = value end)
            end
        end
    end
    pcall(utils.setOptimizer, false)
    pcall(utils.set3d, true)
    local playerGui = utils.player:FindFirstChildOfClass("PlayerGui")
    local hud = playerGui and playerGui:FindFirstChild("HUD")
    if hud and hud:IsA("ScreenGui") then hud.Enabled = true end
end)

notify("Louis Hub", "Steal An Egg loaded", "Success", 4)
return utils, Window, Library
