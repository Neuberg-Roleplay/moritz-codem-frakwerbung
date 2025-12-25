Config = {}

-- Max Länge vom Post (damit keiner Romane droppt)
Config.MaxMessageLength = 240

-- Cooldown pro Spieler (Sekunden) gegen Spam
Config.PostCooldownSeconds = 60

-- Wie viele Posts pro Anfrage geladen werden
Config.PageSize = 25

-- Fraktionen, die posten dürfen
-- job = ESX job name
-- minGrade = ab welchem Rang posten möglich
-- label = Anzeige im Feed + Notification Header
-- image = kleines Bild (URL) oder NUI asset (nui://resource/ui/xyz.png) - (png/jpg/webp)
Config.Factions = {
    security = {
        minGrade = 4,
        label = 'Citadel Group GmbH',
    },

    police = {
        minGrade = 3,
        label = 'Polizei Neuberg',
    },
}
