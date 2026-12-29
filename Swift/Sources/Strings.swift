import Foundation

/// Interface text in six languages. The Spanish string is the key.
enum L {
    static let codes = ["es", "en", "fr", "de", "it", "pt"]

    static let flags = ["es": "🇪🇸", "en": "🇬🇧", "fr": "🇫🇷", "de": "🇩🇪", "it": "🇮🇹", "pt": "🇵🇹"]

    static func languageName(_ code: String) -> String {
        let locale = Locale(identifier: code)
        let name = locale.localizedString(forLanguageCode: code) ?? code
        return name.capitalized(with: locale)
    }

    static var code: String {
        let saved = UserDefaults.standard.string(forKey: "idioma")
            ?? String((Locale.preferredLanguages.first ?? "en").prefix(2))
        return codes.contains(saved) ? saved : "en"
    }

    static var locale: Locale { Locale(identifier: code) }

    static func t(_ text: String) -> String {
        guard code != "es", let row = table[text], let index = codes.firstIndex(of: code) else { return text }
        return row[index - 1]
    }

    // en, fr, de, it, pt
    private static let table: [String: [String]] = [
        "Idioma": ["Language", "Langue", "Sprache", "Lingua", "Idioma"],
        "Red local": ["Local network", "Réseau local", "Lokales Netzwerk", "Rete locale", "Rede local"],
        "Actívalo en cada Mac con las mismas claves de Tuya para compartir lecturas e historial.": ["Enable this on each Mac with the same Tuya keys to share readings and history.", "Activez cette option sur chaque Mac avec les mêmes clés Tuya pour partager les mesures et l’historique.", "Aktiviere die Funktion auf jedem Mac mit denselben Tuya-Schlüsseln, um Messwerte und Verlauf zu teilen.", "Attivalo su ogni Mac con le stesse chiavi Tuya per condividere letture e cronologia.", "Ative em cada Mac com as mesmas chaves Tuya para partilhar leituras e histórico."],
        "Este Mac": ["This Mac", "Ce Mac", "Dieser Mac", "Questo Mac", "Este Mac"],
        "Buscando otros equipos…": ["Looking for other Macs…", "Recherche d’autres Mac…", "Andere Macs werden gesucht…", "Ricerca di altri Mac…", "A procurar outros Mac…"],
        "Sincronizando…": ["Syncing…", "Synchronisation…", "Synchronisieren…", "Sincronizzazione…", "A sincronizar…"],
        "Error de sincronización": ["Sync failed", "Échec de la synchronisation", "Synchronisierung fehlgeschlagen", "Sincronizzazione non riuscita", "Erro de sincronização"],
        "Consulta Tuya": ["Polling Tuya", "Interroge Tuya", "Fragt Tuya ab", "Interroga Tuya", "Consulta a Tuya"],
        "Recibe datos": ["Receiving data", "Reçoit les données", "Empfängt Daten", "Riceve dati", "Recebe dados"],
        "Importar": ["Import", "Importer", "Importieren", "Importa", "Importar"],
        "Exportar": ["Export", "Exporter", "Exportieren", "Esporta", "Exportar"],
        "Configura las claves primero.": ["Set up your keys first.", "Configurez d’abord vos clés.", "Richte zuerst die Schlüssel ein.", "Configura prima le chiavi.", "Configure primeiro as chaves."],
        "La importación sustituirá las claves actuales.": ["Importing will replace your current keys.", "L’importation remplacera vos clés actuelles.", "Der Import ersetzt deine aktuellen Schlüssel.", "L’importazione sostituirà le chiavi attuali.", "A importação substituirá as chaves atuais."],
        "Contraseña (mínimo 12 caracteres)": ["Password (at least 12 characters)", "Mot de passe (12 caractères minimum)", "Passwort (mindestens 12 Zeichen)", "Password (minimo 12 caratteri)", "Palavra-passe (mínimo de 12 caracteres)"],
        "Repetir contraseña": ["Repeat password", "Répéter le mot de passe", "Passwort wiederholen", "Ripeti password", "Repetir palavra-passe"],
        "Listo": ["Done", "Terminé", "Fertig", "Fatto", "Concluído"],
        "Comprueba el archivo y la contraseña.": ["Check your file and password.", "Vérifiez le fichier et le mot de passe.", "Prüfe Datei und Passwort.", "Controlla il file e la password.", "Verifique o ficheiro e a palavra-passe."],
        "Temperatura alta": ["High temperature", "Température élevée", "Hohe Temperatur", "Temperatura alta", "Temperatura alta"],
        "Humedad alta": ["High humidity", "Humidité élevée", "Hohe Luftfeuchte", "Umidità alta", "Humidade alta"],
        "Descenso en una hora": ["Drop in one hour", "Baisse en une heure", "Abfall in einer Stunde", "Calo in un’ora", "Descida numa hora"],
        "Puerta": ["Door", "Porte", "Tür", "Porta", "Porta"],
        "Puerta abierta": ["Door open", "Porte ouverte", "Tür offen", "Porta aperta", "Porta aberta"],
        "Puerta cerrada": ["Door closed", "Porte fermée", "Tür geschlossen", "Porta chiusa", "Porta fechada"],
        "Ventana abierta": ["Window open", "Fenêtre ouverte", "Fenster offen", "Finestra aperta", "Janela aberta"],
        "Ventana cerrada": ["Window closed", "Fenêtre fermée", "Fenster geschlossen", "Finestra chiusa", "Janela fechada"],
        "Al cerrar": ["On closing", "À la fermeture", "Beim Schließen", "Alla chiusura", "Ao fechar"],
        "Movimiento y cajones": ["Motion and drawers", "Mouvement et tiroirs", "Bewegung und Schubladen", "Movimento e cassetti", "Movimento e gavetas"],
        "Solo con sensor de vibración. No distingue viento de golpes.": ["Requires a vibration sensor. Wind and impacts cannot be distinguished.", "Capteur de vibrations requis. Vent et chocs indiscernables.", "Vibrationssensor nötig. Wind und Stöße sind nicht unterscheidbar.", "Serve un sensore di vibrazione. Non distingue vento e urti.", "Requer sensor de vibração. Não distingue vento de impactos."],
        "Sensor sin conexión": ["Sensor offline", "Capteur hors ligne", "Sensor offline", "Sensore offline", "Sensor desligado"],
        "Movimiento, vibración y cajones": ["Motion, vibration and drawers", "Mouvement, vibration et tiroirs", "Bewegung, Vibration und Schubladen", "Movimento, vibrazione e cassetti", "Movimento, vibração e gavetas"],
        "Al abrir": ["On opening", "À l’ouverture", "Beim Öffnen", "All’apertura", "Ao abrir"],
        "Alertas": ["Alerts", "Alertes", "Hinweise", "Avvisi", "Alertas"],
        "Centro de alertas": ["Alert center", "Centre d’alertes", "Hinweise", "Centro avvisi", "Centro de alertas"],
        "En cada lectura": ["At each reading", "À chaque relevé", "Bei jeder Messung", "A ogni lettura", "Em cada leitura"],
        "Reglas": ["Rules", "Règles", "Regeln", "Regole", "Regras"],
        "Activas": ["Active", "Actives", "Aktiv", "Attivi", "Ativos"],
        "Esta sesión": ["This session", "Cette session", "Diese Sitzung", "Questa sessione", "Esta sessão"],
        "Sin alertas": ["No alerts", "Aucune alerte", "Keine Hinweise", "Nessun avviso", "Sem alertas"],
        "Avisar solo en el Mac que consulta Tuya": ["Notify only on the Mac polling Tuya", "Avertir uniquement sur le Mac qui interroge Tuya", "Nur auf dem Mac benachrichtigen, der Tuya abfragt", "Avvisa solo sul Mac che interroga Tuya", "Avisar apenas no Mac que consulta a Tuya"],
        "Sonido de las alertas": ["Alert sounds", "Son des alertes", "Hinweistöne", "Suoni degli avvisi", "Som dos alertas"],
        "Preferir este Mac para consultar Tuya": ["Prefer this Mac for Tuya polling", "Privilégier ce Mac pour interroger Tuya", "Diesen Mac für Tuya-Abfragen bevorzugen", "Preferisci questo Mac per le richieste a Tuya", "Preferir este Mac para consultar a Tuya"],
        "Actualiza todos los Mac a v15 para usar la preferencia.": ["Update all Macs to v15 to use this preference.", "Passez tous les Mac à la v15 pour utiliser cette préférence.", "Aktualisiere alle Macs auf v15 für diese Einstellung.", "Aggiorna tutti i Mac alla v15 per usare questa preferenza.", "Atualize todos os Mac para a v15 para usar esta preferência."],
        "Activar": ["Turn on", "Activer", "Einschalten", "Attiva", "Ativar"],
        "Desactivar": ["Turn off", "Désactiver", "Ausschalten", "Disattiva", "Desativar"],
        "Mueve la app a Aplicaciones y ábrela desde allí.": ["Move the app to Applications and open it from there.", "Déplacez l’app dans Applications et ouvrez-la depuis là.", "Verschiebe die App nach Programme und öffne sie dort.", "Sposta l’app in Applicazioni e aprila da lì.", "Mova a app para Aplicações e abra-a a partir daí."],
        "Temperatura y humedad": ["Temperature & humidity", "Température et humidité", "Temperatur & Feuchte", "Temperatura e umidità", "Temperatura e humidade"],
        "Puertas y agua": ["Doors & water", "Portes et eau", "Türen & Wasser", "Porte e acqua", "Portas e água"],
        "Temperatura": ["Temperature", "Température", "Temperatur", "Temperatura", "Temperatura"],
        "Humedad": ["Humidity", "Humidité", "Feuchte", "Umidità", "Humidade"],
        "Activaciones": ["Activations", "Activations", "Auslösungen", "Attivazioni", "Ativações"],
        "Hoy": ["Today", "Aujourd’hui", "Heute", "Oggi", "Hoje"],
        "Semana": ["Week", "Semaine", "Woche", "Settimana", "Semana"],
        "Mes": ["Month", "Mois", "Monat", "Mese", "Mês"],
        "Año en curso": ["This year", "Année en cours", "Dieses Jahr", "Anno in corso", "Este ano"],
        "Cargando…": ["Loading…", "Chargement…", "Lädt…", "Caricamento…", "A carregar…"],
        "DATOS DE EJEMPLO": ["SAMPLE DATA", "DONNÉES D’EXEMPLE", "BEISPIELDATEN", "DATI DI ESEMPIO", "DADOS DE EXEMPLO"],
        "En vivo": ["Live", "En direct", "Live", "In diretta", "Em direto"],
        "actualizado": ["updated", "actualisé", "aktualisiert", "aggiornato", "atualizado"],
        "Batería baja": ["Low battery", "Pile faible", "Batterie schwach", "Batteria scarica", "Bateria fraca"],
        "BATERÍA BAJA": ["LOW BATTERY", "PILE FAIBLE", "BATTERIE SCHWACH", "BATTERIA SCARICA", "BATERIA FRACA"],
        "Batería": ["Battery", "Pile", "Batterie", "Batteria", "Bateria"],
        "sin conexión": ["offline", "hors ligne", "offline", "non in linea", "sem ligação"],
        "Agua detectada": ["Water detected", "Eau détectée", "Wasser erkannt", "Acqua rilevata", "Água detetada"],
        "Vibración": ["Vibration", "Vibration", "Erschütterung", "Vibrazione", "Vibração"],
        "Movimiento": ["Motion", "Mouvement", "Bewegung", "Movimento", "Movimento"],
        "En reposo": ["Idle", "Au repos", "Ruhig", "A riposo", "Em repouso"],
        "¡AGUA!": ["WATER!", "EAU !", "WASSER!", "ACQUA!", "ÁGUA!"],
        "Seco": ["Dry", "Sec", "Trocken", "Asciutto", "Seco"],
        "Abierta": ["Open", "Ouverte", "Offen", "Aperta", "Aberta"],
        "Abierto": ["Open", "Ouvert", "Offen", "Aperto", "Aberto"],
        "Cerrada": ["Closed", "Fermée", "Geschlossen", "Chiusa", "Fechada"],
        "Cerrado": ["Closed", "Fermé", "Geschlossen", "Chiuso", "Fechado"],
        "Activado hoy": ["Triggered today", "Déclenché aujourd’hui", "Heute ausgelöst", "Attivato oggi", "Ativado hoje"],
        "Sin actividad hoy": ["No activity today", "Aucune activité aujourd’hui", "Heute keine Aktivität", "Nessuna attività oggi", "Sem atividade hoje"],
        "todavía no hay datos": ["no data yet", "pas encore de données", "noch keine Daten", "ancora nessun dato", "ainda sem dados"],
        "mín": ["min", "min", "min", "min", "mín"],
        "máx": ["max", "max", "max", "max", "máx"],
        "total": ["total", "total", "gesamt", "totale", "total"],
        "Últimos cambios": ["Latest changes", "Derniers changements", "Letzte Änderungen", "Ultime modifiche", "Últimas alterações"],
        "Sin conexión con Búho": ["No connection to Buho", "Pas de connexion avec Buho", "Keine Verbindung zu Buho", "Nessuna connessione con Buho", "Sem ligação ao Buho"],
        "Claves": ["Keys", "Clés", "Schlüssel", "Chiavi", "Chaves"],
        "Claves de Tuya": ["Tuya keys", "Clés Tuya", "Tuya-Schlüssel", "Chiavi Tuya", "Chaves Tuya"],
        "Están en platform.tuya.com, en Overview de tu proyecto.": ["Find them at platform.tuya.com, in your project’s Overview.", "Sur platform.tuya.com, dans Overview de votre projet.", "Auf platform.tuya.com unter Overview deines Projekts.", "Su platform.tuya.com, in Overview del progetto.", "Em platform.tuya.com, em Overview do seu projeto."],
        "Guardar": ["Save", "Enregistrer", "Sichern", "Salva", "Guardar"],
        "Cancelar": ["Cancel", "Annuler", "Abbrechen", "Annulla", "Cancelar"],
        "Cerrar": ["Close", "Fermer", "Schließen", "Chiudi", "Fechar"],
        "Revisa las claves: solo letras y números, sin espacios ni comillas.": ["Check the keys: letters and numbers only, no spaces or quotes.", "Vérifiez les clés : lettres et chiffres uniquement.", "Schlüssel prüfen: nur Buchstaben und Ziffern.", "Controlla le chiavi: solo lettere e numeri.", "Verifique as chaves: apenas letras e números."],
        "Guardado. Leyendo tus sensores…": ["Saved. Reading your sensors…", "Enregistré. Lecture des capteurs…", "Gesichert. Sensoren werden gelesen…", "Salvato. Lettura dei sensori…", "Guardado. A ler os sensores…"],
        "Informe": ["Report", "Rapport", "Bericht", "Rapporto", "Relatório"],
        "Recibido de Tuya": ["Received from Tuya", "Reçu de Tuya", "Von Tuya empfangen", "Ricevuto da Tuya", "Recebido da Tuya"],
        "Todavía nada.": ["Nothing yet.", "Rien pour l’instant.", "Noch nichts.", "Ancora niente.", "Ainda nada."],
        "Acerca de Búho": ["About Búho", "À propos de Búho", "Über Búho", "Informazioni su Búho", "Acerca do Búho"],
        "Próxima lectura en": ["Next reading in", "Prochaine mesure dans", "Nächste Messung in", "Prossima lettura tra", "Próxima leitura em"],
        "Reintento en": ["Retry in", "Nouvel essai dans", "Neuer Versuch in", "Riprova tra", "Nova tentativa em"],
        "Actualizando…": ["Updating…", "Mise à jour…", "Aktualisierung…", "Aggiornamento…", "A atualizar…"],
        "Última lectura guardada": ["Last saved reading", "Dernière mesure enregistrée", "Letzte gespeicherte Messung", "Ultima lettura salvata", "Última leitura guardada"],
        "Buscar actualizaciones…": ["Check for Updates…", "Rechercher des mises à jour…", "Nach Updates suchen…", "Cerca aggiornamenti…", "Procurar atualizações…"],
        "No se pudo consultar GitHub.": ["Could not check GitHub.", "Impossible de consulter GitHub.", "GitHub ist nicht erreichbar.", "Impossibile contattare GitHub.", "Não foi possível consultar o GitHub."],
        "Buscar actualización": ["Check for updates", "Rechercher une mise à jour", "Nach Updates suchen", "Cerca aggiornamenti", "Procurar atualização"],
        "Buscando…": ["Checking…", "Recherche…", "Suche läuft…", "Ricerca…", "A procurar…"],
        "Ya tienes la última versión.": ["You have the latest version.", "Vous avez la dernière version.", "Du hast die neueste Version.", "Hai l’ultima versione.", "Já tem a versão mais recente."],
        "Actualizando. La app se cierra y se abre sola.": ["Updating. The app will close and reopen.", "Mise à jour. L’app va redémarrer.", "Update läuft. Die App startet neu.", "Aggiornamento. L’app si riavvia.", "A atualizar. A app vai reiniciar."],
        "No se pudo actualizar.": ["Update failed.", "Échec de la mise à jour.", "Update fehlgeschlagen.", "Aggiornamento non riuscito.", "Falha na atualização."],
        "Abrir panel": ["Open panel", "Ouvrir le panneau", "Übersicht öffnen", "Apri pannello", "Abrir painel"],
        "Ajustes (claves de SmartLife)": ["Settings (SmartLife keys)", "Réglages (clés SmartLife)", "Einstellungen (SmartLife-Schlüssel)", "Impostazioni (chiavi SmartLife)", "Definições (chaves SmartLife)"],
        "Ver desde el iPhone (wifi de casa)": ["View on iPhone (home Wi-Fi)", "Voir sur iPhone (Wi-Fi maison)", "Auf dem iPhone ansehen (Heim-WLAN)", "Vedi su iPhone (Wi-Fi di casa)", "Ver no iPhone (Wi-Fi de casa)"],
        "Mostrar dirección y PIN": ["Show address and PIN", "Afficher l’adresse et le PIN", "Adresse und PIN zeigen", "Mostra indirizzo e PIN", "Mostrar endereço e PIN"],
        "Abrir al iniciar sesión": ["Open at login", "Ouvrir à la connexion", "Beim Anmelden öffnen", "Apri all’accesso", "Abrir ao iniciar sessão"],
        "Salir": ["Quit", "Quitter", "Beenden", "Esci", "Sair"],
        "En el iPhone, con el wifi de casa, abre Safari y escribe:": ["On your iPhone, on home Wi-Fi, open Safari and type:", "Sur l’iPhone, en Wi-Fi maison, ouvrez Safari et saisissez :", "Öffne auf dem iPhone im Heim-WLAN Safari und gib ein:", "Sull’iPhone, col Wi-Fi di casa, apri Safari e scrivi:", "No iPhone, na Wi-Fi de casa, abra o Safari e escreva:"],
        "Entrar": ["Enter", "Entrer", "Weiter", "Entra", "Entrar"],
        "Demasiados intentos. Espera 15 minutos.": ["Too many attempts. Wait 15 minutes.", "Trop d’essais. Attendez 15 minutes.", "Zu viele Versuche. 15 Minuten warten.", "Troppi tentativi. Attendi 15 minuti.", "Demasiadas tentativas. Aguarde 15 minutos."],
        "No se pudo leer SmartLife": ["Could not read SmartLife", "Impossible de lire SmartLife", "SmartLife nicht lesbar", "Impossibile leggere SmartLife", "Não foi possível ler o SmartLife"],
        "Patio": ["Patio", "Patio", "Terrasse", "Cortile", "Pátio"],
        "Salón": ["Living room", "Salon", "Wohnzimmer", "Soggiorno", "Sala"],
        "Balcón": ["Balcony", "Balcon", "Balkon", "Balcone", "Varanda"],
        "Escalera": ["Stairs", "Escalier", "Treppe", "Scale", "Escadas"],
        "Dormitorio": ["Bedroom", "Chambre", "Schlafzimmer", "Camera", "Quarto"],
        "Baño": ["Bathroom", "Salle de bain", "Bad", "Bagno", "Casa de banho"],
        "Entrada": ["Entrance", "Entrée", "Eingang", "Ingresso", "Entrada"],
        "Puerta de entrada": ["Front door", "Porte d’entrée", "Haustür", "Porta d’ingresso", "Porta de entrada"],
        "Ventana": ["Window", "Fenêtre", "Fenster", "Finestra", "Janela"],
        "Cajón": ["Drawer", "Tiroir", "Schublade", "Cassetto", "Gaveta"],
        "Agua": ["Water", "Eau", "Wasser", "Acqua", "Água"],
        "Nueva versión disponible": ["New version available", "Nouvelle version disponible", "Neue Version verfügbar", "Nuova versione disponibile", "Nova versão disponível"],
        "Instalar": ["Install", "Installer", "Installieren", "Installa", "Instalar"],
        "Descargar": ["Download", "Télécharger", "Laden", "Scarica", "Transferir"],
        "Actualizar": ["Refresh", "Actualiser", "Aktualisieren", "Aggiorna", "Atualizar"],
    ]
}
