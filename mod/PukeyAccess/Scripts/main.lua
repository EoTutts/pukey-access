local PIPE = [[\\.\pipe\PukeyGoddessAccess-v1]]
local MAX_PACKET = 4096
local SCRIPT_DIRECTORY = debug.getinfo(1, "S").source:match("^@(.+)[\\/]main%.lua$")
local SHIFT_CTRL = { ModifierKey.CONTROL, ModifierKey.SHIFT }
local LEFT, RIGHT, UP, DOWN, STOP = 0, 1, 2, 3, 3
local TITLE_ORDER = {
    Button_NewGame = 1, Button_Continue = 2, Button_Setting = 3, Button_Exit = 4,
    Button_StreamGuide = 5, Button_Discord = 6, Button_Twitter = 7,
    Button_Issue = 8, Button_Credits = 9, Button_DeleteSaveGame = 10,
}
local TITLE_LINKS = {
    Button_StreamGuide = { "Text_StreamGuide", "Diretrizes de transmissão", "Streaming guidelines" },
    Button_Issue = { "Text_Issue", "Relatar um problema", "Report an issue" },
}
-- EBCS_SettingItem identifies sliders whose captions sit outside the focused widget.
local SLIDER_LABELS = {
    [5] = { "Volume geral", "Master volume" },
    [6] = { "Volume da música", "Music volume" },
    [7] = { "Volume dos efeitos sonoros", "Sound effects volume" },
    [8] = { "Volume das vozes", "Voice volume" },
    [14] = { "Campo de visão", "Field of view" },
    [15] = { "Velocidade de movimento", "Movement speed" },
}
local DUEL_HELP_PANELS = {
    "WB_MainGame_DrinkDeckBonus_C", "WB_Common_TrickCancelButton_C",
}
local DIRECTION_GLYPHS = { ["▼"] = true, ["▲"] = true, ["◀"] = true, ["▶"] = true }
local UI = {}
local review = {}
local reviewIndex = 0
local focusText, focusKey, lastDialogue, dialogueKey, menuKey, menuPromptKey
local approachMessage
local helpMessages, helpLines, lastHelp = {}, {}, nil
local navigation, dialogue
local scanCount = 0
local wasConnected = false
local changingMap = false
local labels = {}
local sequenceKey, sectionKey
local languageCode = "pt"
local english = false
local returnGuard
local gameplay, modSettings
local bootSkipFocus, storySkip, storySkipSelected

-- English keys correspond to the mod's own messages. Native game text is read as displayed.
local translations = {
    ["Same as game"] = { "Igual que el juego", "Comme le jeu", "Oyunla aynı" },
    ["Mod language"] = { "Idioma del mod", "Langue du mod", "Mod dili" },
    ["Subtitles"] = { "Subtítulos", "Sous-titres", "Altyazılar" },
    ["Yes"] = { "Sí", "Oui", "Evet" },
    ["No"] = { "No", "Non", "Hayır" },
    ["Verbosity"] = { "Verbosidad", "Verbosité", "Ayrıntı düzeyi" },
    ["Detailed"] = { "Detallado", "Détaillé", "Ayrıntılı" },
    ["Short"] = { "Breve", "Court", "Kısa" },
    ["Check for updates"] = { "Buscar actualizaciones", "Rechercher des mises à jour", "Güncellemeleri denetle" },
    ["Check for updates on startup"] = { "Buscar actualizaciones al iniciar", "Mises à jour au démarrage", "Açılışta güncellemeleri denetle" },
    ["An update check is already in progress."] = { "Ya se están buscando actualizaciones.", "Une recherche de mises à jour est déjà en cours.", "Güncelleme denetimi zaten sürüyor." },
    ["Checking for updates."] = { "Buscando actualizaciones.", "Recherche de mises à jour.", "Güncellemeler denetleniyor." },
    ["Pukey Access %s is available. Update now? The game will restart."] = { "Pukey Access %s está disponible. ¿Actualizar ahora? El juego se reiniciará.", "Pukey Access %s est disponible. Mettre à jour maintenant ? Le jeu redémarrera.", "Pukey Access %s mevcut. Şimdi güncellensin mi? Oyun yeniden başlatılacak." },
    ["Downloading the update. The game will restart after verification."] = { "Descargando la actualización. El juego se reiniciará tras verificarla.", "Téléchargement de la mise à jour. Le jeu redémarrera après vérification.", "Güncelleme indiriliyor. Doğrulamanın ardından oyun yeniden başlatılacak." },
    ["Pukey Access %s is up to date."] = { "Pukey Access %s está actualizado.", "Pukey Access %s est à jour.", "Pukey Access %s güncel." },
    ["Could not check for updates."] = { "No se pudo buscar actualizaciones.", "Impossible de rechercher les mises à jour.", "Güncellemeler denetlenemedi." },
    ["Could not open the update confirmation."] = { "No se pudo abrir la confirmación de actualización.", "Impossible d'ouvrir la confirmation de mise à jour.", "Güncelleme onayı açılamadı." },
    ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = { "Los cambios se guardan inmediatamente. Los subtítulos controlan el texto de los diálogos y su lectura por el lector de pantalla.", "Les modifications sont enregistrées immédiatement. Les sous-titres contrôlent le texte des dialogues et sa lecture par le lecteur d'écran.", "Değişiklikler hemen kaydedilir. Altyazılar diyalog metnini ve ekran okuyucunun konuşmasını kontrol eder." },
    ["Could not save mod preferences."] = { "No se pudieron guardar las preferencias del mod.", "Impossible d'enregistrer les préférences du mod.", "Mod tercihleri kaydedilemedi." },
    ["The updater is unavailable. Run the Pukey Access installer."] = { "El actualizador no está disponible. Ejecuta el instalador de Pukey Access.", "Le programme de mise à jour est indisponible. Lancez l'installateur de Pukey Access.", "Güncelleyici kullanılamıyor. Pukey Access yükleyicisini çalıştırın." },
    ["Could not start the updater."] = { "No se pudo iniciar el actualizador.", "Impossible de lancer le programme de mise à jour.", "Güncelleyici başlatılamadı." },
    ["Master volume"] = { "Volumen general", "Volume général", "Genel ses düzeyi" },
    ["Music volume"] = { "Volumen de la música", "Volume de la musique", "Müzik ses düzeyi" },
    ["Sound effects volume"] = { "Volumen de efectos de sonido", "Volume des effets sonores", "Ses efektleri düzeyi" },
    ["Voice volume"] = { "Volumen de las voces", "Volume des voix", "Konuşma ses düzeyi" },
    ["Field of view"] = { "Campo de visión", "Champ de vision", "Görüş alanı" },
    ["Movement speed"] = { "Velocidad de movimiento", "Vitesse de déplacement", "Hareket hızı" },
    ["Streaming guidelines"] = { "Normas de transmisión", "Règles de diffusion", "Yayın kuralları" },
    ["Report an issue"] = { "Informar de un problema", "Signaler un problème", "Sorun bildir" },
    ["Checked"] = { "Marcado", "Coché", "İşaretli" },
    ["Unchecked"] = { "Desmarcado", "Décoché", "İşaretsiz" },
    ["Unavailable"] = { "No disponible", "Indisponible", "Kullanılamıyor" },
    ["No readable text here."] = { "No hay texto legible aquí.", "Aucun texte lisible ici.", "Burada okunabilir metin yok." },
    ["End of text."] = { "Fin del texto.", "Fin du texte.", "Metnin sonu." },
    ["Start of text."] = { "Inicio del texto.", "Début du texte.", "Metnin başı." },
    ["Unlabelled control"] = { "Control sin etiqueta", "Contrôle sans libellé", "Etiketsiz denetim" },
    ["%d of %d"] = { "%d de %d", "%d sur %d", "%d / %d" },
    ["Tab %d of %d. %s"] = { "Pestaña %d de %d. %s", "Onglet %d sur %d. %s", "Sekme %d / %d. %s" },
    ["Skip. Press Enter to skip the opening."] = { "Omitir. Pulsa Intro para saltar la introducción.", "Passer. Appuyez sur Entrée pour passer l'introduction.", "Atla. Açılışı atlamak için Enter'a basın." },
    ["Press any key to start."] = { "Pulsa cualquier tecla para empezar.", "Appuyez sur n'importe quelle touche pour commencer.", "Başlamak için herhangi bir tuşa basın." },
    ["Press Escape to select Skip, then Enter to activate it."] = { "Pulsa Escape para seleccionar Omitir y luego Intro para activarlo.", "Appuyez sur Échap pour sélectionner Passer, puis Entrée pour l'activer.", "Atla seçeneğini seçmek için Escape, etkinleştirmek için Enter tuşuna basın." },
    ["Skip. Press Enter to activate."] = { "Omitir. Pulsa Intro para activar.", "Passer. Appuyez sur Entrée pour activer.", "Atla. Etkinleştirmek için Enter'a basın." },
    [" of "] = { " de ", " sur ", " / " },
    [" to "] = { " a ", " à ", " → " },
    ["Level"] = { "Nivel", "Niveau", "Seviye" },
    ["Experience"] = { "Experiencia", "Expérience", "Deneyim" },
    ["Mark %d card(s) with Enter, then choose Discard"] = { "Marca %d carta(s) con Intro y elige Descartar", "Marquez %d carte(s) avec Entrée, puis choisissez Défausser", "Enter ile %d kart işaretleyin ve ardından At seçeneğini seçin" },
    ["Menu"] = { "Menú", "Menu", "Menü" },
    ["Confirm"] = { "Confirmar", "Confirmer", "Onayla" },
    ["Select"] = { "Seleccionar", "Sélectionner", "Seç" },
    ["Interact"] = { "Interactuar", "Interagir", "Etkileşime geç" },
    ["Move"] = { "Mover", "Se déplacer", "Hareket et" },
    ["Back"] = { "Volver", "Retour", "Geri" },
    ["Bonus coins, "] = { "Monedas de bonificación, ", "Pièces bonus, ", "Bonus jetonlar, " },
    ["Go back to cancel target selection"] = { "Vuelve atrás para cancelar la selección de objetivo", "Revenez en arrière pour annuler la sélection de la cible", "Hedef seçimini iptal etmek için geri dönün" },
    ["coin"] = { "moneda", "pièce", "jeton" },
    ["coins"] = { "monedas", "pièces", "jeton" },
    ["Coin balance unavailable."] = { "Saldo de monedas no disponible.", "Solde de pièces indisponible.", "Jeton bakiyesi bilinmiyor." },
    ["Replace drinks"] = { "Cambiar bebidas", "Changer les boissons", "İçecekleri değiştir" },
    [". Free"] = { ". Gratis", ". Gratuit", ". Ücretsiz" },
    [". Costs "] = { ". Cuesta ", ". Coûte ", ". Bedel: " },
    [". Balance of "] = { ". Saldo de ", ". Solde de ", ". Bakiye: " },
    ["Help"] = { "Ayuda", "Aide", "Yardım" },
    ["Play with these drinks"] = { "Jugar con estas bebidas", "Jouer avec ces boissons", "Bu içeceklerle oyna" },
    ["Drink information"] = { "Información sobre bebidas", "Informations sur les boissons", "İçecek bilgileri" },
    ["Round information"] = { "Información sobre la ronda", "Informations sur la manche", "Tur bilgileri" },
    ["Coin information"] = { "Información sobre monedas", "Informations sur les pièces", "Jeton bilgileri" },
    ["Level information"] = { "Información sobre el nivel", "Informations sur le niveau", "Seviye bilgileri" },
    ["Trick help"] = { "Ayuda sobre trucos", "Aide sur les astuces", "Hile yardımı" },
    ["Femme's rule"] = { "Regla de Femme", "Règle de Femme", "Femme'in kuralı" },
    ["Soul trick"] = { "Truco del alma", "Astuce d'âme", "Ruh hilesi" },
    ["View hand"] = { "Ver mano", "Voir la main", "Eli gör" },
    ["View status"] = { "Ver estado", "Voir le statut", "Durumu gör" },
    ["Previous page"] = { "Página anterior", "Page précédente", "Önceki sayfa" },
    ["Next page"] = { "Página siguiente", "Page suivante", "Sonraki sayfa" },
    ["Face-down card"] = { "Carta boca abajo", "Carte face cachée", "Kapalı kart" },
    [". Sealed"] = { ". Sellada", ". Scellée", ". Mühürlü" },
    ["Marked for discard. Press Enter to unmark."] = { "Marcada para descartar. Pulsa Intro para desmarcar.", "Marquée pour être défaussée. Appuyez sur Entrée pour annuler.", "Atılmak üzere işaretlendi. İşareti kaldırmak için Enter'a basın." },
    ["Press Enter to mark this card for discard."] = { "Pulsa Intro para marcar esta carta para descartar.", "Appuyez sur Entrée pour marquer cette carte à défausser.", "Bu kartı atmak üzere işaretlemek için Enter'a basın." },
    ["Cannot use now. The card is sealed."] = { "No se puede usar ahora. La carta está sellada.", "Inutilisable pour le moment. La carte est scellée.", "Şu anda kullanılamaz. Kart mühürlü." },
    ["This card is not played manually."] = { "Esta carta no se juega manualmente.", "Cette carte ne se joue pas manuellement.", "Bu kart elle oynanmaz." },
    ["Cannot use now. Intoxication is too low."] = { "No se puede usar ahora. Embriaguez insuficiente.", "Inutilisable pour le moment. Ivresse insuffisante.", "Şu anda kullanılamaz. Sarhoşluk seviyesi yetersiz." },
    ["Cannot use now. A rule from Femme prevents it."] = { "No se puede usar ahora. Una regla de Femme lo impide.", "Inutilisable pour le moment. Une règle de Femme l'empêche.", "Şu anda kullanılamaz. Femme'in bir kuralı engelliyor." },
    ["Cannot use now. This type of trick is locked."] = { "No se puede usar ahora. Este tipo de truco está bloqueado.", "Inutilisable pour le moment. Ce type d'astuce est bloqué.", "Şu anda kullanılamaz. Bu hile türü kilitli." },
    ["Cannot use now. Not enough coins."] = { "No se puede usar ahora. Monedas insuficientes.", "Inutilisable pour le moment. Pièces insuffisantes.", "Şu anda kullanılamaz. Yeterli jeton yok." },
    ["Cannot use now. No eligible glass for this card."] = { "No se puede usar ahora. No hay un vaso válido para esta carta.", "Inutilisable pour le moment. Aucun verre valide pour cette carte.", "Şu anda kullanılamaz. Bu kart için uygun bardak yok." },
    ["Cannot use now."] = { "No se puede usar ahora.", "Inutilisable pour le moment.", "Şu anda kullanılamaz." },
    ["The game did not report availability."] = { "El juego no ha indicado la disponibilidad.", "Le jeu n'a pas indiqué la disponibilité.", "Oyun kullanılabilirliği belirtmedi." },
    ["Requirements met. You can play it during the trick phase."] = { "Cumple los requisitos. Puedes jugarla durante la fase de trucos.", "Conditions remplies. Vous pouvez jouer cette carte pendant la phase d'astuces.", "Koşullar sağlandı. Hile aşamasında oynayabilirsiniz." },
    ["Wait for the current action to finish."] = { "Espera a que termine la acción actual.", "Attendez la fin de l'action en cours.", "Mevcut işlemin bitmesini bekleyin." },
    ["You can use it now."] = { "Puedes usarla ahora.", "Vous pouvez l'utiliser maintenant.", "Şimdi kullanabilirsiniz." },
    ["Focused card"] = { "Carta enfocada", "Carte sélectionnée", "Odaktaki kart" },
    ["Required intoxication %d"] = { "Embriaguez necesaria %d", "Ivresse requise %d", "Gerekli sarhoşluk %d" },
    ["Focused card. Use screen text review to read its description."] = { "Carta enfocada. Usa la revisión de texto para leer la descripción.", "Carte sélectionnée. Utilisez la revue de texte pour lire la description.", "Odaktaki kart. Açıklamayı okumak için metin incelemeyi kullanın." },
    ["No drink selection has been shown this turn."] = { "Aún no se han mostrado las bebidas de este turno.", "Aucune sélection de boissons n'a encore été affichée pour ce tour.", "Bu turda henüz içecek seçimi gösterilmedi." },
    ["View status or View hand is unavailable on this screen."] = { "Ver estado o Ver mano no está disponible en esta pantalla.", "Voir le statut ou Voir la main est indisponible sur cet écran.", "Bu ekranda Durumu gör veya Eli gör kullanılamıyor." },
    ["Select the bathroom door on the radar and press E to open the passage."] = { "Selecciona la puerta del baño en el radar y pulsa E para abrir el paso.", "Sélectionnez la porte de la salle de bains sur le radar et appuyez sur E pour ouvrir le passage.", "Geçidi açmak için radarda banyo kapısını seçin ve E'ye basın." },
    ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = { "La puerta al bar está más allá de la entrada del baño. No se encontró un paso abierto.", "La porte du bar est au-delà de l'entrée de la salle de bains. Aucun passage ouvert n'a été trouvé.", "Bar kapısı banyo girişinin ötesinde. Açık bir geçit bulunamadı." },
    ["Auto-navigation stopped. Could not reach the target."] = { "Navegación automática detenida. No se pudo alcanzar el objetivo.", "Navigation automatique arrêtée. Impossible d'atteindre la cible.", "Otomatik gezinme durdu. Hedefe ulaşılamadı." },
    ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = { "Usa las flechas para elegir e Intro para confirmar. B lee las bebidas. C lee tus monedas.", "Utilisez les flèches pour choisir et Entrée pour confirmer. B lit les boissons. C lit vos pièces.", "Seçmek için okları, onaylamak için Enter'ı kullanın. B içecekleri, C jetonlarınızı okur." },
    ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = { "U e I alternan entre objetos. P inicia la navegación automática. F5 mira al objetivo. E interactúa al alcance.", "U et I parcourent les objets. P lance la navigation automatique. F5 oriente vers la cible. E interagit à portée.", "U ve I nesneler arasında geçiş yapar. P otomatik gezinmeyi başlatır. F5 hedefe döner. E erişim mesafesinde etkileşir." },
    [" Use left or right. Press Enter to confirm."] = { " Usa izquierda o derecha. Pulsa Intro para confirmar.", " Utilisez gauche ou droite. Appuyez sur Entrée pour confirmer.", " Sol veya sağ ok tuşunu kullanın. Onaylamak için Enter'a basın." },
    [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = { " Usa izquierda o derecha. Pulsa Intro para confirmar. B lee las bebidas. C lee tus monedas. M abre Ver estado cuando está disponible.", " Utilisez gauche ou droite. Appuyez sur Entrée pour confirmer. B lit les boissons. C lit vos pièces. M ouvre Voir le statut si disponible.", " Sol veya sağ ok tuşunu kullanın. Onaylamak için Enter'a basın. B içecekleri, C jetonlarınızı okur. M mevcutsa Durumu gör seçeneğini açar." },
    ["Bar entrance"] = { "Entrada del bar", "Entrée du bar", "Bar girişi" },
    ["Back room door"] = { "Puerta de la trastienda", "Porte de l'arrière-salle", "Arka oda kapısı" },
    ["Gramophone"] = { "Gramófono", "Gramophone", "Gramofon" },
    ["Gramophone box"] = { "Caja del gramófono", "Boîte du gramophone", "Gramofon kutusu" },
    ["Stack of books"] = { "Pila de libros", "Pile de livres", "Kitap yığını" },
    ["Wall mirror"] = { "Espejo de la pared", "Miroir mural", "Duvar aynası" },
    ["Painting on the right"] = { "Cuadro de la derecha", "Tableau de droite", "Sağdaki tablo" },
    ["Painting on the left"] = { "Cuadro de la izquierda", "Tableau de gauche", "Soldaki tablo" },
    ["Armor"] = { "Armadura", "Armure", "Zırh" },
    ["Counter shelf"] = { "Estante del mostrador", "Étagère du comptoir", "Tezgâh rafı" },
    ["Femme's wallet"] = { "Cartera de Femme", "Portefeuille de Femme", "Femme'in cüzdanı" },
    ["Bathroom mirror"] = { "Espejo del baño", "Miroir de la salle de bains", "Banyo aynası" },
    ["Stool"] = { "Taburete", "Tabouret", "Tabure" },
    ["Bathroom door"] = { "Puerta del baño", "Porte de la salle de bains", "Banyo kapısı" },
    ["Door to the bar"] = { "Puerta al bar", "Porte du bar", "Bara açılan kapı" },
    ["Point of interest 1"] = { "Punto de interés 1", "Point d'intérêt 1", "İlgi noktası 1" },
    ["Point of interest 2"] = { "Punto de interés 2", "Point d'intérêt 2", "İlgi noktası 2" },
    ["Special point of interest"] = { "Punto de interés especial", "Point d'intérêt spécial", "Özel ilgi noktası" },
    ["Bathroom painting"] = { "Cuadro del baño", "Tableau de la salle de bains", "Banyodaki tablo" },
    ["Bar table"] = { "Mesa del bar", "Table du bar", "Bar masası" },
    ["Box"] = { "Caja", "Boîte", "Kutu" },
    ["Side of Femme's room"] = { "Lateral de la habitación de Femme", "Côté de la chambre de Femme", "Femme'in odasının yanı" },
    ["Under Femme's table"] = { "Debajo de la mesa de Femme", "Sous la table de Femme", "Femme'in masasının altı" },
    ["Bathroom corner"] = { "Rincón del baño", "Coin de la salle de bains", "Banyo köşesi" },
    ["Chest"] = { "Cofre", "Coffre", "Sandık" },
    ["Femme's room door"] = { "Puerta de la habitación de Femme", "Porte de la chambre de Femme", "Femme'in oda kapısı" },
    ["Femme's documents"] = { "Documentos de Femme", "Documents de Femme", "Femme'in belgeleri" },
    ["Femme's chair"] = { "Silla de Femme", "Chaise de Femme", "Femme'in sandalyesi" },
    ["Femme's note"] = { "Nota de Femme", "Note de Femme", "Femme'in notu" },
    ["Stool by the armor"] = { "Taburete junto a la armadura", "Tabouret près de l'armure", "Zırhın yanındaki tabure" },
    ["Bar painting"] = { "Cuadro del bar", "Tableau du bar", "Bardaki tablo" },
    ["Painting in Femme's room"] = { "Cuadro en la habitación de Femme", "Tableau dans la chambre de Femme", "Femme'in odasındaki tablo" },
    ["Painting by the bathroom door"] = { "Cuadro junto a la puerta del baño", "Tableau près de la porte de la salle de bains", "Banyo kapısının yanındaki tablo" },
    ["Drinks shown for this turn."] = { "Bebidas mostradas en este turno.", "Boissons affichées pour ce tour.", "Bu turda gösterilen içecekler." },
    ["1 serving"] = { "1 dosis", "1 dose", "1 porsiyon" },
    ["%d servings"] = { "%d dosis", "%d doses", "%d porsiyon" },
    [", strength %d."] = { ", graduación %d.", ", degré %d.", ", sertlik %d." },
    ["Choose the drinks for the roulette."] = { "Elige las bebidas para la ruleta.", "Choisissez les boissons de la roulette.", "Rulet için içecekleri seçin." },
    ["Choose an option."] = { "Elige una opción.", "Choisissez une option.", "Bir seçenek seçin." },
    ["Instructions."] = { "Instrucciones.", "Instructions.", "Talimatlar." },
    ["Your hand."] = { "Tu mano.", "Votre main.", "Eliniz." },
    ["Showdown status."] = { "Estado del duelo.", "Statut du duel.", "Düello durumu." },
    ["Choose %d card(s) to discard."] = { "Elige %d carta(s) para descartar.", "Choisissez %d carte(s) à défausser.", "Atmak için %d kart seçin." },
    ["Choose a trick or action."] = { "Elige un truco o una acción.", "Choisissez une astuce ou une action.", "Bir hile veya eylem seçin." },
    ["Choose a trick."] = { "Elige un truco.", "Choisissez une astuce.", "Bir hile seçin." },
    ["Glass %d of %d"] = { "Vaso %d de %d", "Verre %d sur %d", "Bardak %d / %d" },
    ["left"] = { "izquierda", "gauche", "sol" },
    ["center"] = { "centro", "centre", "orta" },
    ["right"] = { "derecha", "droite", "sağ" },
    ["Left glass"] = { "Vaso de la izquierda", "Verre de gauche", "Sol bardak" },
    ["Center glass"] = { "Vaso del centro", "Verre du centre", "Orta bardak" },
    ["Right glass"] = { "Vaso de la derecha", "Verre de droite", "Sağ bardak" },
    ["Target %d of %d. "] = { "Objetivo %d de %d. ", "Cible %d sur %d. ", "Hedef %d / %d. " },
    [". Hidden strength."] = { ". Graduación oculta.", ". Degré caché.", ". Sertlik gizli." },
    [". Strength "] = { ". Graduación ", ". Degré ", ". Sertlik " },
    ["Your intoxication: %d of %d. Femme: %d of %d."] = { "Tu embriaguez: %d de %d. Femme: %d de %d.", "Votre ivresse : %d sur %d. Femme : %d sur %d.", "Sarhoşluğunuz: %d / %d. Femme: %d / %d." },
    ["plus"] = { "más", "plus", "artı" },
    ["minus"] = { "menos", "moins", "eksi" },
    ["Your intoxication"] = { "Tu embriaguez", "Votre ivresse", "Sarhoşluğunuz" },
    ["Femme's intoxication"] = { "Embriaguez de Femme", "Ivresse de Femme", "Femme'in sarhoşluğu" },
    ["Your intoxication limit"] = { "Tu límite de embriaguez", "Votre limite d'ivresse", "Sarhoşluk sınırınız" },
    ["Femme's intoxication limit"] = { "Límite de embriaguez de Femme", "Limite d'ivresse de Femme", "Femme'in sarhoşluk sınırı" },
    ["No showdown scoreboard on this screen."] = { "No hay marcador del duelo en esta pantalla.", "Aucun tableau de duel sur cet écran.", "Bu ekranda düello puan tablosu yok." },
    ["Turn %d. "] = { "Turno %d. ", "Tour %d. ", "Tur %d. " },
    ["Interactive object %d"] = { "Objeto interactivo %d", "Objet interactif %d", "Etkileşimli nesne %d" },
    ["behind"] = { "detrás", "derrière", "arkada" },
    ["ahead"] = { "delante", "devant", "önde" },
    [", behind"] = { ", detrás", ", derrière", ", arkada" },
    ["meter"] = { "metro", "mètre", "metre" },
    ["meters"] = { "metros", "mètres", "metre" },
    [" Object %d of %d."] = { " Objeto %d de %d.", " Objet %d sur %d.", " Nesne %d / %d." },
    ["No nearby interactive objects."] = { "No hay objetos interactivos cerca.", "Aucun objet interactif à proximité.", "Yakında etkileşimli nesne yok." },
    ["Looking toward "] = { "Mirando hacia ", "Regard vers ", "Bakılan hedef: " },
    ["Nearby object: "] = { "Objeto cercano: ", "Objet proche : ", "Yakındaki nesne: " },
    [". In reach. Press E."] = { ". Al alcance. Pulsa E.", ". À portée. Appuyez sur E.", ". Erişim mesafesinde. E'ye basın." },
    ["Looking for another passage."] = { "Buscando otro paso.", "Recherche d'un autre passage.", "Başka bir geçit aranıyor." },
    ["The bathroom passage is closed."] = { "El paso al baño está cerrado.", "Le passage de la salle de bains est fermé.", "Banyo geçidi kapalı." },
    ["Auto-navigation cancelled."] = { "Navegación automática cancelada.", "Navigation automatique annulée.", "Otomatik gezinme iptal edildi." },
    ["Select a target with U or I."] = { "Selecciona un objetivo con U o I.", "Sélectionnez une cible avec U ou I.", "U veya I ile hedef seçin." },
    ["Walking toward "] = { "Caminando hacia ", "Déplacement vers ", "Yürünen hedef: " },
    ["Heading to the bathroom entrance."] = { "Yendo a la entrada del baño.", "Direction l'entrée de la salle de bains.", "Banyo girişine gidiliyor." },
    ["No passage to the target was found."] = { "No se encontró un paso hacia el objetivo.", "Aucun passage vers la cible n'a été trouvé.", "Hedefe giden geçit bulunamadı." },
    [" and %d more"] = { " y %d más", " et %d autres", " ve %d tane daha" },
    ["Objects on the radar. "] = { "Objetos en el radar. ", "Objets sur le radar. ", "Radardaki nesneler. " },
    ["Radar. "] = { "Radar. ", "Radar. ", "Radar. " },
    ["Use the arrows to review the hand."] = { "Usa las flechas para revisar la mano.", "Utilisez les flèches pour parcourir la main.", "Elinizi incelemek için ok tuşlarını kullanın." },
    ["Choose a glass as the card's target."] = { "Elige un vaso como objetivo de la carta.", "Choisissez un verre comme cible de la carte.", "Kartın hedefi olarak bir bardak seçin." },
    [" One valid target."] = { " Un objetivo válido.", " Une cible valide.", " Bir geçerli hedef." },
    [" %d valid targets."] = { " %d objetivos válidos.", " %d cibles valides.", " %d geçerli hedef." },
    ["Choose a glass."] = { "Elige un vaso.", "Choisissez un verre.", "Bir bardak seçin." },
    [" One glass available."] = { " Un vaso disponible.", " Un verre disponible.", " Bir bardak mevcut." },
    [" %d glasses available."] = { " %d vasos disponibles.", " %d verres disponibles.", " %d bardak mevcut." },
    ["View status."] = { "Ver estado.", "Voir le statut.", "Durumu gör." },
    ["Press E to interact with the target."] = { "Pulsa E para interactuar con el objetivo.", "Appuyez sur E pour interagir avec la cible.", "Hedefle etkileşmek için E'ye basın." },
    ["Press E or Enter to interact."] = { "Pulsa E o Intro para interactuar.", "Appuyez sur E ou Entrée pour interagir.", "Etkileşmek için E veya Enter'a basın." },
    [". In reach."] = { ". Al alcance.", ". À portée.", ". Erişim mesafesinde." },
    ["Press Enter to continue."] = { "Pulsa Intro para continuar.", "Appuyez sur Entrée pour continuer.", "Devam etmek için Enter'a basın." },
}

local translationIndex = { es = 1, fr = 2, tr = 3 }
local localizedHelp = {
    es = "Pukey Access. F1 para ayuda. F2 repite la acción actual. T lee el turno y el marcador. M abre el estado o la mano cuando está disponible. B lee las bebidas del turno. C lee tus monedas. Durante la exploración, U e I alternan entre objetos interactivos. P inicia o cancela la navegación automática. F5 mira al objetivo. Mantén izquierda o derecha para girar la cámara. Arriba y abajo permiten caminar. E da prioridad al objetivo del radar si está al alcance. En los menús, usa las flechas para elegir e Intro para confirmar. En Configuración, Tab avanza de pestaña y Mayús Tab retrocede. Arriba y abajo recorren las opciones y Escape vuelve atrás. En un deslizador, usa izquierda y derecha o Re Pág y Av Pág para ajustar el valor. Control Mayús F6 repite el foco. F7 y F8 revisan el texto. F9 inicia la revisión. F10 repite el último diálogo. F12 detiene la lectura.",
    fr = "Pukey Access. F1 pour l'aide. F2 répète l'action actuelle. T lit le tour et le score. M ouvre le statut ou la main si disponible. B lit les boissons du tour. C lit vos pièces. En exploration, U et I parcourent les objets interactifs. P lance ou annule la navigation automatique. F5 oriente vers la cible. Maintenez gauche ou droite pour tourner la caméra. Haut et bas permettent de marcher. E donne la priorité à la cible du radar si elle est à portée. Dans les menus, utilisez les flèches pour choisir et Entrée pour confirmer. Dans les paramètres, Tab passe à l'onglet suivant et Maj Tab au précédent. Haut et bas parcourent les options et Échap revient en arrière. Sur un curseur, gauche et droite ou Page précédente et Page suivante règlent la valeur. Contrôle Maj F6 répète le focus. F7 et F8 parcourent le texte. F9 démarre la revue. F10 répète le dernier dialogue. F12 arrête la lecture.",
    tr = "Pukey Access. Yardım için F1. F2 mevcut eylemi tekrarlar. T turu ve puan tablosunu okur. M mevcutsa durumu veya eli açar. B turun içeceklerini okur. C jetonlarınızı okur. Keşifte U ve I etkileşimli nesneler arasında geçiş yapar. P hedefe otomatik gezinmeyi başlatır veya iptal eder. F5 hedefe döner. Kamerayı çevirmek için sol veya sağ ok tuşunu basılı tutun. Yukarı ve aşağı okları yürütür. E erişim mesafesindeki radar hedefine öncelik verir. Menülerde seçim için okları, onay için Enter'ı kullanın. Ayarlarda Tab sonraki sekmeye, Shift Tab önceki sekmeye geçer. Yukarı ve aşağı seçenekler arasında ilerler, Escape geri döner. Kaydırıcıda değeri ayarlamak için sol ve sağ okları veya Page Up ve Page Down tuşlarını kullanın. Control Shift F6 odağı tekrarlar. F7 ve F8 metni inceler. F9 incelemeyi başlatır. F10 son diyaloğu tekrarlar. F12 konuşmayı durdurur.",
}
local function phrase(pt, en)
    if languageCode == "pt" then return pt end
    local entry = translations[en]
    return entry and entry[translationIndex[languageCode]] or en
end

local function log(message)
    print("[PukeyAccess] " .. tostring(message))
end

local function startBridge()
    local source = debug.getinfo(1, "S").source
    local directory = source:match("^@(.+)[\\/]Scripts[\\/]main%.lua$")
    if not directory or directory:find('[%%!"%c]') then
        log("Automatic NVDA bridge unavailable for this mod path.")
        return
    end
    local executable = directory .. [[\PukeyAccessBridge.exe]]
    local file = io.open(executable, "rb")
    if not file then
        log("PukeyAccessBridge.exe is missing. Run Install.ps1.")
        return
    end
    file:close()
    local ok = os.execute('start "" /b "' .. executable .. '" --follow-game')
    if ok then
        log("Requested automatic NVDA bridge startup.")
    else
        log("Could not start the NVDA bridge.")
    end
end

local function safe(fn, ...)
    local ok, value = pcall(fn, ...)
    if ok then return value end
    return nil
end

local function valid(object)
    return object ~= nil and safe(function() return object:IsValid() end) == true
end

local function field(object, name)
    if valid(object) then return safe(function() return object[name] end) end
    return nil
end

local function call(object, name, ...)
    if valid(object) then
        return safe(function(...)
            return object[name](object, ...)
        end, ...)
    end
    return nil
end

local function text(value)
    if type(value) ~= "string" then
        value = safe(function() return value:ToString() end)
    end
    if type(value) ~= "string" then return "" end
    value = value:gsub("<[Ii][Mm][Gg]%s+[^>]*>", " "):gsub("</?[%a][^>]*>", ""):gsub("</>", "")
    value = value:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&amp;", "&")
    value = value:gsub("[\0-\31]", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
    local ok, stripped = pcall(function()
        local chars = {}
        for _, code in utf8.codes(value) do
            if not (code >= 0xE000 and code <= 0xF8FF) and code ~= 0x200B then
                chars[#chars + 1] = utf8.char(code)
            end
        end
        return table.concat(chars):match("^%s*(.-)%s*$")
    end)
    return ok and stripped or ""
end

local function send(kind, message)
    local prefix = kind .. "\t"
    local payload = message or ""
    if #payload > MAX_PACKET - #prefix - 1 then
        local cut = utf8.offset(payload, 0, MAX_PACKET - #prefix - 3)
        payload = payload:sub(1, cut - 1) .. "…"
    end
    local pipe = io.open(PIPE, "r+b")
    if not pipe then return false end
    local ok = pipe:write(prefix, payload, "\n")
    local closed = pipe:close()
    if ok and closed and not wasConnected then
        wasConnected = true
        log("NVDA bridge connected")
    end
    return ok ~= nil and closed ~= nil
end

local function initClasses()
    for _, name in ipairs({ "UserWidget", "PanelWidget", "WidgetSwitcher", "TextBlock", "RichTextBlock",
        "EditableText", "EditableTextBox", "MultiLineEditableText", "MultiLineEditableTextBox",
        "WidgetBlueprintLibrary", "Slider", "CheckBox" }) do
        if not valid(UI[name]) then UI[name] = StaticFindObject("/Script/UMG." .. name) end
    end
    for _, name in ipairs({ "BCS_SettingConfirmDialog", "BCS_TutorialDialogWidget", "BCS_DialogueTextWidget",
        "BCS_FamTrickHelpDialogWidget", "BCS_SoulTrickHelpDialogWidget", "BCS_TipsListWidget",
        "BCS_OperateGuideItem",
        "BCS_ButtonGuideGlyph", "BCS_ChoiceListWidget", "BCS_DifficultySelectDialog",
        "BCS_SettingMenuWidget", "BCS_SettingOptionList", "BCS_SettingTabButton", "BCS_SettingVolumeRow" }) do
        if not valid(UI[name]) then UI[name] = StaticFindObject("/Script/Bacchus." .. name) end
    end
    for _, name in ipairs({ "UINavComponent", "UINavHorizontalComponent", "UINavSlider" }) do
        if not valid(UI[name]) then UI[name] = StaticFindObject("/Script/UINavigation." .. name) end
    end
end

local function isA(object, name)
    return valid(UI[name]) and call(object, "IsA", UI[name]) == true
end

local function visible(widget)
    return valid(widget) and call(widget, "IsVisible") == true and call(widget, "GetRenderOpacity") ~= 0
end

local function widgetText(widget)
    if not visible(widget) then return "" end
    return text(call(widget, "GetText") or field(widget, "Text"))
end

local function append(list, seen, value)
    if value ~= "" and value ~= "Button Text" and not seen[value] and not DIRECTION_GLYPHS[value] then
        seen[value] = true
        list[#list + 1] = value
    end
end

local function widgetName(widget)
    return text(call(widget, "GetFName"))
end

local function children(widget)
    if isA(widget, "WidgetSwitcher") then
        return { call(widget, "GetActiveWidget") }
    elseif isA(widget, "UserWidget") then
        return { field(field(widget, "WidgetTree"), "RootWidget") }
    elseif isA(widget, "PanelWidget") then
        local result = {}
        local count = math.min(call(widget, "GetChildrenCount") or 0, 250)
        for i = 0, count - 1 do result[#result + 1] = call(widget, "GetChildAt", i) end
        return result
    end
    return {}
end

local function walk(widget, budget, visit, depth)
    depth = depth or 0
    if depth > 32 or budget.remaining <= 0 or not visible(widget) then return end
    budget.remaining = budget.remaining - 1
    if visit(widget) == false then return end
    for _, child in ipairs(children(widget)) do walk(child, budget, visit, depth + 1) end
end

local function inspect(root, output, seen, budget, depth)
    walk(root, budget, function(widget)
        if isA(widget, "BCS_ButtonGuideGlyph") or widgetName(widget):match("_Size$")
            or (budget.skipButtons and isA(widget, "UINavComponent"))
            or (budget.skipDialogue and isA(widget, "BCS_DialogueTextWidget")) then return false end
        if isA(widget, "TextBlock") or isA(widget, "RichTextBlock") or isA(widget, "EditableText")
            or isA(widget, "EditableTextBox") or isA(widget, "MultiLineEditableText") or isA(widget, "MultiLineEditableTextBox") then
            append(output, seen, widgetText(widget))
        elseif budget.controlValues and not budget.skipSliders and isA(widget, "Slider") then
            local value = call(widget, "GetNormalizedValue")
            if type(value) == "number" then append(output, seen, ("%d%%"):format(math.floor(value * 100 + 0.5))) end
        elseif budget.controlValues and isA(widget, "CheckBox") then
            local checked = call(widget, "IsChecked")
            if checked ~= nil then append(output, seen, checked and labels.checked or labels.unchecked) end
        end
    end, depth)
end

local function refreshLanguage()
    local library = StaticFindObject("/Script/Engine.Default__KismetInternationalizationLibrary")
    local language = text(call(library, "GetCurrentLanguage"))
    local preference = modSettings and modSettings.language() or "game"
    local gameLanguage = language:lower():match("^[a-z]+")
    if preference == "game" then
        languageCode = gameLanguage == "pt" and "pt" or translationIndex[gameLanguage] and gameLanguage
            or (language == "" and "pt" or "en")
    else
        languageCode = preference
    end
    english = languageCode ~= "pt"
    if english then
        labels = {
            checked = "Checked", unchecked = "Unchecked", disabled = "Unavailable", noText = "No readable text here.",
            endReview = "End of text.", startReview = "Start of text.", unavailable = "Unlabelled control",
            position = "%d of %d", tab = "Tab %d of %d. %s",
            help = "Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab changes tabs, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech.",
        }
    else
        labels = {
            checked = "Marcado", unchecked = "Desmarcado", disabled = "Indisponível", noText = "Sem texto legível nesta tela.",
            endReview = "Fim do texto.", startReview = "Início do texto.", unavailable = "Controle sem rótulo",
            position = "%d de %d", tab = "Aba %d de %d. %s",
            help = "Pukey Access. F1 para ajuda. F2 repete a ação atual. T lê o turno e o placar. M abre Ver status ou Ver mão quando disponível. B lê as bebidas da roleta. C lê as moedas. Na exploração, U e I alternam entre os interagíveis da área. P inicia ou cancela a autonavegação até o alvo. F5 mira no alvo. Segure esquerda ou direita para girar a câmera. Cima e baixo caminham. E dá prioridade ao alvo do radar quando ele está ao alcance. Nos menus, use as setas para escolher e Enter para confirmar. Em Configurações, Tab troca de aba, cima e baixo percorrem as opções, e Escape volta. Em um controle deslizante, use esquerda e direita ou Page Up e Page Down para ajustar o valor. Control Shift F6 repete o foco. F7 e F8 percorrem os textos. F9 inicia a revisão. F10 repete a última fala. F12 interrompe a leitura.",
        }
    end
    for key, value in pairs(labels) do
        if english then labels[key] = phrase(value, value) end
    end
    labels.help = localizedHelp[languageCode] or labels.help
    if languageCode == "en" then labels.help = labels.help:gsub("Tab changes tabs", "Tab moves to the next tab, Shift Tab to the previous tab") end
    if languageCode == "pt" then labels.help = labels.help:gsub("Tab troca de aba", "Tab avança de aba, Shift Tab volta à aba anterior") end
end

local function currentMenu()
    if not valid(navigation) then navigation = FindFirstOf("UINavPCComponent") end
    local sub = field(navigation, "ActiveSubWidget")
    if visible(sub) then return sub end
    local root = field(navigation, "ActiveWidget")
    if visible(root) then return root end
    return nil
end

local function findSkip(ownerClass)
    for _, owner in ipairs(FindAllOf(ownerClass) or {}) do
        local skip = field(owner, "SkipButton")
        local button = field(skip, "SkipButton")
        if call(owner, "IsInViewport") == true and visible(owner) and visible(skip) and visible(button)
            and call(skip, "IsSkipAvailable") == true then
            return skip, button, owner
        end
    end
end

local function skipHelp(opening)
    if opening then
        return phrase("Pular. Pressione Enter para pular a abertura.", "Skip. Press Enter to skip the opening.")
    end
    return phrase("Pressione Esc para selecionar Pular e Enter para acionar.",
        "Press Escape to select Skip, then Enter to activate it.")
end

local function focusSkip(skip, button)
    call(button, "SetFocus")
    call(skip, "OnNavigationFocusChanged", true)
end

local function clearStoryFocus()
    if call(storySkip, "IsFocusedByNavigation") == true then call(storySkip, "OnNavigationFocusChanged", false) end
end

local function disarmStorySkip()
    if not valid(storySkip) then return end
    if storySkipSelected then call(field(storySkip, "SkipButton"), "SetIsEnabled", false) end
    storySkipSelected = nil
    clearStoryFocus()
end

local function updateSkipFocus()
    local boot, bootButton = findSkip("BCS_BootNoticeWidget")
    local bootAddress = call(boot, "GetAddress")
    if bootAddress and bootAddress ~= bootSkipFocus and call(bootButton, "GetIsEnabled") ~= false then
        focusSkip(boot, bootButton)
        if send("focus", skipHelp(true)) then bootSkipFocus = bootAddress end
    elseif not bootAddress then
        bootSkipFocus = nil
    end
    local skip, button, owner = findSkip("BCS_ComicEventWidget")
    local address = call(skip, "GetAddress")
    if address ~= call(storySkip, "GetAddress") then storySkipSelected = nil end
    storySkip = skip
    if not address then return end
    if valid(field(owner, "ActiveSkipConfirm")) then storySkipSelected = nil end
    if not storySkipSelected then
        if call(button, "GetIsEnabled") ~= false then call(button, "SetIsEnabled", false) end
        clearStoryFocus()
    end
end

local function selectStorySkip(menu)
    local skip, button, owner = findSkip("BCS_ComicEventWidget")
    if not valid(skip) or valid(menu) or valid(field(owner, "ActiveSkipConfirm")) then return end
    storySkip, storySkipSelected = skip, call(skip, "GetAddress")
    call(button, "SetIsEnabled", true)
    focusSkip(skip, button)
    send("focus", phrase("Pular. Pressione Enter para acionar.", "Skip. Press Enter to activate."))
end

local function confirmFocusedSkip(menu)
    if valid(menu) then return false end
    local skip, button, owner = findSkip("BCS_ComicEventWidget")
    if storySkipSelected and storySkipSelected == call(skip, "GetAddress") and not valid(field(owner, "ActiveSkipConfirm")) then
        if call(button, "HasAnyUserFocus") ~= true then call(skip, "HandleButtonClicked") end
        return true
    end
    local boot, bootButton = findSkip("BCS_BootNoticeWidget")
    if bootSkipFocus and bootSkipFocus == call(boot, "GetAddress") then
        if call(bootButton, "HasAnyUserFocus") ~= true then call(boot, "HandleButtonClicked") end
        return true
    end
    return false
end

gameplay = dofile(SCRIPT_DIRECTORY .. "/gameplay.lua") {
    safe = safe, call = call, field = field, valid = valid, text = text, name = widgetName, visible = visible,
    language = function() return languageCode end,
    phrase = phrase,
    detailed = function() return modSettings.detailed() end,
    send = send,
    namedText = function(root, name)
        local value = ""
        walk(root, { remaining = 320 }, function(widget)
            if widgetName(widget) == name then value = widgetText(widget) end
            if value ~= "" then return false end
        end)
        return value
    end,
    read = function(widget)
        local output = {}
        inspect(widget, output, {}, { remaining = 90 }, 0)
        return table.concat(output, ". ")
    end,
}

modSettings = dofile(SCRIPT_DIRECTORY .. "/settings.lua") {
    safe = safe, call = call, field = field, valid = valid, text = text, name = widgetName, walk = walk,
    isSettings = function(menu) return isA(menu, "BCS_SettingMenuWidget") end,
    language = function() return languageCode end,
    phrase = phrase,
    directory = SCRIPT_DIRECTORY, languageChanged = refreshLanguage, send = send, log = log,
    subtitlesChanged = function()
        lastDialogue, dialogueKey, review, reviewIndex = nil, nil, {}, 0
    end,
}

local function describeControl(control, menu)
    local card = gameplay.describeHandCard(control, menu)
    if card then return card end
    local output, seen = {}, {}
    local replaceDrinks = gameplay.describeDrinkReplacement(control, menu)
    local slider
    if isA(menu, "BCS_SettingMenuWidget") or isA(menu, "BCS_SettingOptionList")
        or isA(control, "BCS_SettingVolumeRow") or isA(control, "UINavSlider") then
        slider = SLIDER_LABELS[field(control, "Item")]
        if not slider then
            local name = widgetName(control):lower():gsub("_", "")
            if name:find("fieldofview", 1, true) or name:find("fov", 1, true) then slider = SLIDER_LABELS[14] end
            if name:find("movespeed", 1, true) or name:find("movementspeed", 1, true) then slider = SLIDER_LABELS[15] end
        end
    end
    if replaceDrinks then
        append(output, seen, replaceDrinks)
    elseif slider then
        append(output, seen, phrase(slider[1], slider[2]))
        local value = widgetText(field(control, "ValueText"))
        if value == "" then
            -- Keep the actual displayed value for field of view and movement speed.
            inspect(control, output, seen, { remaining = 100, controlValues = true }, 0)
        end
        append(output, seen, value)
    else
        if modSettings.detailed() then
            inspect(control, output, seen, {
                remaining = 100, controlValues = true, skipSliders = isA(control, "UINavHorizontalComponent"),
            }, 0)
        end
        append(output, seen, widgetText(field(control, "NavText")))
        append(output, seen, widgetText(field(control, "NavRichText")))
        local value = widgetText(field(control, "ValueText"))
        if #output > 0 then append(output, seen, value) end
        if #output == 0 then
            inspect(control, output, seen, {
                remaining = 100, controlValues = true, skipSliders = isA(control, "UINavHorizontalComponent"),
            }, 0)
            append(output, seen, value)
        end
    end
    if #output == 0 and tostring(call(menu, "GetFullName")):match("^WB_Title_C ") then
        local link = TITLE_LINKS[widgetName(control)]
        if link then
            local label = widgetText(field(menu, link[1]))
            if label == "" then
                for _, sibling in ipairs(children(call(control, "GetParent"))) do
                    if widgetName(sibling) == link[1] then label = widgetText(sibling); break end
                end
            end
            append(output, seen, label ~= "" and label or phrase(link[2], link[3]))
        end
    end
    if #output == 0 then append(output, seen, gameplay.controlLabel(control, menu)) end
    if #output == 0 then append(output, seen, text(field(control, "ComponentText"))) end
    if #output == 0 then
        append(output, seen, widgetText(field(control, "LabelText")))
        append(output, seen, widgetText(field(control, "Label")))
        append(output, seen, text(call(control, "GetAccessibleText")))
        append(output, seen, text(call(field(control, "NavButton"), "GetAccessibleText")))
        append(output, seen, text(call(control, "GetToolTipText") or field(control, "ToolTipText")))
    end
    if #output == 0 then append(output, seen, labels.unavailable) end
    if call(control, "GetIsEnabled") == false or call(field(control, "NavButton"), "GetIsEnabled") == false then
        append(output, seen, labels.disabled)
    end
    return table.concat(output, ". ")
end

local function setDirection(widget, direction, target)
    if target then
        call(widget, "SetNavigationRuleExplicit", direction, target)
    else
        call(widget, "SetNavigationRuleBase", direction, STOP)
    end
end

local function settingsNavigation(menu)
    return isA(menu, "BCS_SettingMenuWidget") or isA(menu, "BCS_SettingOptionList")
        or (valid(menu) and isA(field(navigation, "ActiveWidget"), "BCS_SettingMenuWidget"))
end

local function updateSequence(menu, selection)
    local controls, addresses = {}, {}
    local inTitle = tostring(call(menu, "GetFullName")):match("^WB_Title_C ") ~= nil
    local inSettings = settingsNavigation(menu)
    walk(menu, { remaining = 900 }, function(widget)
        if call(widget, "GetIsEnabled") == false then return false end
        local button = field(widget, "NavButton")
        if not valid(button) then return end
        if call(widget, "CanBeNavigated") ~= false and call(button, "GetIsEnabled") ~= false then
            controls[#controls + 1] = {
                widget = widget, button = button, order = inTitle and TITLE_ORDER[widgetName(widget)] or nil,
                address = call(widget, "GetAddress"), treeIndex = #controls + 1,
            }
        end
        return false
    end)
    if inTitle then
        table.sort(controls, function(a, b)
            local left, right = a.order or math.huge, b.order or math.huge
            if left == right then return a.treeIndex < b.treeIndex end
            return left < right
        end)
    end
    local position
    local selected = call(selection, "GetAddress")
    for i, entry in ipairs(controls) do
        addresses[i] = tostring(entry.address)
        if entry.address == selected then position = i end
    end
    local nextKey = tostring(call(menu, "GetAddress")) .. ":" .. table.concat(addresses, ",")
    if sequenceKey == nextKey then return position, #controls, controls end
    sequenceKey = nextKey
    for i, entry in ipairs(controls) do
        local previous = controls[i - 1]
        local following = controls[i + 1]
        for _, widget in ipairs({ entry.widget, entry.button }) do
            setDirection(widget, UP, previous and previous.widget)
            setDirection(widget, DOWN, following and following.widget)
            if inSettings then
                -- The key handler decides when horizontal arrows adjust a slider or move focus.
                setDirection(widget, LEFT)
                setDirection(widget, RIGHT)
            elseif not isA(entry.widget, "UINavHorizontalComponent") then
                setDirection(widget, LEFT, previous and previous.widget)
                setDirection(widget, RIGHT, following and following.widget)
            end
        end
    end
    return position, #controls, controls
end

local function adjustSetting(menu, direction)
    if not isA(menu, "BCS_SettingMenuWidget") then return end
    if modSettings.adjust(menu, direction) then return end
    local control = field(menu, "CurrentComponent")
    if visible(control) and isA(control, "UINavHorizontalComponent") and call(control, "CanBeNavigated") ~= false then
        call(control, direction > 0 and "NavigateRight" or "NavigateLeft")
    end
end

local function moveInSettings(direction)
    local menu = currentMenu()
    if not settingsNavigation(menu) then return end
    if modSettings.adjust(menu, direction) then return end
    local control = field(menu, "CurrentComponent")
    if isA(menu, "BCS_SettingMenuWidget") and isA(control, "UINavSlider") then
        adjustSetting(menu, direction)
        return
    end
    local position, count, controls = updateSequence(menu, control)
    local nextIndex = position and position + direction or (direction > 0 and 1 or count)
    local nextItem = controls[nextIndex]
    if nextItem then call(nextItem.widget, "SetFocus") end
end

local function activeSettings(menu)
    if isA(menu, "BCS_SettingMenuWidget") then return menu end
end

local function restoreReturnInput()
    if returnGuard then
        call(returnGuard, "SetAllowReturnInput", true)
        returnGuard = nil
    end
end

local function updateReturnInput(menu)
    -- The game's Tab binding is a return action. Reserve Tab while a settings page is active.
    if not activeSettings(menu) or call(navigation, "GetCurrentInputType") == 3 then
        restoreReturnInput()
    elseif call(navigation, "AllowsReturnInput") == true then
        call(navigation, "SetAllowReturnInput", false)
        returnGuard = navigation
    end
end

local function nextSettingsTab(direction)
    local menu = activeSettings(currentMenu())
    modSettings.ensure(menu)
    local switcher = field(menu, "UINavSwitcher")
    local index = call(switcher, "GetActiveWidgetIndex")
    local count = call(switcher, "GetChildrenCount")
    if index and count and count > 1 then
        local nextIndex = (index + direction) % count
        if not modSettings.openTab(menu, nextIndex) then call(menu, "GoToSection", nextIndex) end
    end
end

local function settingsTabMessage(menu)
    local settings = activeSettings(menu)
    local switcher = field(settings, "UINavSwitcher")
    local index = call(switcher, "GetActiveWidgetIndex")
    local count = call(switcher, "GetChildrenCount")
    if not index or not count or index < 0 or index >= count then
        sectionKey = nil
        return ""
    end
    local key = tostring(call(settings, "GetAddress")) .. ":" .. tostring(index)
    if sectionKey == key then return "" end
    local tabs = {}
    walk(settings, { remaining = 350 }, function(widget)
        if isA(widget, "BCS_SettingTabButton") then
            local output = {}
            inspect(widget, output, {}, { remaining = 45 }, 0)
            tabs[#tabs + 1] = table.concat(output, ". ")
            return false
        end
    end)
    local title = tabs[index + 1] or ""
    return modSettings.detailed() and labels.tab:format(index + 1, count, title) or title, key
end

local function focusedIn(root, remaining, depth)
    if depth > 32 or remaining.count <= 0 or not visible(root) then return nil end
    remaining.count = remaining.count - 1
    if (depth > 0 or isA(root, "UINavComponent"))
        and (call(root, "HasAnyUserFocus") == true or call(field(root, "NavButton"), "HasAnyUserFocus") == true) then
        return root
    end
    if isA(root, "UserWidget") then
        return focusedIn(field(field(root, "WidgetTree"), "RootWidget"), remaining, depth + 1)
    end
    if isA(root, "PanelWidget") then
        local count = math.min(call(root, "GetChildrenCount") or 0, remaining.count)
        for i = 0, count - 1 do
            local focused = focusedIn(call(root, "GetChildAt", i), remaining, depth + 1)
            if focused then return focused end
        end
    end
    return nil
end

local function modalText(menu)
    local output, seen = {}, {}
    for _, name in ipairs({ "MessageText", "Text_Title", "Text_SubTitle", "Text_Body" }) do
        append(output, seen, widgetText(field(menu, name)))
    end
    return table.concat(output, ". ")
end

local function isHelpDialog(menu)
    return isA(menu, "BCS_TutorialDialogWidget") or isA(menu, "BCS_FamTrickHelpDialogWidget")
        or isA(menu, "BCS_SoulTrickHelpDialogWidget") or isA(menu, "BCS_TipsListWidget")
end

local function growthHelp(widget)
    local xp, level, rows, row = {}, {}, {}
    walk(widget, { remaining = 350 }, function(child)
        local name = widgetName(child)
        local value = widgetText(child)
        if value == "" then return end
        if name == "Text_CurrentXP" or name == "Text_NextXP" then
            xp[name] = value
        elseif name == "Text_CurrentLevel" or name == "Text_MaxLevel" then
            level[name] = value
        elseif name == "Text_Category" then
            row = { value }
            rows[#rows + 1] = row
        elseif row and (name == "Text_Old" or name == "Text_New") then
            row[#row + 1] = value
        end
    end)
    local output = {}
    local function range(label, current, maximum)
        if current then
            output[#output + 1] = label .. " " .. current
                .. (maximum and phrase(" de ", " of ") .. maximum or "")
        end
    end
    range(phrase("Nível", "Level"), level.Text_CurrentLevel, level.Text_MaxLevel)
    range(phrase("Experiência", "Experience"), xp.Text_CurrentXP, xp.Text_NextXP)
    for _, values in ipairs(rows) do
        output[#output + 1] = values[1] .. (values[2] and ", " .. values[2] or "")
            .. (values[3] and phrase(" para ", " to ") .. values[3] or "")
    end
    return output
end

local function helpText(widget, class)
    local output, seen = {}, {}
    if class == "handDiscard" then
        append(output, seen, text(field(widget, "DiscardMessage")))
        local selection = field(widget, "DiscardSelection")
        local required = call(selection, "GetRequiredCount")
        if type(required) == "number" and required > 0 then
            output[#output + 1] = phrase("Marque %d carta(s) com Enter e escolha Descartar",
                "Mark %d card(s) with Enter, then choose Discard"):format(required)
        end
        return output
    end
    for _, name in ipairs({ "Text_Title", "Text_SubTitle", "Text_Body" }) do
        append(output, seen, widgetText(field(widget, name)))
    end
    inspect(widget, output, seen, { remaining = 500, skipButtons = true, skipDialogue = true }, 0)
    if class == "BCS_BootNoticeWidget" and #output > 0 and call(field(widget, "SkipButton"), "IsSkipAvailable") ~= true then
        local last = output[#output]
        output[#output] = last .. (last:match("[.!?]$") and " " or ". ")
            .. phrase("Pressione qualquer tecla para começar.", "Press any key to start.")
    elseif class == "BCS_InputGuideWidget" or class == "BCS_OperateGuideItem" then
        local action = field(field(widget, "KeyGlyph"), "Action") or field(widget, "Action")
        local library = StaticFindObject("/Script/Bacchus.Default__BCS_ButtonGuideLibrary")
        if #output == 0 then
            local actions = { [0] = phrase("Menu", "Menu"), phrase("Confirmar", "Confirm"),
                phrase("Selecionar", "Select"), phrase("Interagir", "Interact"),
                phrase("Mover", "Move"), phrase("Voltar", "Back") }
            append(output, seen, actions[action] or "")
        end
        if type(action) == "number" then
            local key = text(call(library, "GetButtonGuideText", widget, action))
            key = key:gsub("[\239][\188\189][\128-\191]", function(wide)
                local code = utf8.codepoint(wide)
                return code >= 0xFF01 and code <= 0xFF5E and utf8.char(code - 0xFEE0) or wide
            end)
            append(output, seen, key)
        end
    elseif class == "WB_MainGame_DrinkDeckBonus_C" then
        local coins = widgetText(field(widget, "TextBlock_CoinBonus"))
        if coins ~= "" then
            local label = phrase("Moedas de bônus, ", "Bonus coins, ") .. coins
            for i, line in ipairs(output) do
                if line == coins then output[i] = label end
            end
        end
    elseif class == "WB_Common_TrickCancelButton_C" and #output > 0 then
        output[1] = phrase("Voltar cancela a seleção de alvo", "Go back to cancel target selection")
    end
    return output
end

local function readHelp(menu)
    local active, visibleHelp, newHelp = {}, {}, {}
    helpLines = {}
    local function capture(widget, class)
        if not visible(widget) then return end
        local address = call(widget, "GetAddress")
        if not address or active[address] then return end
        local lines = class == "BCS_GrowthScreenWidget" and growthHelp(widget) or {}
        if #lines == 0 then lines = helpText(widget, class) end
        local content = table.concat(lines, ". ")
        if content == "" then return end
        if class == "glassGuide" then
            local prompt = content:lower():gsub("[%.!]+$", "")
            if prompt == "escolha" or prompt == "choose" or prompt == "escolha um copo" or prompt == "choose a glass" then
                return
            end
        end
        active[address] = content
        for _, line in ipairs(lines) do helpLines[#helpLines + 1] = line end
        visibleHelp[#visibleHelp + 1] = content
        if helpMessages[address] ~= content then newHelp[#newHelp + 1] = content end
    end
    if isHelpDialog(menu) then capture(menu) end
    if field(menu, "bDiscardMode") == true then capture(menu, "handDiscard") end
    for _, class in ipairs({ "BCS_BootNoticeWidget", "BCS_GrowthScreenWidget", "BCS_MessageBlackBeltWidget",
        "BCS_InputGuideWidget", "BCS_TutorialDialogWidget", "BCS_FamTrickHelpDialogWidget",
        "BCS_SoulTrickHelpDialogWidget" }) do
        for _, widget in ipairs(FindAllOf(class) or {}) do
            if call(widget, "IsInViewport") == true and (not isHelpDialog(widget) or not valid(menu) or menu == widget) then
                capture(widget, class)
            end
        end
    end
    if field(FindFirstOf("BCS_MainGameSubsystem"), "bIsGamePhase") == true then
        for _, class in ipairs(DUEL_HELP_PANELS) do
            for _, widget in ipairs(FindAllOf(class) or {}) do
                if call(widget, "IsInViewport") == true then capture(widget, class) end
            end
        end
        if not valid(menu) then
            for _, hud in ipairs(FindAllOf("WB_MainGame_C") or {}) do
                if call(hud, "IsInViewport") == true then
                    walk(hud, { remaining = 240 }, function(widget)
                        if isA(widget, "BCS_OperateGuideItem") then
                            capture(widget, "BCS_OperateGuideItem")
                            return false
                        end
                        if widgetName(widget) == "SelectGlassGuide" then
                            capture(widget, "glassGuide")
                            return false
                        end
                    end)
                end
            end
        end
    end
    lastHelp = #visibleHelp > 0 and table.concat(visibleHelp, ". ") or nil
    if #newHelp == 0 or send("dialogue", table.concat(newHelp, ". ")) then helpMessages = active end
end

local function readDialogue()
    if not valid(dialogue) then dialogue = FindFirstOf("BCS_DialogueSubsystem") end
    if not modSettings.subtitlesEnabled() then return end
    if field(dialogue, "bDialogueVisible") ~= true then
        dialogueKey = nil
        return
    end
    local request = field(dialogue, "CurrentDialogueRequest")
    local line = text(safe(function() return request.Text end))
    if line == "" then line = text(field(dialogue, "CurrentDialogueText")) end
    if line == "" then return end
    local address = call(dialogue, "GetAddress")
    local id = safe(function() return request.RequestID end) or field(dialogue, "DialogueRequestId")
    local key = tostring(address) .. ":" .. tostring(id) .. ":" .. line
    if dialogueKey ~= key then
        lastDialogue = line
        if send("dialogue", line) then dialogueKey = key end
    end
end

local function readApproachMessage()
    local line = text(call(dialogue, "GetApproachMessage"))
    if line == "" then
        approachMessage = nil
    elseif line ~= approachMessage and send("dialogue", line) then
        approachMessage = line
    end
end

local function poll()
    scanCount = scanCount + 1
    if scanCount % 20 == 1 then
        if not wasConnected then send("ping") end
        initClasses()
        refreshLanguage()
        navigation = FindFirstOf("UINavPCComponent")
        dialogue = FindFirstOf("BCS_DialogueSubsystem")
    end
    local menu = currentMenu()
    modSettings.update(menu)
    updateReturnInput(menu)
    local nextMenu = call(menu, "GetAddress")
    local newMenu = menuKey ~= nextMenu
    if newMenu then
        review, reviewIndex, focusKey, menuPromptKey = {}, 0, nil, nil
    end
    local control = field(menu, "CurrentComponent")
    if not visible(control) then control = focusedIn(menu, { count = 180 }, 0) end
    local position, count = updateSequence(menu, control)
    local focusLabel = visible(control) and describeControl(control, menu) or nil
    focusText = focusLabel
    local detailed = modSettings.detailed()
    if focusText and position and detailed then
        focusText = focusText .. ". " .. labels.position:format(position, count)
    end
    local context = isHelpDialog(menu) and "" or modalText(menu)
    local prompt = gameplay.menuPrompt(menu, count, position and control)
    local action = prompt ~= menuPromptKey and prompt or ""
    local tabMessage, nextSection = settingsTabMessage(menu)
    local nextFocus = tostring(call(control, "GetAddress")) .. ":" .. tostring(focusLabel) .. ":" .. tostring(detailed) .. ":" .. context
    if nextFocus ~= focusKey or tabMessage ~= "" or action ~= "" then
        local message = focusText or ""
        if tabMessage ~= "" then message = tabMessage .. (message ~= "" and ". " .. message or "") end
        if context ~= "" and (newMenu or not focusText) then
            message = message == "" and context or context .. ". " .. message
        end
        if action ~= "" then message = action .. (message == "" and "" or " " .. message) end
        if message == "" or send("focus", message) then
            focusKey, menuKey = nextFocus, nextMenu
            if action ~= "" then menuPromptKey = action end
            if nextSection then
                sectionKey = nextSection
                review, reviewIndex = {}, 0
            end
        end
    end
    readDialogue()
    readApproachMessage()
    gameplay.update(menu, dialogue)
    readHelp(menu)
    updateSkipFocus()
end

local function collectReview()
    local output, seen = {}, {}
    local menu = currentMenu()
    local budget = { remaining = 1200, controlValues = true, skipDialogue = true }
    if valid(menu) then
        inspect(menu, output, seen, budget, 0)
    end
    if not (isA(menu, "BCS_SettingConfirmDialog") or isHelpDialog(menu)
        or isA(menu, "BCS_ChoiceListWidget") or isA(menu, "BCS_DifficultySelectDialog")) then
        local controller = FindFirstOf("PlayerController")
        local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
        local roots = {}
        if valid(controller) and valid(library) and valid(UI.UserWidget) then
            safe(function() library:GetAllWidgetsOfClass(controller, roots, UI.UserWidget, true) end)
            roots = roots.FoundWidgets or roots
        end
        if #roots == 0 then
            for _, root in ipairs(FindAllOf("UserWidget") or {}) do
                if call(root, "IsInViewport") == true then roots[#roots + 1] = root end
            end
        end
        for i = 1, #roots do inspect(roots[i], output, seen, budget, 0) end
    end
    if field(dialogue, "bDialogueVisible") == true and lastDialogue then append(output, seen, lastDialogue) end
    append(output, seen, approachMessage or "")
    for _, line in ipairs(helpLines) do append(output, seen, line) end
    append(output, seen, gameplay.repeatAction(menu))
    review, reviewIndex = output, 0
end

local function reviewStep(delta, refresh)
    if refresh or #review == 0 then collectReview() end
    if #review == 0 then return send("review", labels.noText) end
    local nextIndex = reviewIndex == 0 and (delta > 0 and 1 or #review) or reviewIndex + delta
    if nextIndex < 1 then return send("review", labels.startReview) end
    if nextIndex > #review then return send("review", labels.endReview) end
    reviewIndex = nextIndex
    send("review", ("%d / %d. %s"):format(reviewIndex, #review, review[reviewIndex]))
end

local function bind(key, callback, modifiers)
    RegisterKeyBind(key, modifiers or SHIFT_CTRL, function()
        ExecuteInGameThread(function()
            if changingMap then return end
            local ok, err = pcall(callback)
            if not ok then log(err) end
        end)
    end)
end

local lastError
LoopInGameThreadWithDelay(160, function()
    if changingMap then return false end
    local ok, err = pcall(poll)
    if not ok and err ~= lastError then log(err) end
    lastError = err
    return false
end)

local motionError
LoopInGameThreadWithDelay(0, function()
    if changingMap then return false end
    if storySkip and not storySkipSelected then clearStoryFocus() end
    if not gameplay.motionActive() then return false end
    local ok, err = pcall(function() gameplay.updateMotion(currentMenu(), dialogue) end)
    if not ok and err ~= motionError then log(err) end
    motionError = err
    return false
end)

bind(Key.F6, function()
    local action = gameplay.repeatAction(currentMenu())
    if focusText then send("review", focusText)
    elseif action ~= "" then send("review", action)
    else reviewStep(1, true) end
end)
bind(Key.F7, function() reviewStep(-1, false) end)
bind(Key.F8, function() reviewStep(1, false) end)
bind(Key.F9, function() reviewStep(1, true) end)
bind(Key.F10, function() send("review", lastHelp or approachMessage or lastDialogue or labels.noText) end)
bind(Key.F1, function()
    local menu = currentMenu()
    local control = field(menu, "CurrentComponent")
    if not visible(control) then control = focusedIn(menu, { count = 180 }, 0) end
    local action = gameplay.actionHelp(menu, control)
    if action and lastHelp then action = action .. " " .. lastHelp end
    if not valid(menu) and findSkip("BCS_ComicEventWidget") then action = skipHelp(false) end
    if not valid(menu) and findSkip("BCS_BootNoticeWidget") then action = skipHelp(true) end
    send("review", action or lastHelp or labels.help)
end, {})
bind(Key.F2, function()
    local menu = currentMenu()
    local action = gameplay.repeatAction(menu)
    local context = isHelpDialog(menu) and "" or modalText(menu)
    if context ~= "" then action = action == "" and context or action .. " " .. context end
    if focusText then action = action == "" and focusText or action .. " " .. focusText end
    send("review", action ~= "" and action or labels.noText)
end, {})
bind(Key.T, function() send("review", gameplay.readStatus()) end, {})
bind(Key.M, function() gameplay.openStatus(currentMenu()) end, {})
bind(Key.B, function() send("review", gameplay.readDrinks(currentMenu())) end, {})
bind(Key.C, function() send("review", gameplay.readCoins()) end, {})
bind(Key.F5, function() gameplay.focusNearby(currentMenu()) end, {})
bind(Key.U, function() gameplay.chooseNearby(currentMenu(), -1) end, {})
bind(Key.I, function() gameplay.chooseNearby(currentMenu(), 1) end, {})
bind(Key.P, function() gameplay.toggleNavigation(currentMenu(), dialogue) end, {})
bind(Key.J, function() gameplay.turnInExploration(currentMenu(), -1) end, {})
bind(Key.L, function() gameplay.turnInExploration(currentMenu(), 1) end, {})
bind(Key.E, function() gameplay.interactNearby(currentMenu(), dialogue, true) end, {})
bind(Key.RETURN, function()
    local menu = currentMenu()
    if not confirmFocusedSkip(menu) and not modSettings.confirm(menu) then gameplay.interactNearby(menu, dialogue, false) end
end, {})
bind(Key.TAB, function() nextSettingsTab(1) end, {})
bind(Key.TAB, function() nextSettingsTab(-1) end, { ModifierKey.SHIFT })
bind(Key.LEFT_ARROW, function()
    disarmStorySkip()
    moveInSettings(-1)
    gameplay.turnInExploration(currentMenu(), -1, true)
end, {})
bind(Key.RIGHT_ARROW, function()
    disarmStorySkip()
    moveInSettings(1)
    gameplay.turnInExploration(currentMenu(), 1, true)
end, {})
bind(Key.UP_ARROW, disarmStorySkip, {})
bind(Key.DOWN_ARROW, disarmStorySkip, {})
bind(Key.PAGE_UP, function() adjustSetting(currentMenu(), 1) end, {})
bind(Key.PAGE_DOWN, function() adjustSetting(currentMenu(), -1) end, {})
bind(Key.ESCAPE, function()
    local menu = currentMenu()
    if modSettings.cancel(menu) then return end
    local settings = activeSettings(menu)
    if settings and returnGuard then call(settings, "RequestClose") end
    selectStorySkip(menu)
end, {})
bind(Key.F12, function() send("stop") end)

local function resetScene()
    restoreReturnInput()
    gameplay.reset()
    modSettings.reset()
    navigation, dialogue, dialogueKey, focusKey, menuKey = nil, nil, nil, nil, nil
    menuPromptKey = nil
    approachMessage = nil
    helpMessages, helpLines, lastHelp = {}, {}, nil
    sequenceKey, sectionKey = nil, nil
    focusText, lastDialogue, review, reviewIndex = nil, nil, {}, 0
    bootSkipFocus, storySkip, storySkipSelected = nil, nil, nil
    scanCount = 0
end

RegisterLoadMapPreHook(function()
    changingMap = true
    resetScene()
end)

RegisterLoadMapPostHook(function()
    changingMap = false
    resetScene()
end)

startBridge()
modSettings.startStartupCheck()
log("Loaded. F1 for help.")
