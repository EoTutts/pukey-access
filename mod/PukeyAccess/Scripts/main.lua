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
    ["What's new?"] = { "¿Qué hay de nuevo?", "Quoi de neuf ?", "Yenilikler neler?" },
    ["Back to update"] = { "Volver a la actualización", "Retour à la mise à jour", "Güncellemeye dön" },
    ["No release notes available."] = { "No hay notas de la versión disponibles.", "Aucune note de version disponible.", "Sürüm notları mevcut değil." },
    ["Page %d of %d."] = { "Página %d de %d.", "Page %d sur %d.", "Sayfa %d / %d." },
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
local extendedTranslations = {
    ["de"] = {
        ["Same as game"] = "Wie im Spiel",
        ["Mod language"] = "Mod-Sprache",
        ["Subtitles"] = "Untertitel",
        ["Yes"] = "Ja",
        ["No"] = "Nein",
        ["Verbosity"] = "Ausführlichkeit",
        ["Detailed"] = "Ausführlich",
        ["Short"] = "Kurz",
        ["Check for updates"] = "Nach Updates suchen",
        ["Check for updates on startup"] = "Beim Start nach Updates suchen",
        ["An update check is already in progress."] = "Eine Update-Suche läuft bereits.",
        ["Checking for updates."] = "Updates werden gesucht.",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s ist verfügbar. Jetzt aktualisieren? Das Spiel wird neu gestartet.",
        ["Downloading the update. The game will restart after verification."] = "Update wird heruntergeladen. Das Spiel wird nach der Prüfung neu gestartet.",
        ["Pukey Access %s is up to date."] = "Pukey Access %s ist aktuell.",
        ["Could not check for updates."] = "Updates konnten nicht gesucht werden.",
        ["Could not open the update confirmation."] = "Die Update-Bestätigung konnte nicht geöffnet werden.",
        ["What's new?"] = "Was gibt es Neues?",
        ["Back to update"] = "Zurück zum Update",
        ["No release notes available."] = "Keine Versionshinweise verfügbar.",
        ["Page %d of %d."] = "Seite %d von %d.",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "Änderungen werden sofort gespeichert. Untertitel steuern Dialogtext und Sprachausgabe.",
        ["Could not save mod preferences."] = "Mod-Einstellungen konnten nicht gespeichert werden.",
        ["The updater is unavailable. Run the Pukey Access installer."] = "Das Update-Programm ist nicht verfügbar. Führe das Pukey Access-Installationsprogramm aus.",
        ["Could not start the updater."] = "Das Update-Programm konnte nicht gestartet werden.",
        ["Master volume"] = "Gesamtlautstärke",
        ["Music volume"] = "Musiklautstärke",
        ["Sound effects volume"] = "Lautstärke der Soundeffekte",
        ["Voice volume"] = "Stimmenlautstärke",
        ["Field of view"] = "Sichtfeld",
        ["Movement speed"] = "Bewegungsgeschwindigkeit",
        ["Streaming guidelines"] = "Streaming-Richtlinien",
        ["Report an issue"] = "Problem melden",
        ["Checked"] = "Aktiviert",
        ["Unchecked"] = "Deaktiviert",
        ["Unavailable"] = "Nicht verfügbar",
        ["No readable text here."] = "Hier ist kein lesbarer Text.",
        ["End of text."] = "Textende.",
        ["Start of text."] = "Textanfang.",
        ["Unlabelled control"] = "Unbeschriftetes Steuerelement",
        ["%d of %d"] = "%d von %d",
        ["Tab %d of %d. %s"] = "Registerkarte %d von %d. %s",
        ["Skip. Press Enter to skip the opening."] = "Überspringen. Drücke Enter, um den Vorspann zu überspringen.",
        ["Press any key to start."] = "Drücke eine beliebige Taste, um zu beginnen.",
        ["Press Escape to select Skip, then Enter to activate it."] = "Drücke Escape, um Überspringen auszuwählen, dann Enter zum Bestätigen.",
        ["Skip. Press Enter to activate."] = "Überspringen. Drücke Enter zum Bestätigen.",
        [" of "] = " von ",
        [" to "] = " auf ",
        ["Level"] = "Stufe",
        ["Experience"] = "Erfahrung",
        ["Mark %d card(s) with Enter, then choose Discard"] = "Markiere %d Karte(n) mit Enter und wähle dann Ablegen",
        ["Menu"] = "Menü",
        ["Confirm"] = "Bestätigen",
        ["Select"] = "Auswählen",
        ["Interact"] = "Interagieren",
        ["Move"] = "Bewegen",
        ["Back"] = "Zurück",
        ["Bonus coins, "] = "Bonusmünzen, ",
        ["Go back to cancel target selection"] = "Gehe zurück, um die Zielauswahl abzubrechen",
        ["coin"] = "Münze",
        ["coins"] = "Münzen",
        ["Coin balance unavailable."] = "Münzstand nicht verfügbar.",
        ["Replace drinks"] = "Getränke austauschen",
        [". Free"] = ". Kostenlos",
        [". Costs "] = ". Kosten: ",
        [". Balance of "] = ". Guthaben: ",
        ["Help"] = "Hilfe",
        ["Play with these drinks"] = "Mit diesen Getränken spielen",
        ["Drink information"] = "Getränkeinformationen",
        ["Round information"] = "Rundeninformationen",
        ["Coin information"] = "Münzinformationen",
        ["Level information"] = "Stufeninformationen",
        ["Trick help"] = "Trick-Hilfe",
        ["Femme's rule"] = "Regel von Femme",
        ["Soul trick"] = "Seelentrick",
        ["View hand"] = "Hand ansehen",
        ["View status"] = "Status ansehen",
        ["Previous page"] = "Vorherige Seite",
        ["Next page"] = "Nächste Seite",
        ["Face-down card"] = "Verdeckte Karte",
        [". Sealed"] = ". Versiegelt",
        ["Marked for discard. Press Enter to unmark."] = "Zum Ablegen markiert. Mit Enter die Markierung aufheben.",
        ["Press Enter to mark this card for discard."] = "Drücke Enter, um diese Karte zum Ablegen zu markieren.",
        ["Cannot use now. The card is sealed."] = "Jetzt nicht verwendbar. Die Karte ist versiegelt.",
        ["This card is not played manually."] = "Diese Karte wird nicht manuell gespielt.",
        ["Cannot use now. Intoxication is too low."] = "Jetzt nicht verwendbar. Der Rauschgrad ist zu niedrig.",
        ["Cannot use now. A rule from Femme prevents it."] = "Jetzt nicht verwendbar. Eine Regel von Femme verhindert es.",
        ["Cannot use now. This type of trick is locked."] = "Jetzt nicht verwendbar. Diese Art von Trick ist gesperrt.",
        ["Cannot use now. Not enough coins."] = "Jetzt nicht verwendbar. Zu wenige Münzen.",
        ["Cannot use now. No eligible glass for this card."] = "Jetzt nicht verwendbar. Kein gültiges Glas für diese Karte.",
        ["Cannot use now."] = "Jetzt nicht verwendbar.",
        ["The game did not report availability."] = "Das Spiel meldet keine Verfügbarkeit.",
        ["Requirements met. You can play it during the trick phase."] = "Bedingungen erfüllt. In der Trickphase spielbar.",
        ["Wait for the current action to finish."] = "Warte, bis die aktuelle Aktion beendet ist.",
        ["You can use it now."] = "Jetzt verwendbar.",
        ["Focused card"] = "Fokussierte Karte",
        ["Required intoxication %d"] = "Benötigter Rauschgrad %d",
        ["Focused card. Use screen text review to read its description."] = "Fokussierte Karte. Nutze die Textüberprüfung, um die Beschreibung zu lesen.",
        ["No drink selection has been shown this turn."] = "In diesem Zug wurde noch keine Getränkeauswahl angezeigt.",
        ["View status or View hand is unavailable on this screen."] = "Status oder Hand ansehen ist auf diesem Bildschirm nicht verfügbar.",
        ["Select the bathroom door on the radar and press E to open the passage."] = "Wähle die Badezimmertür auf dem Radar und drücke E, um den Durchgang zu öffnen.",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "Die Tür zur Bar liegt hinter dem Badezimmereingang. Kein offener Durchgang gefunden.",
        ["Auto-navigation stopped. Could not reach the target."] = "Automatische Navigation beendet. Ziel konnte nicht erreicht werden.",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "Wähle mit den Pfeiltasten und bestätige mit Enter. B liest die Getränke, C die Münzen.",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U und I wechseln zwischen Objekten. P startet die Auto-Navigation. F5 richtet die Kamera zum Ziel. E interagiert in Reichweite.",
        [" Use left or right. Press Enter to confirm."] = " Nutze Links oder Rechts. Drücke Enter zum Bestätigen.",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " Nutze Links oder Rechts. Bestätige mit Enter. B liest die Getränke, C die Münzen. M öffnet den Status, falls verfügbar.",
        ["Bar entrance"] = "Bareingang",
        ["Back room door"] = "Hinterzimmertür",
        ["Gramophone"] = "Grammophon",
        ["Gramophone box"] = "Grammophonkasten",
        ["Stack of books"] = "Bücherstapel",
        ["Wall mirror"] = "Wandspiegel",
        ["Painting on the right"] = "Gemälde rechts",
        ["Painting on the left"] = "Gemälde links",
        ["Armor"] = "Rüstung",
        ["Counter shelf"] = "Regal am Tresen",
        ["Femme's wallet"] = "Femmes Geldbörse",
        ["Bathroom mirror"] = "Badezimmerspiegel",
        ["Stool"] = "Hocker",
        ["Bathroom door"] = "Badezimmertür",
        ["Door to the bar"] = "Tür zur Bar",
        ["Point of interest 1"] = "Interessanter Punkt 1",
        ["Point of interest 2"] = "Interessanter Punkt 2",
        ["Special point of interest"] = "Besonderer interessanter Punkt",
        ["Bathroom painting"] = "Gemälde im Badezimmer",
        ["Bar table"] = "Bartisch",
        ["Box"] = "Kiste",
        ["Side of Femme's room"] = "Seite von Femmes Zimmer",
        ["Under Femme's table"] = "Unter Femmes Tisch",
        ["Bathroom corner"] = "Badezimmerecke",
        ["Chest"] = "Truhe",
        ["Femme's room door"] = "Tür zu Femmes Zimmer",
        ["Femme's documents"] = "Femmes Dokumente",
        ["Femme's chair"] = "Femmes Stuhl",
        ["Femme's note"] = "Femmes Notiz",
        ["Stool by the armor"] = "Hocker bei der Rüstung",
        ["Bar painting"] = "Gemälde in der Bar",
        ["Painting in Femme's room"] = "Gemälde in Femmes Zimmer",
        ["Painting by the bathroom door"] = "Gemälde neben der Badezimmertür",
        ["Drinks shown for this turn."] = "Getränke dieser Runde.",
        ["1 serving"] = "1 Portion",
        ["%d servings"] = "%d Portionen",
        [", strength %d."] = ", Stärke %d.",
        ["Choose the drinks for the roulette."] = "Wähle die Getränke für das Roulette.",
        ["Choose an option."] = "Wähle eine Option.",
        ["Instructions."] = "Anweisungen.",
        ["Your hand."] = "Deine Hand.",
        ["Showdown status."] = "Duellstatus.",
        ["Choose %d card(s) to discard."] = "Wähle %d Karte(n) zum Ablegen.",
        ["Choose a trick or action."] = "Wähle einen Trick oder eine Aktion.",
        ["Choose a trick."] = "Wähle einen Trick.",
        ["Glass %d of %d"] = "Glas %d von %d",
        ["left"] = "links",
        ["center"] = "Mitte",
        ["right"] = "rechts",
        ["Left glass"] = "Linkes Glas",
        ["Center glass"] = "Mittleres Glas",
        ["Right glass"] = "Rechtes Glas",
        ["Target %d of %d. "] = "Ziel %d von %d. ",
        [". Hidden strength."] = ". Stärke verborgen.",
        [". Strength "] = ". Stärke ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "Dein Rauschgrad: %d von %d. Femme: %d von %d.",
        ["plus"] = "plus",
        ["minus"] = "minus",
        ["Your intoxication"] = "Dein Rauschgrad",
        ["Femme's intoxication"] = "Femmes Rauschgrad",
        ["Your intoxication limit"] = "Deine Rauschgrenze",
        ["Femme's intoxication limit"] = "Femmes Rauschgrenze",
        ["No showdown scoreboard on this screen."] = "Kein Duell-Ergebnis auf diesem Bildschirm.",
        ["Turn %d. "] = "Zug %d. ",
        ["Interactive object %d"] = "Interaktives Objekt %d",
        ["behind"] = "hinten",
        ["ahead"] = "vorn",
        [", behind"] = ", hinten",
        ["meter"] = "Meter",
        ["meters"] = "Meter",
        [" Object %d of %d."] = " Objekt %d von %d.",
        ["No nearby interactive objects."] = "Keine interaktiven Objekte in der Nähe.",
        ["Looking toward "] = "Blick auf ",
        ["Nearby object: "] = "Objekt in der Nähe: ",
        [". In reach. Press E."] = ". In Reichweite. Drücke E.",
        ["Looking for another passage."] = "Ein anderer Durchgang wird gesucht.",
        ["The bathroom passage is closed."] = "Der Badezimmerdurchgang ist geschlossen.",
        ["Auto-navigation cancelled."] = "Automatische Navigation abgebrochen.",
        ["Select a target with U or I."] = "Wähle ein Ziel mit U oder I.",
        ["Walking toward "] = "Gehe zu ",
        ["Heading to the bathroom entrance."] = "Gehe zum Badezimmereingang.",
        ["No passage to the target was found."] = "Kein Durchgang zum Ziel gefunden.",
        [" and %d more"] = " und %d weitere",
        ["Objects on the radar. "] = "Objekte auf dem Radar. ",
        ["Radar. "] = "Radar. ",
        ["Use the arrows to review the hand."] = "Nutze die Pfeiltasten, um die Hand anzusehen.",
        ["Choose a glass as the card's target."] = "Wähle ein Glas als Ziel der Karte.",
        [" One valid target."] = " Ein gültiges Ziel.",
        [" %d valid targets."] = " %d gültige Ziele.",
        ["Choose a glass."] = "Wähle ein Glas.",
        [" One glass available."] = " Ein Glas verfügbar.",
        [" %d glasses available."] = " %d Gläser verfügbar.",
        ["View status."] = "Status ansehen.",
        ["Press E to interact with the target."] = "Drücke E, um mit dem Ziel zu interagieren.",
        ["Press E or Enter to interact."] = "Drücke E oder Enter zum Interagieren.",
        [". In reach."] = ". In Reichweite.",
        ["Press Enter to continue."] = "Drücke Enter zum Fortfahren.",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access. F1 für Hilfe. F2 wiederholt die aktuelle Aktion. T liest Zug und Punktestand. M öffnet Status oder Hand, falls verfügbar. B liest Getränke, C Münzen. U und I wechseln zwischen Objekten. P startet oder beendet die Auto-Navigation. F5 richtet die Kamera aus. Halte Links oder Rechts zum Drehen. Hoch und Runter bewegen dich. E interagiert mit dem Radarziel in Reichweite. In Menüs navigierst du mit den Pfeiltasten und bestätigst mit Enter. In Einstellungen wechseln Tab und Umschalt Tab die Registerkarten. Hoch und Runter wählen Optionen, Escape geht zurück. Schieberegler: Links, Rechts, Bild auf oder Bild ab. Steuerung Umschalt F6 wiederholt den Fokus. F7 und F8 lesen vorherigen und nächsten Text. F9 aktualisiert die Textüberprüfung. F10 wiederholt die letzte Aussage. F12 stoppt die Sprachausgabe.",
    },
    ["it"] = {
        ["Same as game"] = "Come nel gioco",
        ["Mod language"] = "Lingua della mod",
        ["Subtitles"] = "Sottotitoli",
        ["Yes"] = "Sì",
        ["No"] = "No",
        ["Verbosity"] = "Verbosità",
        ["Detailed"] = "Dettagliata",
        ["Short"] = "Breve",
        ["Check for updates"] = "Controlla aggiornamenti",
        ["Check for updates on startup"] = "Controlla aggiornamenti all’avvio",
        ["An update check is already in progress."] = "È già in corso un controllo degli aggiornamenti.",
        ["Checking for updates."] = "Ricerca aggiornamenti in corso.",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s è disponibile. Aggiornare ora? Il gioco verrà riavviato.",
        ["Downloading the update. The game will restart after verification."] = "Download dell’aggiornamento. Il gioco verrà riavviato dopo la verifica.",
        ["Pukey Access %s is up to date."] = "Pukey Access %s è aggiornato.",
        ["Could not check for updates."] = "Impossibile verificare gli aggiornamenti.",
        ["Could not open the update confirmation."] = "Impossibile aprire la conferma dell’aggiornamento.",
        ["What's new?"] = "Novità?",
        ["Back to update"] = "Torna all’aggiornamento",
        ["No release notes available."] = "Nessuna nota di rilascio disponibile.",
        ["Page %d of %d."] = "Pagina %d di %d.",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "Le modifiche vengono salvate subito. I sottotitoli controllano il testo e la lettura dei dialoghi.",
        ["Could not save mod preferences."] = "Impossibile salvare le preferenze della mod.",
        ["The updater is unavailable. Run the Pukey Access installer."] = "Il programma di aggiornamento non è disponibile. Avvia il programma di installazione di Pukey Access.",
        ["Could not start the updater."] = "Impossibile avviare il programma di aggiornamento.",
        ["Master volume"] = "Volume generale",
        ["Music volume"] = "Volume musica",
        ["Sound effects volume"] = "Volume effetti sonori",
        ["Voice volume"] = "Volume voci",
        ["Field of view"] = "Campo visivo",
        ["Movement speed"] = "Velocità di movimento",
        ["Streaming guidelines"] = "Linee guida per lo streaming",
        ["Report an issue"] = "Segnala un problema",
        ["Checked"] = "Selezionato",
        ["Unchecked"] = "Non selezionato",
        ["Unavailable"] = "Non disponibile",
        ["No readable text here."] = "Nessun testo leggibile qui.",
        ["End of text."] = "Fine del testo.",
        ["Start of text."] = "Inizio del testo.",
        ["Unlabelled control"] = "Controllo senza etichetta",
        ["%d of %d"] = "%d di %d",
        ["Tab %d of %d. %s"] = "Scheda %d di %d. %s",
        ["Skip. Press Enter to skip the opening."] = "Salta. Premi Invio per saltare l’introduzione.",
        ["Press any key to start."] = "Premi un tasto qualsiasi per iniziare.",
        ["Press Escape to select Skip, then Enter to activate it."] = "Premi Esc per selezionare Salta, poi Invio per confermare.",
        ["Skip. Press Enter to activate."] = "Salta. Premi Invio per confermare.",
        [" of "] = " di ",
        [" to "] = " a ",
        ["Level"] = "Livello",
        ["Experience"] = "Esperienza",
        ["Mark %d card(s) with Enter, then choose Discard"] = "Contrassegna %d carte con Invio, poi scegli Scarta",
        ["Menu"] = "Menu",
        ["Confirm"] = "Conferma",
        ["Select"] = "Seleziona",
        ["Interact"] = "Interagisci",
        ["Move"] = "Spostati",
        ["Back"] = "Indietro",
        ["Bonus coins, "] = "Monete bonus, ",
        ["Go back to cancel target selection"] = "Torna indietro per annullare la selezione del bersaglio",
        ["coin"] = "moneta",
        ["coins"] = "monete",
        ["Coin balance unavailable."] = "Saldo monete non disponibile.",
        ["Replace drinks"] = "Cambia bevande",
        [". Free"] = ". Gratis",
        [". Costs "] = ". Costo: ",
        [". Balance of "] = ". Saldo: ",
        ["Help"] = "Aiuto",
        ["Play with these drinks"] = "Gioca con queste bevande",
        ["Drink information"] = "Informazioni sulle bevande",
        ["Round information"] = "Informazioni sul round",
        ["Coin information"] = "Informazioni sulle monete",
        ["Level information"] = "Informazioni sul livello",
        ["Trick help"] = "Aiuto trucchi",
        ["Femme's rule"] = "Regola di Femme",
        ["Soul trick"] = "Trucco dell’anima",
        ["View hand"] = "Mostra mano",
        ["View status"] = "Mostra stato",
        ["Previous page"] = "Pagina precedente",
        ["Next page"] = "Pagina successiva",
        ["Face-down card"] = "Carta coperta",
        [". Sealed"] = ". Sigillata",
        ["Marked for discard. Press Enter to unmark."] = "Contrassegnata per lo scarto. Premi Invio per deselezionarla.",
        ["Press Enter to mark this card for discard."] = "Premi Invio per contrassegnare questa carta per lo scarto.",
        ["Cannot use now. The card is sealed."] = "Non utilizzabile ora. La carta è sigillata.",
        ["This card is not played manually."] = "Questa carta non si gioca manualmente.",
        ["Cannot use now. Intoxication is too low."] = "Non utilizzabile ora. Il livello di ebbrezza è troppo basso.",
        ["Cannot use now. A rule from Femme prevents it."] = "Non utilizzabile ora. Una regola di Femme lo impedisce.",
        ["Cannot use now. This type of trick is locked."] = "Non utilizzabile ora. Questo tipo di trucco è bloccato.",
        ["Cannot use now. Not enough coins."] = "Non utilizzabile ora. Monete insufficienti.",
        ["Cannot use now. No eligible glass for this card."] = "Non utilizzabile ora. Nessun bicchiere valido per questa carta.",
        ["Cannot use now."] = "Non utilizzabile ora.",
        ["The game did not report availability."] = "Il gioco non ha indicato la disponibilità.",
        ["Requirements met. You can play it during the trick phase."] = "Requisiti soddisfatti. Puoi giocarla nella fase dei trucchi.",
        ["Wait for the current action to finish."] = "Attendi che l’azione attuale termini.",
        ["You can use it now."] = "Puoi usarla ora.",
        ["Focused card"] = "Carta selezionata",
        ["Required intoxication %d"] = "Ebbrezza richiesta %d",
        ["Focused card. Use screen text review to read its description."] = "Carta selezionata. Usa la revisione del testo per leggere la descrizione.",
        ["No drink selection has been shown this turn."] = "Nessuna selezione di bevande mostrata in questo turno.",
        ["View status or View hand is unavailable on this screen."] = "Mostra stato o Mostra mano non è disponibile in questa schermata.",
        ["Select the bathroom door on the radar and press E to open the passage."] = "Seleziona la porta del bagno sul radar e premi E per aprire il passaggio.",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "La porta del bar è oltre l’ingresso del bagno. Nessun passaggio aperto trovato.",
        ["Auto-navigation stopped. Could not reach the target."] = "Navigazione automatica interrotta. Impossibile raggiungere il bersaglio.",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "Usa le frecce per scegliere e Invio per confermare. B legge le bevande, C le monete.",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U e I cambiano oggetto. P avvia la navigazione automatica. F5 orienta verso il bersaglio. E interagisce a portata.",
        [" Use left or right. Press Enter to confirm."] = " Usa Sinistra o Destra. Premi Invio per confermare.",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " Usa Sinistra o Destra. Conferma con Invio. B legge le bevande, C le monete. M mostra lo stato, se disponibile.",
        ["Bar entrance"] = "Ingresso del bar",
        ["Back room door"] = "Porta del retro",
        ["Gramophone"] = "Grammofono",
        ["Gramophone box"] = "Scatola del grammofono",
        ["Stack of books"] = "Pila di libri",
        ["Wall mirror"] = "Specchio a parete",
        ["Painting on the right"] = "Quadro a destra",
        ["Painting on the left"] = "Quadro a sinistra",
        ["Armor"] = "Armatura",
        ["Counter shelf"] = "Mensola del bancone",
        ["Femme's wallet"] = "Portafoglio di Femme",
        ["Bathroom mirror"] = "Specchio del bagno",
        ["Stool"] = "Sgabello",
        ["Bathroom door"] = "Porta del bagno",
        ["Door to the bar"] = "Porta del bar",
        ["Point of interest 1"] = "Punto di interesse 1",
        ["Point of interest 2"] = "Punto di interesse 2",
        ["Special point of interest"] = "Punto di interesse speciale",
        ["Bathroom painting"] = "Quadro del bagno",
        ["Bar table"] = "Tavolo del bar",
        ["Box"] = "Scatola",
        ["Side of Femme's room"] = "Lato della stanza di Femme",
        ["Under Femme's table"] = "Sotto il tavolo di Femme",
        ["Bathroom corner"] = "Angolo del bagno",
        ["Chest"] = "Baule",
        ["Femme's room door"] = "Porta della stanza di Femme",
        ["Femme's documents"] = "Documenti di Femme",
        ["Femme's chair"] = "Sedia di Femme",
        ["Femme's note"] = "Nota di Femme",
        ["Stool by the armor"] = "Sgabello vicino all’armatura",
        ["Bar painting"] = "Quadro del bar",
        ["Painting in Femme's room"] = "Quadro nella stanza di Femme",
        ["Painting by the bathroom door"] = "Quadro accanto alla porta del bagno",
        ["Drinks shown for this turn."] = "Bevande mostrate per questo turno.",
        ["1 serving"] = "1 dose",
        ["%d servings"] = "%d dosi",
        [", strength %d."] = ", gradazione %d.",
        ["Choose the drinks for the roulette."] = "Scegli le bevande per la roulette.",
        ["Choose an option."] = "Scegli un’opzione.",
        ["Instructions."] = "Istruzioni.",
        ["Your hand."] = "La tua mano.",
        ["Showdown status."] = "Stato del duello.",
        ["Choose %d card(s) to discard."] = "Scegli %d carte da scartare.",
        ["Choose a trick or action."] = "Scegli un trucco o un’azione.",
        ["Choose a trick."] = "Scegli un trucco.",
        ["Glass %d of %d"] = "Bicchiere %d di %d",
        ["left"] = "sinistra",
        ["center"] = "centro",
        ["right"] = "destra",
        ["Left glass"] = "Bicchiere sinistro",
        ["Center glass"] = "Bicchiere centrale",
        ["Right glass"] = "Bicchiere destro",
        ["Target %d of %d. "] = "Bersaglio %d di %d. ",
        [". Hidden strength."] = ". Gradazione nascosta.",
        [". Strength "] = ". Gradazione ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "La tua ebbrezza: %d di %d. Femme: %d di %d.",
        ["plus"] = "più",
        ["minus"] = "meno",
        ["Your intoxication"] = "La tua ebbrezza",
        ["Femme's intoxication"] = "Ebbrezza di Femme",
        ["Your intoxication limit"] = "Il tuo limite di ebbrezza",
        ["Femme's intoxication limit"] = "Limite di ebbrezza di Femme",
        ["No showdown scoreboard on this screen."] = "Nessun punteggio del duello in questa schermata.",
        ["Turn %d. "] = "Turno %d. ",
        ["Interactive object %d"] = "Oggetto interattivo %d",
        ["behind"] = "dietro",
        ["ahead"] = "davanti",
        [", behind"] = ", dietro",
        ["meter"] = "metro",
        ["meters"] = "metri",
        [" Object %d of %d."] = " Oggetto %d di %d.",
        ["No nearby interactive objects."] = "Nessun oggetto interattivo nelle vicinanze.",
        ["Looking toward "] = "Guarda verso ",
        ["Nearby object: "] = "Oggetto vicino: ",
        [". In reach. Press E."] = ". A portata. Premi E.",
        ["Looking for another passage."] = "Ricerca di un altro passaggio.",
        ["The bathroom passage is closed."] = "Il passaggio del bagno è chiuso.",
        ["Auto-navigation cancelled."] = "Navigazione automatica annullata.",
        ["Select a target with U or I."] = "Seleziona un bersaglio con U o I.",
        ["Walking toward "] = "Cammino verso ",
        ["Heading to the bathroom entrance."] = "Verso l’ingresso del bagno.",
        ["No passage to the target was found."] = "Nessun passaggio verso il bersaglio trovato.",
        [" and %d more"] = " e altri %d",
        ["Objects on the radar. "] = "Oggetti sul radar. ",
        ["Radar. "] = "Radar. ",
        ["Use the arrows to review the hand."] = "Usa le frecce per esaminare la mano.",
        ["Choose a glass as the card's target."] = "Scegli un bicchiere come bersaglio della carta.",
        [" One valid target."] = " Un bersaglio valido.",
        [" %d valid targets."] = " %d bersagli validi.",
        ["Choose a glass."] = "Scegli un bicchiere.",
        [" One glass available."] = " Un bicchiere disponibile.",
        [" %d glasses available."] = " %d bicchieri disponibili.",
        ["View status."] = "Mostra stato.",
        ["Press E to interact with the target."] = "Premi E per interagire con il bersaglio.",
        ["Press E or Enter to interact."] = "Premi E o Invio per interagire.",
        [". In reach."] = ". A portata.",
        ["Press Enter to continue."] = "Premi Invio per continuare.",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access. F1 per l’aiuto, F2 ripete l’azione. T legge turno e punteggio. M apre stato o mano se disponibili. B legge le bevande, C le monete. U e I selezionano gli oggetti. P avvia o annulla la navigazione automatica. F5 orienta la visuale sul bersaglio. Tieni Premuto Sinistra o Destra per girare la visuale. Su e Giù per camminare. E interagisce con il bersaglio del radar a portata. Nei menu usa le frecce e Invio. Nelle impostazioni Tab passa alla scheda successiva, Maiusc Tab alla precedente. Su e Giù navigano, Esc torna indietro. Nei cursori usa Sinistra, Destra, Pagina Su o Pagina Giù. Ctrl Maiusc F6 ripete il focus. F7 e F8 rivedono il testo. F9 aggiorna la revisione. F10 ripete l’ultimo dialogo. F12 interrompe la lettura.",
    },
    ["pl"] = {
        ["Same as game"] = "Jak w grze",
        ["Mod language"] = "Język moda",
        ["Subtitles"] = "Napisy",
        ["Yes"] = "Tak",
        ["No"] = "Nie",
        ["Verbosity"] = "Szczegółowość",
        ["Detailed"] = "Szczegółowo",
        ["Short"] = "Krótko",
        ["Check for updates"] = "Sprawdź aktualizacje",
        ["Check for updates on startup"] = "Sprawdzaj aktualizacje przy uruchomieniu",
        ["An update check is already in progress."] = "Trwa już sprawdzanie aktualizacji.",
        ["Checking for updates."] = "Sprawdzanie aktualizacji.",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s jest dostępny. Zaktualizować teraz? Gra zostanie uruchomiona ponownie.",
        ["Downloading the update. The game will restart after verification."] = "Pobieranie aktualizacji. Gra zostanie uruchomiona ponownie po weryfikacji.",
        ["Pukey Access %s is up to date."] = "Pukey Access %s jest aktualny.",
        ["Could not check for updates."] = "Nie można sprawdzić aktualizacji.",
        ["Could not open the update confirmation."] = "Nie można otworzyć potwierdzenia aktualizacji.",
        ["What's new?"] = "Co nowego?",
        ["Back to update"] = "Wróć do aktualizacji",
        ["No release notes available."] = "Brak informacji o zmianach.",
        ["Page %d of %d."] = "Strona %d z %d.",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "Zmiany są zapisywane od razu. Napisy sterują wyświetlaniem i odczytem dialogów.",
        ["Could not save mod preferences."] = "Nie można zapisać ustawień moda.",
        ["The updater is unavailable. Run the Pukey Access installer."] = "Aktualizator jest niedostępny. Uruchom instalator Pukey Access.",
        ["Could not start the updater."] = "Nie można uruchomić aktualizatora.",
        ["Master volume"] = "Głośność główna",
        ["Music volume"] = "Głośność muzyki",
        ["Sound effects volume"] = "Głośność efektów dźwiękowych",
        ["Voice volume"] = "Głośność głosów",
        ["Field of view"] = "Pole widzenia",
        ["Movement speed"] = "Prędkość poruszania",
        ["Streaming guidelines"] = "Zasady streamowania",
        ["Report an issue"] = "Zgłoś problem",
        ["Checked"] = "Zaznaczone",
        ["Unchecked"] = "Niezaznaczone",
        ["Unavailable"] = "Niedostępne",
        ["No readable text here."] = "Brak tekstu do odczytania.",
        ["End of text."] = "Koniec tekstu.",
        ["Start of text."] = "Początek tekstu.",
        ["Unlabelled control"] = "Element bez etykiety",
        ["%d of %d"] = "%d z %d",
        ["Tab %d of %d. %s"] = "Karta %d z %d. %s",
        ["Skip. Press Enter to skip the opening."] = "Pomiń. Naciśnij Enter, aby pominąć intro.",
        ["Press any key to start."] = "Naciśnij dowolny klawisz, aby rozpocząć.",
        ["Press Escape to select Skip, then Enter to activate it."] = "Naciśnij Escape, aby wybrać Pomiń, a potem Enter, aby potwierdzić.",
        ["Skip. Press Enter to activate."] = "Pomiń. Naciśnij Enter, aby potwierdzić.",
        [" of "] = " z ",
        [" to "] = " do ",
        ["Level"] = "Poziom",
        ["Experience"] = "Doświadczenie",
        ["Mark %d card(s) with Enter, then choose Discard"] = "Zaznacz %d kart klawiszem Enter, następnie wybierz Odrzuć",
        ["Menu"] = "Menu",
        ["Confirm"] = "Potwierdź",
        ["Select"] = "Wybierz",
        ["Interact"] = "Interakcja",
        ["Move"] = "Ruszaj się",
        ["Back"] = "Wstecz",
        ["Bonus coins, "] = "Monety premiowe, ",
        ["Go back to cancel target selection"] = "Wróć, aby anulować wybór celu",
        ["coin"] = "moneta",
        ["coins"] = "monet",
        ["Coin balance unavailable."] = "Saldo monet niedostępne.",
        ["Replace drinks"] = "Zmień napoje",
        [". Free"] = ". Za darmo",
        [". Costs "] = ". Koszt: ",
        [". Balance of "] = ". Saldo: ",
        ["Help"] = "Pomoc",
        ["Play with these drinks"] = "Graj z tymi napojami",
        ["Drink information"] = "Informacje o napojach",
        ["Round information"] = "Informacje o rundzie",
        ["Coin information"] = "Informacje o monetach",
        ["Level information"] = "Informacje o poziomie",
        ["Trick help"] = "Pomoc dotycząca sztuczek",
        ["Femme's rule"] = "Reguła Femme",
        ["Soul trick"] = "Sztuczka duszy",
        ["View hand"] = "Pokaż rękę",
        ["View status"] = "Pokaż status",
        ["Previous page"] = "Poprzednia strona",
        ["Next page"] = "Następna strona",
        ["Face-down card"] = "Zakryta karta",
        [". Sealed"] = ". Zapieczętowana",
        ["Marked for discard. Press Enter to unmark."] = "Zaznaczona do odrzucenia. Naciśnij Enter, aby odznaczyć.",
        ["Press Enter to mark this card for discard."] = "Naciśnij Enter, aby oznaczyć tę kartę do odrzucenia.",
        ["Cannot use now. The card is sealed."] = "Nie można teraz użyć. Karta jest zapieczętowana.",
        ["This card is not played manually."] = "Tej karty nie zagrywa się ręcznie.",
        ["Cannot use now. Intoxication is too low."] = "Nie można teraz użyć. Zbyt niski poziom upojenia.",
        ["Cannot use now. A rule from Femme prevents it."] = "Nie można teraz użyć. Uniemożliwia to reguła Femme.",
        ["Cannot use now. This type of trick is locked."] = "Nie można teraz użyć. Ten rodzaj sztuczki jest zablokowany.",
        ["Cannot use now. Not enough coins."] = "Nie można teraz użyć. Za mało monet.",
        ["Cannot use now. No eligible glass for this card."] = "Nie można teraz użyć. Brak właściwego kieliszka dla tej karty.",
        ["Cannot use now."] = "Nie można teraz użyć.",
        ["The game did not report availability."] = "Gra nie podała dostępności.",
        ["Requirements met. You can play it during the trick phase."] = "Warunki spełnione. Możesz zagrać ją w fazie sztuczek.",
        ["Wait for the current action to finish."] = "Poczekaj na zakończenie bieżącej akcji.",
        ["You can use it now."] = "Możesz użyć teraz.",
        ["Focused card"] = "Karta w centrum uwagi",
        ["Required intoxication %d"] = "Wymagane upojenie %d",
        ["Focused card. Use screen text review to read its description."] = "Karta w centrum uwagi. Użyj przeglądu ekranu, aby odczytać opis.",
        ["No drink selection has been shown this turn."] = "W tej turze nie pokazano jeszcze wyboru napojów.",
        ["View status or View hand is unavailable on this screen."] = "Podgląd stanu lub ręki jest niedostępny na tym ekranie.",
        ["Select the bathroom door on the radar and press E to open the passage."] = "Wybierz drzwi do łazienki na radarze i naciśnij E, aby otworzyć przejście.",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "Drzwi do baru są za wejściem do łazienki. Nie znaleziono otwartego przejścia.",
        ["Auto-navigation stopped. Could not reach the target."] = "Nawigacja automatyczna zatrzymana. Nie udało się dotrzeć do celu.",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "Wybierz strzałkami i potwierdź klawiszem Enter. B odczytuje napoje, C monety.",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U i I przełączają obiekty. P uruchamia autonawigację. F5 kieruje kamerę ku celowi. E wchodzi w interakcję w zasięgu.",
        [" Use left or right. Press Enter to confirm."] = " Użyj strzałek w lewo lub w prawo. Potwierdź klawiszem Enter.",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " Użyj strzałek w lewo lub w prawo. Potwierdź klawiszem Enter. B odczytuje napoje, C monety. M otwiera stan, jeśli dostępny.",
        ["Bar entrance"] = "Wejście do baru",
        ["Back room door"] = "Drzwi na zaplecze",
        ["Gramophone"] = "Gramofon",
        ["Gramophone box"] = "Pudełko gramofonu",
        ["Stack of books"] = "Stos książek",
        ["Wall mirror"] = "Lustro ścienne",
        ["Painting on the right"] = "Obraz po prawej",
        ["Painting on the left"] = "Obraz po lewej",
        ["Armor"] = "Zbroja",
        ["Counter shelf"] = "Półka przy barze",
        ["Femme's wallet"] = "Portfel Femme",
        ["Bathroom mirror"] = "Lustro w łazience",
        ["Stool"] = "Stołek",
        ["Bathroom door"] = "Drzwi do łazienki",
        ["Door to the bar"] = "Drzwi do baru",
        ["Point of interest 1"] = "Punkt zainteresowania 1",
        ["Point of interest 2"] = "Punkt zainteresowania 2",
        ["Special point of interest"] = "Specjalny punkt zainteresowania",
        ["Bathroom painting"] = "Obraz w łazience",
        ["Bar table"] = "Stół w barze",
        ["Box"] = "Pudełko",
        ["Side of Femme's room"] = "Bok pokoju Femme",
        ["Under Femme's table"] = "Pod stołem Femme",
        ["Bathroom corner"] = "Kąt łazienki",
        ["Chest"] = "Skrzynia",
        ["Femme's room door"] = "Drzwi do pokoju Femme",
        ["Femme's documents"] = "Dokumenty Femme",
        ["Femme's chair"] = "Krzesło Femme",
        ["Femme's note"] = "Notatka Femme",
        ["Stool by the armor"] = "Stołek obok zbroi",
        ["Bar painting"] = "Obraz w barze",
        ["Painting in Femme's room"] = "Obraz w pokoju Femme",
        ["Painting by the bathroom door"] = "Obraz przy drzwiach do łazienki",
        ["Drinks shown for this turn."] = "Napoje pokazane w tej turze.",
        ["1 serving"] = "1 porcja",
        ["%d servings"] = "%d porcji",
        [", strength %d."] = ", moc %d.",
        ["Choose the drinks for the roulette."] = "Wybierz napoje do ruletki.",
        ["Choose an option."] = "Wybierz opcję.",
        ["Instructions."] = "Instrukcje.",
        ["Your hand."] = "Twoja ręka.",
        ["Showdown status."] = "Stan pojedynku.",
        ["Choose %d card(s) to discard."] = "Wybierz %d kart do odrzucenia.",
        ["Choose a trick or action."] = "Wybierz sztuczkę lub akcję.",
        ["Choose a trick."] = "Wybierz sztuczkę.",
        ["Glass %d of %d"] = "Kieliszek %d z %d",
        ["left"] = "lewo",
        ["center"] = "środek",
        ["right"] = "prawo",
        ["Left glass"] = "Lewy kieliszek",
        ["Center glass"] = "Środkowy kieliszek",
        ["Right glass"] = "Prawy kieliszek",
        ["Target %d of %d. "] = "Cel %d z %d. ",
        [". Hidden strength."] = ". Ukryta moc.",
        [". Strength "] = ". Moc ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "Twoje upojenie: %d z %d. Femme: %d z %d.",
        ["plus"] = "plus",
        ["minus"] = "minus",
        ["Your intoxication"] = "Twoje upojenie",
        ["Femme's intoxication"] = "Upojenie Femme",
        ["Your intoxication limit"] = "Twój limit upojenia",
        ["Femme's intoxication limit"] = "Limit upojenia Femme",
        ["No showdown scoreboard on this screen."] = "Brak wyniku pojedynku na tym ekranie.",
        ["Turn %d. "] = "Tura %d. ",
        ["Interactive object %d"] = "Obiekt interaktywny %d",
        ["behind"] = "za tobą",
        ["ahead"] = "przed tobą",
        [", behind"] = ", z tyłu",
        ["meter"] = "metr",
        ["meters"] = "metrów",
        [" Object %d of %d."] = " Obiekt %d z %d.",
        ["No nearby interactive objects."] = "Brak obiektów interaktywnych w pobliżu.",
        ["Looking toward "] = "Patrzysz w stronę ",
        ["Nearby object: "] = "Pobliskie obiekty: ",
        [". In reach. Press E."] = ". W zasięgu. Naciśnij E.",
        ["Looking for another passage."] = "Szukanie innego przejścia.",
        ["The bathroom passage is closed."] = "Przejście przez łazienkę jest zamknięte.",
        ["Auto-navigation cancelled."] = "Anulowano nawigację automatyczną.",
        ["Select a target with U or I."] = "Wybierz cel klawiszem U lub I.",
        ["Walking toward "] = "Idę w stronę ",
        ["Heading to the bathroom entrance."] = "Idę do wejścia do łazienki.",
        ["No passage to the target was found."] = "Nie znaleziono przejścia do celu.",
        [" and %d more"] = " i jeszcze %d",
        ["Objects on the radar. "] = "Obiekty na radarze. ",
        ["Radar. "] = "Radar. ",
        ["Use the arrows to review the hand."] = "Użyj strzałek, aby przejrzeć rękę.",
        ["Choose a glass as the card's target."] = "Wybierz kieliszek jako cel karty.",
        [" One valid target."] = " Jeden prawidłowy cel.",
        [" %d valid targets."] = " %d prawidłowych celów.",
        ["Choose a glass."] = "Wybierz kieliszek.",
        [" One glass available."] = " Jeden dostępny kieliszek.",
        [" %d glasses available."] = " %d dostępnych kieliszków.",
        ["View status."] = "Pokaż status.",
        ["Press E to interact with the target."] = "Naciśnij E, aby wejść w interakcję z celem.",
        ["Press E or Enter to interact."] = "Naciśnij E lub Enter, aby wejść w interakcję.",
        [". In reach."] = ". W zasięgu.",
        ["Press Enter to continue."] = "Naciśnij Enter, aby kontynuować.",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access. F1 pomoc. F2 powtarza akcję. T odczytuje turę i wynik. M otwiera stan lub rękę, jeśli dostępne. B odczytuje napoje, C monety. U i I przełączają obiekty. P uruchamia lub anuluje autonawigację. F5 kieruje kamerę ku celowi. Przytrzymaj lewo lub prawo, aby obracać kamerę. Góra i dół chodzą. E wchodzi w interakcję z celem radaru w zasięgu. W menu używaj strzałek i Enter. W ustawieniach Tab przechodzi do kolejnej karty, Shift Tab do poprzedniej. Góra i dół wybierają opcje, Escape wraca. Suwak: lewo, prawo, Page Up lub Page Down. Ctrl Shift F6 powtarza fokus. F7 i F8 przeglądają tekst, F9 odświeża przegląd. F10 powtarza ostatni dialog. F12 zatrzymuje mowę.",
    },
    ["ru"] = {
        ["Same as game"] = "Как в игре",
        ["Mod language"] = "Язык мода",
        ["Subtitles"] = "Субтитры",
        ["Yes"] = "Да",
        ["No"] = "Нет",
        ["Verbosity"] = "Подробность",
        ["Detailed"] = "Подробно",
        ["Short"] = "Кратко",
        ["Check for updates"] = "Проверить обновления",
        ["Check for updates on startup"] = "Проверять обновления при запуске",
        ["An update check is already in progress."] = "Проверка обновлений уже выполняется.",
        ["Checking for updates."] = "Проверка обновлений.",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Доступна версия Pukey Access %s. Обновить сейчас? Игра будет перезапущена.",
        ["Downloading the update. The game will restart after verification."] = "Загрузка обновления. Игра будет перезапущена после проверки.",
        ["Pukey Access %s is up to date."] = "Pukey Access %s обновлён до актуальной версии.",
        ["Could not check for updates."] = "Не удалось проверить обновления.",
        ["Could not open the update confirmation."] = "Не удалось открыть подтверждение обновления.",
        ["What's new?"] = "Что нового?",
        ["Back to update"] = "Назад к обновлению",
        ["No release notes available."] = "Описание изменений недоступно.",
        ["Page %d of %d."] = "Страница %d из %d.",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "Изменения сохраняются сразу. Субтитры управляют отображением и озвучиванием диалогов.",
        ["Could not save mod preferences."] = "Не удалось сохранить настройки мода.",
        ["The updater is unavailable. Run the Pukey Access installer."] = "Программа обновления недоступна. Запустите установщик Pukey Access.",
        ["Could not start the updater."] = "Не удалось запустить программу обновления.",
        ["Master volume"] = "Общая громкость",
        ["Music volume"] = "Громкость музыки",
        ["Sound effects volume"] = "Громкость звуковых эффектов",
        ["Voice volume"] = "Громкость голосов",
        ["Field of view"] = "Поле зрения",
        ["Movement speed"] = "Скорость движения",
        ["Streaming guidelines"] = "Правила трансляций",
        ["Report an issue"] = "Сообщить о проблеме",
        ["Checked"] = "Отмечено",
        ["Unchecked"] = "Не отмечено",
        ["Unavailable"] = "Недоступно",
        ["No readable text here."] = "Здесь нет читаемого текста.",
        ["End of text."] = "Конец текста.",
        ["Start of text."] = "Начало текста.",
        ["Unlabelled control"] = "Элемент без названия",
        ["%d of %d"] = "%d из %d",
        ["Tab %d of %d. %s"] = "Вкладка %d из %d. %s",
        ["Skip. Press Enter to skip the opening."] = "Пропустить. Нажмите Enter, чтобы пропустить вступление.",
        ["Press any key to start."] = "Нажмите любую клавишу, чтобы начать.",
        ["Press Escape to select Skip, then Enter to activate it."] = "Нажмите Escape, чтобы выбрать «Пропустить», затем Enter для подтверждения.",
        ["Skip. Press Enter to activate."] = "Пропустить. Нажмите Enter для подтверждения.",
        [" of "] = " из ",
        [" to "] = " до ",
        ["Level"] = "Уровень",
        ["Experience"] = "Опыт",
        ["Mark %d card(s) with Enter, then choose Discard"] = "Отметьте %d карт клавишей Enter, затем выберите «Сбросить»",
        ["Menu"] = "Меню",
        ["Confirm"] = "Подтвердить",
        ["Select"] = "Выбрать",
        ["Interact"] = "Взаимодействовать",
        ["Move"] = "Движение",
        ["Back"] = "Назад",
        ["Bonus coins, "] = "Бонусные монеты, ",
        ["Go back to cancel target selection"] = "Вернитесь назад, чтобы отменить выбор цели",
        ["coin"] = "монета",
        ["coins"] = "монет",
        ["Coin balance unavailable."] = "Баланс монет недоступен.",
        ["Replace drinks"] = "Заменить напитки",
        [". Free"] = ". Бесплатно",
        [". Costs "] = ". Стоимость: ",
        [". Balance of "] = ". Баланс: ",
        ["Help"] = "Помощь",
        ["Play with these drinks"] = "Играть с этими напитками",
        ["Drink information"] = "Информация о напитках",
        ["Round information"] = "Информация о раунде",
        ["Coin information"] = "Информация о монетах",
        ["Level information"] = "Информация об уровне",
        ["Trick help"] = "Помощь по трюкам",
        ["Femme's rule"] = "Правило Femme",
        ["Soul trick"] = "Трюк души",
        ["View hand"] = "Посмотреть руку",
        ["View status"] = "Посмотреть статус",
        ["Previous page"] = "Предыдущая страница",
        ["Next page"] = "Следующая страница",
        ["Face-down card"] = "Закрытая карта",
        [". Sealed"] = ". Запечатана",
        ["Marked for discard. Press Enter to unmark."] = "Отмечена для сброса. Нажмите Enter, чтобы снять отметку.",
        ["Press Enter to mark this card for discard."] = "Нажмите Enter, чтобы отметить эту карту для сброса.",
        ["Cannot use now. The card is sealed."] = "Сейчас использовать нельзя. Карта запечатана.",
        ["This card is not played manually."] = "Эта карта не разыгрывается вручную.",
        ["Cannot use now. Intoxication is too low."] = "Сейчас использовать нельзя. Уровень опьянения слишком низкий.",
        ["Cannot use now. A rule from Femme prevents it."] = "Сейчас использовать нельзя. Мешает правило Femme.",
        ["Cannot use now. This type of trick is locked."] = "Сейчас использовать нельзя. Этот тип трюка заблокирован.",
        ["Cannot use now. Not enough coins."] = "Сейчас использовать нельзя. Недостаточно монет.",
        ["Cannot use now. No eligible glass for this card."] = "Сейчас использовать нельзя. Нет подходящей рюмки для этой карты.",
        ["Cannot use now."] = "Сейчас использовать нельзя.",
        ["The game did not report availability."] = "Игра не сообщила о доступности.",
        ["Requirements met. You can play it during the trick phase."] = "Условия выполнены. Можно разыграть в фазе трюков.",
        ["Wait for the current action to finish."] = "Дождитесь завершения текущего действия.",
        ["You can use it now."] = "Можно использовать сейчас.",
        ["Focused card"] = "Карта в фокусе",
        ["Required intoxication %d"] = "Требуемое опьянение %d",
        ["Focused card. Use screen text review to read its description."] = "Карта в фокусе. Используйте обзор текста, чтобы прочитать описание.",
        ["No drink selection has been shown this turn."] = "В этом ходу выбор напитков ещё не показан.",
        ["View status or View hand is unavailable on this screen."] = "Просмотр статуса или руки недоступен на этом экране.",
        ["Select the bathroom door on the radar and press E to open the passage."] = "Выберите дверь в ванную на радаре и нажмите E, чтобы открыть проход.",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "Дверь в бар за входом в ванную. Открытый проход не найден.",
        ["Auto-navigation stopped. Could not reach the target."] = "Автонавигация остановлена. Не удалось достичь цели.",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "Выбирайте стрелками и подтверждайте клавишей Enter. B читает напитки, C монеты.",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U и I переключают объекты. P запускает автонавигацию. F5 поворачивает камеру к цели. E взаимодействует в пределах досягаемости.",
        [" Use left or right. Press Enter to confirm."] = " Используйте стрелки влево или вправо. Нажмите Enter для подтверждения.",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " Используйте стрелки влево или вправо. Подтвердите клавишей Enter. B читает напитки, C монеты. M открывает статус, если доступен.",
        ["Bar entrance"] = "Вход в бар",
        ["Back room door"] = "Дверь в подсобку",
        ["Gramophone"] = "Граммофон",
        ["Gramophone box"] = "Коробка граммофона",
        ["Stack of books"] = "Стопка книг",
        ["Wall mirror"] = "Настенное зеркало",
        ["Painting on the right"] = "Картина справа",
        ["Painting on the left"] = "Картина слева",
        ["Armor"] = "Доспехи",
        ["Counter shelf"] = "Полка у стойки",
        ["Femme's wallet"] = "Кошелёк Femme",
        ["Bathroom mirror"] = "Зеркало в ванной",
        ["Stool"] = "Табурет",
        ["Bathroom door"] = "Дверь в ванную",
        ["Door to the bar"] = "Дверь в бар",
        ["Point of interest 1"] = "Точка интереса 1",
        ["Point of interest 2"] = "Точка интереса 2",
        ["Special point of interest"] = "Особая точка интереса",
        ["Bathroom painting"] = "Картина в ванной",
        ["Bar table"] = "Стол в баре",
        ["Box"] = "Ящик",
        ["Side of Femme's room"] = "Сторона комнаты Femme",
        ["Under Femme's table"] = "Под столом Femme",
        ["Bathroom corner"] = "Угол ванной",
        ["Chest"] = "Сундук",
        ["Femme's room door"] = "Дверь в комнату Femme",
        ["Femme's documents"] = "Документы Femme",
        ["Femme's chair"] = "Стул Femme",
        ["Femme's note"] = "Записка Femme",
        ["Stool by the armor"] = "Табурет у доспехов",
        ["Bar painting"] = "Картина в баре",
        ["Painting in Femme's room"] = "Картина в комнате Femme",
        ["Painting by the bathroom door"] = "Картина рядом с дверью в ванную",
        ["Drinks shown for this turn."] = "Напитки, показанные в этом ходу.",
        ["1 serving"] = "1 порция",
        ["%d servings"] = "%d порций",
        [", strength %d."] = ", крепость %d.",
        ["Choose the drinks for the roulette."] = "Выберите напитки для рулетки.",
        ["Choose an option."] = "Выберите вариант.",
        ["Instructions."] = "Инструкции.",
        ["Your hand."] = "Ваша рука.",
        ["Showdown status."] = "Статус дуэли.",
        ["Choose %d card(s) to discard."] = "Выберите %d карт для сброса.",
        ["Choose a trick or action."] = "Выберите трюк или действие.",
        ["Choose a trick."] = "Выберите трюк.",
        ["Glass %d of %d"] = "Рюмка %d из %d",
        ["left"] = "слева",
        ["center"] = "центр",
        ["right"] = "справа",
        ["Left glass"] = "Левая рюмка",
        ["Center glass"] = "Средняя рюмка",
        ["Right glass"] = "Правая рюмка",
        ["Target %d of %d. "] = "Цель %d из %d. ",
        [". Hidden strength."] = ". Крепость скрыта.",
        [". Strength "] = ". Крепость ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "Ваше опьянение: %d из %d. Femme: %d из %d.",
        ["plus"] = "плюс",
        ["minus"] = "минус",
        ["Your intoxication"] = "Ваше опьянение",
        ["Femme's intoxication"] = "Опьянение Femme",
        ["Your intoxication limit"] = "Ваш предел опьянения",
        ["Femme's intoxication limit"] = "Предел опьянения Femme",
        ["No showdown scoreboard on this screen."] = "На этом экране нет счёта дуэли.",
        ["Turn %d. "] = "Ход %d. ",
        ["Interactive object %d"] = "Интерактивный объект %d",
        ["behind"] = "сзади",
        ["ahead"] = "впереди",
        [", behind"] = ", сзади",
        ["meter"] = "метр",
        ["meters"] = "метров",
        [" Object %d of %d."] = " Объект %d из %d.",
        ["No nearby interactive objects."] = "Поблизости нет интерактивных объектов.",
        ["Looking toward "] = "Камера направлена на ",
        ["Nearby object: "] = "Объект поблизости: ",
        [". In reach. Press E."] = ". В пределах досягаемости. Нажмите E.",
        ["Looking for another passage."] = "Поиск другого прохода.",
        ["The bathroom passage is closed."] = "Проход через ванную закрыт.",
        ["Auto-navigation cancelled."] = "Автонавигация отменена.",
        ["Select a target with U or I."] = "Выберите цель клавишей U или I.",
        ["Walking toward "] = "Движение к ",
        ["Heading to the bathroom entrance."] = "Движение ко входу в ванную.",
        ["No passage to the target was found."] = "Проход к цели не найден.",
        [" and %d more"] = " и ещё %d",
        ["Objects on the radar. "] = "Объекты на радаре. ",
        ["Radar. "] = "Радар. ",
        ["Use the arrows to review the hand."] = "Используйте стрелки для просмотра руки.",
        ["Choose a glass as the card's target."] = "Выберите рюмку в качестве цели карты.",
        [" One valid target."] = " Одна подходящая цель.",
        [" %d valid targets."] = " %d подходящих целей.",
        ["Choose a glass."] = "Выберите рюмку.",
        [" One glass available."] = " Доступна одна рюмка.",
        [" %d glasses available."] = " Доступно %d рюмок.",
        ["View status."] = "Посмотреть статус.",
        ["Press E to interact with the target."] = "Нажмите E для взаимодействия с целью.",
        ["Press E or Enter to interact."] = "Нажмите E или Enter для взаимодействия.",
        [". In reach."] = ". В пределах досягаемости.",
        ["Press Enter to continue."] = "Нажмите Enter для продолжения.",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access. F1 справка. F2 повтор текущего действия. T читает ход и счёт. M открывает статус или руку, если доступны. B читает напитки, C монеты. U и I переключают объекты. P запускает или отменяет автонавигацию. F5 поворачивает камеру к цели. Удерживайте стрелки влево или вправо для поворота. Вверх и вниз для ходьбы. E взаимодействует с целью радара в пределах досягаемости. В меню используйте стрелки и Enter. В настройках Tab переходит к следующей вкладке, Shift Tab к предыдущей. Вверх и вниз выбирают пункт, Escape возвращает назад. Ползунки: влево, вправо, Page Up или Page Down. Ctrl Shift F6 повторяет фокус. F7 и F8 читают соседний текст. F9 обновляет обзор текста. F10 повторяет последний диалог. F12 останавливает речь.",
    },
    ["zh-CN"] = {
        ["Same as game"] = "跟随游戏语言",
        ["Mod language"] = "模组语言",
        ["Subtitles"] = "字幕",
        ["Yes"] = "是",
        ["No"] = "否",
        ["Verbosity"] = "详细程度",
        ["Detailed"] = "详细",
        ["Short"] = "简洁",
        ["Check for updates"] = "检查更新",
        ["Check for updates on startup"] = "启动时检查更新",
        ["An update check is already in progress."] = "正在检查更新。",
        ["Checking for updates."] = "正在检查更新。",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s 已发布。立即更新吗？游戏将重新启动。",
        ["Downloading the update. The game will restart after verification."] = "正在下载更新。验证完成后游戏将重新启动。",
        ["Pukey Access %s is up to date."] = "Pukey Access %s 已是最新版本。",
        ["Could not check for updates."] = "无法检查更新。",
        ["Could not open the update confirmation."] = "无法打开更新确认窗口。",
        ["What's new?"] = "更新内容是什么？",
        ["Back to update"] = "返回更新",
        ["No release notes available."] = "暂无更新说明。",
        ["Page %d of %d."] = "第 %d 页，共 %d 页。",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "更改会立即保存。字幕设置控制对话文字和屏幕阅读器的朗读。",
        ["Could not save mod preferences."] = "无法保存模组设置。",
        ["The updater is unavailable. Run the Pukey Access installer."] = "更新程序不可用。请运行 Pukey Access 安装程序。",
        ["Could not start the updater."] = "无法启动更新程序。",
        ["Master volume"] = "主音量",
        ["Music volume"] = "音乐音量",
        ["Sound effects volume"] = "音效音量",
        ["Voice volume"] = "语音音量",
        ["Field of view"] = "视野范围",
        ["Movement speed"] = "移动速度",
        ["Streaming guidelines"] = "直播指南",
        ["Report an issue"] = "报告问题",
        ["Checked"] = "已选中",
        ["Unchecked"] = "未选中",
        ["Unavailable"] = "不可用",
        ["No readable text here."] = "此处没有可读文字。",
        ["End of text."] = "文字末尾。",
        ["Start of text."] = "文字开头。",
        ["Unlabelled control"] = "未标记的控件",
        ["%d of %d"] = "%d / %d",
        ["Tab %d of %d. %s"] = "标签页 %d / %d。%s",
        ["Skip. Press Enter to skip the opening."] = "跳过。按 Enter 跳过开场。",
        ["Press any key to start."] = "按任意键开始。",
        ["Press Escape to select Skip, then Enter to activate it."] = "按 Escape 选择跳过，再按 Enter 确认。",
        ["Skip. Press Enter to activate."] = "跳过。按 Enter 确认。",
        [" of "] = " / ",
        [" to "] = " 到 ",
        ["Level"] = "等级",
        ["Experience"] = "经验值",
        ["Mark %d card(s) with Enter, then choose Discard"] = "按 Enter 标记 %d 张牌，然后选择弃牌",
        ["Menu"] = "菜单",
        ["Confirm"] = "确认",
        ["Select"] = "选择",
        ["Interact"] = "互动",
        ["Move"] = "移动",
        ["Back"] = "返回",
        ["Bonus coins, "] = "额外金币， ",
        ["Go back to cancel target selection"] = "返回以取消目标选择",
        ["coin"] = "枚金币",
        ["coins"] = "枚金币",
        ["Coin balance unavailable."] = "金币余额不可用。",
        ["Replace drinks"] = "更换酒水",
        [". Free"] = "。免费",
        [". Costs "] = "。价格： ",
        [". Balance of "] = "。余额： ",
        ["Help"] = "帮助",
        ["Play with these drinks"] = "使用这些酒水开始",
        ["Drink information"] = "酒水信息",
        ["Round information"] = "回合信息",
        ["Coin information"] = "金币信息",
        ["Level information"] = "等级信息",
        ["Trick help"] = "技巧帮助",
        ["Femme's rule"] = "Femme 的规则",
        ["Soul trick"] = "灵魂技巧",
        ["View hand"] = "查看手牌",
        ["View status"] = "查看状态",
        ["Previous page"] = "上一页",
        ["Next page"] = "下一页",
        ["Face-down card"] = "背面朝上的牌",
        [". Sealed"] = "。已封印",
        ["Marked for discard. Press Enter to unmark."] = "已标记为弃牌。按 Enter 取消标记。",
        ["Press Enter to mark this card for discard."] = "按 Enter 标记此牌为弃牌。",
        ["Cannot use now. The card is sealed."] = "现在无法使用。此牌已封印。",
        ["This card is not played manually."] = "此牌不能手动使用。",
        ["Cannot use now. Intoxication is too low."] = "现在无法使用。醉酒程度过低。",
        ["Cannot use now. A rule from Femme prevents it."] = "现在无法使用。Femme 的规则限制了使用。",
        ["Cannot use now. This type of trick is locked."] = "现在无法使用。此类技巧已锁定。",
        ["Cannot use now. Not enough coins."] = "现在无法使用。金币不足。",
        ["Cannot use now. No eligible glass for this card."] = "现在无法使用。没有符合此牌要求的酒杯。",
        ["Cannot use now."] = "现在无法使用。",
        ["The game did not report availability."] = "游戏未提供可用状态。",
        ["Requirements met. You can play it during the trick phase."] = "已满足条件。可在技巧阶段使用。",
        ["Wait for the current action to finish."] = "请等待当前动作结束。",
        ["You can use it now."] = "现在可以使用。",
        ["Focused card"] = "当前选中的牌",
        ["Required intoxication %d"] = "所需醉酒程度 %d",
        ["Focused card. Use screen text review to read its description."] = "当前选中的牌。使用文字浏览快捷键阅读说明。",
        ["No drink selection has been shown this turn."] = "本回合尚未显示酒水选择。",
        ["View status or View hand is unavailable on this screen."] = "此画面无法查看状态或手牌。",
        ["Select the bathroom door on the radar and press E to open the passage."] = "在雷达上选择浴室门，然后按 E 打开通道。",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "通往酒吧的门位于浴室入口之后。未找到开放的通道。",
        ["Auto-navigation stopped. Could not reach the target."] = "自动导航已停止。无法到达目标。",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "使用方向键选择，Enter 确认。B 朗读酒水，C 朗读金币。",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U 和 I 切换物体。P 启动自动导航。F5 朝向目标。E 与范围内目标互动。",
        [" Use left or right. Press Enter to confirm."] = " 使用左右方向键。按 Enter 确认。",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " 使用左右方向键并按 Enter 确认。B 朗读酒水，C 朗读金币。M 在可用时查看状态。",
        ["Bar entrance"] = "酒吧入口",
        ["Back room door"] = "后室门",
        ["Gramophone"] = "留声机",
        ["Gramophone box"] = "留声机盒",
        ["Stack of books"] = "一堆书",
        ["Wall mirror"] = "墙上的镜子",
        ["Painting on the right"] = "右侧的画",
        ["Painting on the left"] = "左侧的画",
        ["Armor"] = "盔甲",
        ["Counter shelf"] = "吧台置物架",
        ["Femme's wallet"] = "Femme 的钱包",
        ["Bathroom mirror"] = "浴室镜子",
        ["Stool"] = "凳子",
        ["Bathroom door"] = "浴室门",
        ["Door to the bar"] = "通往酒吧的门",
        ["Point of interest 1"] = "兴趣点 1",
        ["Point of interest 2"] = "兴趣点 2",
        ["Special point of interest"] = "特殊兴趣点",
        ["Bathroom painting"] = "浴室里的画",
        ["Bar table"] = "酒吧桌子",
        ["Box"] = "盒子",
        ["Side of Femme's room"] = "Femme 房间的一侧",
        ["Under Femme's table"] = "Femme 的桌子下方",
        ["Bathroom corner"] = "浴室角落",
        ["Chest"] = "箱柜",
        ["Femme's room door"] = "Femme 的房门",
        ["Femme's documents"] = "Femme 的文件",
        ["Femme's chair"] = "Femme 的椅子",
        ["Femme's note"] = "Femme 的便条",
        ["Stool by the armor"] = "盔甲旁的凳子",
        ["Bar painting"] = "酒吧里的画",
        ["Painting in Femme's room"] = "Femme 房间里的画",
        ["Painting by the bathroom door"] = "浴室门旁的画",
        ["Drinks shown for this turn."] = "本回合显示的酒水。",
        ["1 serving"] = "1 份",
        ["%d servings"] = "%d 份",
        [", strength %d."] = "，酒精度 %d。",
        ["Choose the drinks for the roulette."] = "选择轮盘中的酒水。",
        ["Choose an option."] = "选择一个选项。",
        ["Instructions."] = "说明。",
        ["Your hand."] = "你的手牌。",
        ["Showdown status."] = "对决状态。",
        ["Choose %d card(s) to discard."] = "选择 %d 张牌弃掉。",
        ["Choose a trick or action."] = "选择技巧或动作。",
        ["Choose a trick."] = "选择技巧。",
        ["Glass %d of %d"] = "酒杯 %d / %d",
        ["left"] = "左侧",
        ["center"] = "中间",
        ["right"] = "右侧",
        ["Left glass"] = "左侧酒杯",
        ["Center glass"] = "中间酒杯",
        ["Right glass"] = "右侧酒杯",
        ["Target %d of %d. "] = "目标 %d / %d。 ",
        [". Hidden strength."] = "。酒精度隐藏。",
        [". Strength "] = "。酒精度 ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "你的醉酒程度：%d / %d。Femme：%d / %d。",
        ["plus"] = "增加",
        ["minus"] = "减少",
        ["Your intoxication"] = "你的醉酒程度",
        ["Femme's intoxication"] = "Femme 的醉酒程度",
        ["Your intoxication limit"] = "你的醉酒上限",
        ["Femme's intoxication limit"] = "Femme 的醉酒上限",
        ["No showdown scoreboard on this screen."] = "此画面没有对决计分板。",
        ["Turn %d. "] = "第 %d 回合。 ",
        ["Interactive object %d"] = "互动物体 %d",
        ["behind"] = "后方",
        ["ahead"] = "前方",
        [", behind"] = "，后方",
        ["meter"] = "米",
        ["meters"] = "米",
        [" Object %d of %d."] = " 物体 %d / %d。",
        ["No nearby interactive objects."] = "附近没有互动物体。",
        ["Looking toward "] = "当前朝向： ",
        ["Nearby object: "] = "附近物体： ",
        [". In reach. Press E."] = "。已到范围内。按 E。",
        ["Looking for another passage."] = "正在寻找其他通道。",
        ["The bathroom passage is closed."] = "浴室通道已关闭。",
        ["Auto-navigation cancelled."] = "自动导航已取消。",
        ["Select a target with U or I."] = "使用 U 或 I 选择目标。",
        ["Walking toward "] = "正在走向 ",
        ["Heading to the bathroom entrance."] = "正在前往浴室入口。",
        ["No passage to the target was found."] = "未找到通往目标的通道。",
        [" and %d more"] = " 以及另外 %d 个",
        ["Objects on the radar. "] = "雷达上的物体。 ",
        ["Radar. "] = "雷达。 ",
        ["Use the arrows to review the hand."] = "使用方向键浏览手牌。",
        ["Choose a glass as the card's target."] = "选择酒杯作为此牌的目标。",
        [" One valid target."] = " 一个有效目标。",
        [" %d valid targets."] = " %d 个有效目标。",
        ["Choose a glass."] = "选择一个酒杯。",
        [" One glass available."] = " 一个可用酒杯。",
        [" %d glasses available."] = " %d 个可用酒杯。",
        ["View status."] = "查看状态。",
        ["Press E to interact with the target."] = "按 E 与目标互动。",
        ["Press E or Enter to interact."] = "按 E 或 Enter 互动。",
        [". In reach."] = "。已到范围内。",
        ["Press Enter to continue."] = "按 Enter 继续。",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access。F1 帮助，F2 重复当前动作。T 朗读回合和比分。M 在可用时打开状态或手牌。B 朗读酒水，C 朗读金币。探索中 U 和 I 切换互动物体，P 启动或取消自动导航，F5 朝向目标。按住左或右方向键转动视角，上下方向键移动。E 优先与范围内的雷达目标互动。菜单中用方向键选择，Enter 确认。设置中 Tab 切换下一标签页，Shift Tab 切换上一页。上下方向键选择，Escape 返回。滑块使用左右方向键或 Page Up、Page Down 调节。Control Shift F6 重复焦点。F7 和 F8 浏览文字，F9 刷新。F10 重复最后一句对话，F12 停止朗读。",
    },
    ["ja"] = {
        ["Same as game"] = "ゲームと同じ",
        ["Mod language"] = "MODの言語",
        ["Subtitles"] = "字幕",
        ["Yes"] = "はい",
        ["No"] = "いいえ",
        ["Verbosity"] = "読み上げの詳細度",
        ["Detailed"] = "詳細",
        ["Short"] = "簡潔",
        ["Check for updates"] = "更新を確認",
        ["Check for updates on startup"] = "起動時に更新を確認",
        ["An update check is already in progress."] = "すでに更新を確認中です。",
        ["Checking for updates."] = "更新を確認中です。",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s が利用可能です。今すぐ更新しますか？ゲームが再起動します。",
        ["Downloading the update. The game will restart after verification."] = "更新をダウンロード中です。検証後、ゲームが再起動します。",
        ["Pukey Access %s is up to date."] = "Pukey Access %s は最新です。",
        ["Could not check for updates."] = "更新を確認できませんでした。",
        ["Could not open the update confirmation."] = "更新確認画面を開けませんでした。",
        ["What's new?"] = "更新内容",
        ["Back to update"] = "更新画面に戻る",
        ["No release notes available."] = "更新情報がありません。",
        ["Page %d of %d."] = "%d / %d ページ。",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "変更はすぐに保存されます。字幕は会話の表示とスクリーンリーダーの読み上げを制御します。",
        ["Could not save mod preferences."] = "MODの設定を保存できませんでした。",
        ["The updater is unavailable. Run the Pukey Access installer."] = "更新プログラムが利用できません。Pukey Access のインストーラーを起動してください。",
        ["Could not start the updater."] = "更新プログラムを起動できませんでした。",
        ["Master volume"] = "マスター音量",
        ["Music volume"] = "BGM音量",
        ["Sound effects volume"] = "効果音音量",
        ["Voice volume"] = "ボイス音量",
        ["Field of view"] = "視野角",
        ["Movement speed"] = "移動速度",
        ["Streaming guidelines"] = "配信ガイドライン",
        ["Report an issue"] = "問題を報告",
        ["Checked"] = "チェックあり",
        ["Unchecked"] = "チェックなし",
        ["Unavailable"] = "利用不可",
        ["No readable text here."] = "読み上げ可能なテキストがありません。",
        ["End of text."] = "テキストの末尾です。",
        ["Start of text."] = "テキストの先頭です。",
        ["Unlabelled control"] = "ラベルのない操作項目",
        ["%d of %d"] = "%d / %d",
        ["Tab %d of %d. %s"] = "タブ %d / %d。%s",
        ["Skip. Press Enter to skip the opening."] = "スキップ。Enter キーでオープニングをスキップします。",
        ["Press any key to start."] = "任意のキーを押して開始してください。",
        ["Press Escape to select Skip, then Enter to activate it."] = "Escape キーでスキップを選び、Enter キーで実行します。",
        ["Skip. Press Enter to activate."] = "スキップ。Enter キーで実行します。",
        [" of "] = " / ",
        [" to "] = " から ",
        ["Level"] = "レベル",
        ["Experience"] = "経験値",
        ["Mark %d card(s) with Enter, then choose Discard"] = "Enter キーで %d 枚のカードをマークしてから捨てるを選択",
        ["Menu"] = "メニュー",
        ["Confirm"] = "決定",
        ["Select"] = "選択",
        ["Interact"] = "調べる",
        ["Move"] = "移動",
        ["Back"] = "戻る",
        ["Bonus coins, "] = "ボーナスコイン、 ",
        ["Go back to cancel target selection"] = "戻ると対象の選択をキャンセルします",
        ["coin"] = "コイン",
        ["coins"] = "コイン",
        ["Coin balance unavailable."] = "コイン残高を取得できません。",
        ["Replace drinks"] = "飲み物を交換",
        [". Free"] = "。無料",
        [". Costs "] = "。価格： ",
        [". Balance of "] = "。残高： ",
        ["Help"] = "ヘルプ",
        ["Play with these drinks"] = "この飲み物でプレイ",
        ["Drink information"] = "飲み物の情報",
        ["Round information"] = "ラウンド情報",
        ["Coin information"] = "コイン情報",
        ["Level information"] = "レベル情報",
        ["Trick help"] = "トリックのヘルプ",
        ["Femme's rule"] = "Femme のルール",
        ["Soul trick"] = "ソウルトリック",
        ["View hand"] = "手札を見る",
        ["View status"] = "ステータスを見る",
        ["Previous page"] = "前のページ",
        ["Next page"] = "次のページ",
        ["Face-down card"] = "裏向きのカード",
        [". Sealed"] = "。封印中",
        ["Marked for discard. Press Enter to unmark."] = "捨てるカードとしてマーク済み。Enter キーでマーク解除。",
        ["Press Enter to mark this card for discard."] = "Enter キーでこのカードを捨てる対象としてマークします。",
        ["Cannot use now. The card is sealed."] = "現在使用不可。カードは封印されています。",
        ["This card is not played manually."] = "このカードは手動で使用しません。",
        ["Cannot use now. Intoxication is too low."] = "現在使用不可。酔いが足りません。",
        ["Cannot use now. A rule from Femme prevents it."] = "現在使用不可。Femme のルールによって制限されています。",
        ["Cannot use now. This type of trick is locked."] = "現在使用不可。このトリックの種類はロックされています。",
        ["Cannot use now. Not enough coins."] = "現在使用不可。コインが不足しています。",
        ["Cannot use now. No eligible glass for this card."] = "現在使用不可。このカードに有効なグラスがありません。",
        ["Cannot use now."] = "現在使用できません。",
        ["The game did not report availability."] = "ゲームから使用可否が取得できませんでした。",
        ["Requirements met. You can play it during the trick phase."] = "条件を満たしました。トリックフェーズ中に使用できます。",
        ["Wait for the current action to finish."] = "現在のアクションが終わるまで待ってください。",
        ["You can use it now."] = "今使用できます。",
        ["Focused card"] = "フォーカス中のカード",
        ["Required intoxication %d"] = "必要な酔い %d",
        ["Focused card. Use screen text review to read its description."] = "フォーカス中のカード。テキストレビューで説明を読んでください。",
        ["No drink selection has been shown this turn."] = "このターンの飲み物の選択肢はまだ表示されていません。",
        ["View status or View hand is unavailable on this screen."] = "この画面ではステータスや手札を表示できません。",
        ["Select the bathroom door on the radar and press E to open the passage."] = "レーダーでバスルームの扉を選び、E キーで通路を開いてください。",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "バーへの扉はバスルームの入口の先にあります。開いた通路が見つかりませんでした。",
        ["Auto-navigation stopped. Could not reach the target."] = "自動移動を停止しました。対象に到達できませんでした。",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "矢印キーで選択し Enter で決定。B で飲み物、C でコインを読み上げます。",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U と I で対象を切り替えます。P で自動移動を開始、F5 で対象を向き、範囲内で E で調べます。",
        [" Use left or right. Press Enter to confirm."] = " 左右キーを使用。Enter キーで決定。",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " 左右キーで選び Enter で決定。B で飲み物、C でコインを読み上げ、利用可能な場合 M でステータスを開きます。",
        ["Bar entrance"] = "バーの入口",
        ["Back room door"] = "奥の部屋の扉",
        ["Gramophone"] = "蓄音機",
        ["Gramophone box"] = "蓄音機の箱",
        ["Stack of books"] = "積まれた本",
        ["Wall mirror"] = "壁の鏡",
        ["Painting on the right"] = "右の絵",
        ["Painting on the left"] = "左の絵",
        ["Armor"] = "鎧",
        ["Counter shelf"] = "カウンターの棚",
        ["Femme's wallet"] = "Femme の財布",
        ["Bathroom mirror"] = "バスルームの鏡",
        ["Stool"] = "スツール",
        ["Bathroom door"] = "バスルームの扉",
        ["Door to the bar"] = "バーへの扉",
        ["Point of interest 1"] = "注目ポイント 1",
        ["Point of interest 2"] = "注目ポイント 2",
        ["Special point of interest"] = "特別な注目ポイント",
        ["Bathroom painting"] = "バスルームの絵",
        ["Bar table"] = "バーのテーブル",
        ["Box"] = "箱",
        ["Side of Femme's room"] = "Femme の部屋の側面",
        ["Under Femme's table"] = "Femme のテーブルの下",
        ["Bathroom corner"] = "バスルームの隅",
        ["Chest"] = "宝箱",
        ["Femme's room door"] = "Femme の部屋の扉",
        ["Femme's documents"] = "Femme の書類",
        ["Femme's chair"] = "Femme の椅子",
        ["Femme's note"] = "Femme のメモ",
        ["Stool by the armor"] = "鎧のそばのスツール",
        ["Bar painting"] = "バーの絵",
        ["Painting in Femme's room"] = "Femme の部屋の絵",
        ["Painting by the bathroom door"] = "バスルームの扉のそばの絵",
        ["Drinks shown for this turn."] = "このターンの飲み物。",
        ["1 serving"] = "1 杯",
        ["%d servings"] = "%d 杯",
        [", strength %d."] = "、度数 %d。",
        ["Choose the drinks for the roulette."] = "ルーレットの飲み物を選んでください。",
        ["Choose an option."] = "項目を選んでください。",
        ["Instructions."] = "説明。",
        ["Your hand."] = "あなたの手札。",
        ["Showdown status."] = "対決のステータス。",
        ["Choose %d card(s) to discard."] = "捨てるカードを %d 枚選んでください。",
        ["Choose a trick or action."] = "トリックまたはアクションを選択。",
        ["Choose a trick."] = "トリックを選んでください。",
        ["Glass %d of %d"] = "グラス %d / %d",
        ["left"] = "左",
        ["center"] = "中央",
        ["right"] = "右",
        ["Left glass"] = "左のグラス",
        ["Center glass"] = "中央のグラス",
        ["Right glass"] = "右のグラス",
        ["Target %d of %d. "] = "対象 %d / %d。 ",
        [". Hidden strength."] = "。度数は不明です。",
        [". Strength "] = "。度数 ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "あなたの酔い：%d / %d。Femme：%d / %d。",
        ["plus"] = "プラス",
        ["minus"] = "マイナス",
        ["Your intoxication"] = "あなたの酔い",
        ["Femme's intoxication"] = "Femme の酔い",
        ["Your intoxication limit"] = "あなたの酔いの上限",
        ["Femme's intoxication limit"] = "Femme の酔いの上限",
        ["No showdown scoreboard on this screen."] = "この画面に対決スコアがありません。",
        ["Turn %d. "] = "ターン %d。 ",
        ["Interactive object %d"] = "インタラクティブな対象 %d",
        ["behind"] = "後ろ",
        ["ahead"] = "前",
        [", behind"] = "、後ろ",
        ["meter"] = "メートル",
        ["meters"] = "メートル",
        [" Object %d of %d."] = " 対象 %d / %d。",
        ["No nearby interactive objects."] = "近くに調べられる対象がありません。",
        ["Looking toward "] = "向いている対象： ",
        ["Nearby object: "] = "近くの対象： ",
        [". In reach. Press E."] = "。範囲内です。E キーを押してください。",
        ["Looking for another passage."] = "別の通路を探しています。",
        ["The bathroom passage is closed."] = "バスルームの通路は閉まっています。",
        ["Auto-navigation cancelled."] = "自動移動をキャンセルしました。",
        ["Select a target with U or I."] = "U または I で対象を選んでください。",
        ["Walking toward "] = "移動先： ",
        ["Heading to the bathroom entrance."] = "バスルームの入口に向かっています。",
        ["No passage to the target was found."] = "対象への通路が見つかりませんでした。",
        [" and %d more"] = " ほか %d 件",
        ["Objects on the radar. "] = "レーダー上の対象。 ",
        ["Radar. "] = "レーダー。 ",
        ["Use the arrows to review the hand."] = "矢印キーで手札を確認してください。",
        ["Choose a glass as the card's target."] = "カードの対象となるグラスを選んでください。",
        [" One valid target."] = " 有効な対象は 1 件です。",
        [" %d valid targets."] = " 有効な対象は %d 件です。",
        ["Choose a glass."] = "グラスを選んでください。",
        [" One glass available."] = " 選べるグラスは 1 杯です。",
        [" %d glasses available."] = " 選べるグラスは %d 杯です。",
        ["View status."] = "ステータスを見る。",
        ["Press E to interact with the target."] = "E キーで対象を調べます。",
        ["Press E or Enter to interact."] = "E または Enter キーで調べます。",
        [". In reach."] = "。範囲内です。",
        ["Press Enter to continue."] = "Enter キーで続けてください。",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access。F1 でヘルプ、F2 で現在のアクションを繰り返します。T でターンとスコア、M でステータスや手札。B で飲み物、C でコインを読み上げます。探索中は U と I で対象を切り替え、P で自動移動を開始またはキャンセル。F5 で対象を向きます。左右キーを長押しして視点を回転、上下キーで移動。E で範囲内のレーダー対象を調べます。メニューでは矢印キーと Enter で操作します。設定では Tab で次のタブ、Shift Tab で前のタブ。上下キーで項目を選択、Escape で戻る。スライダーは左右キーまたは Page Up、Page Down で調整します。Control Shift F6 でフォーカスを繰り返し、F7 と F8 でテキストレビュー、F9 で更新。F10 で最後の会話、F12 で読み上げ停止。",
    },
    ["ko"] = {
        ["Same as game"] = "게임 언어 따르기",
        ["Mod language"] = "모드 언어",
        ["Subtitles"] = "자막",
        ["Yes"] = "예",
        ["No"] = "아니요",
        ["Verbosity"] = "읽기 상세 정도",
        ["Detailed"] = "상세",
        ["Short"] = "간단",
        ["Check for updates"] = "업데이트 확인",
        ["Check for updates on startup"] = "시작할 때 업데이트 확인",
        ["An update check is already in progress."] = "이미 업데이트를 확인 중입니다.",
        ["Checking for updates."] = "업데이트 확인 중입니다.",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s 버전이 있습니다. 지금 업데이트할까요? 게임이 재시작됩니다.",
        ["Downloading the update. The game will restart after verification."] = "업데이트 다운로드 중입니다. 검증 후 게임이 재시작됩니다.",
        ["Pukey Access %s is up to date."] = "Pukey Access %s는 최신 버전입니다.",
        ["Could not check for updates."] = "업데이트를 확인할 수 없습니다.",
        ["Could not open the update confirmation."] = "업데이트 확인 창을 열 수 없습니다.",
        ["What's new?"] = "새로운 기능은?",
        ["Back to update"] = "업데이트로 돌아가기",
        ["No release notes available."] = "릴리스 노트가 없습니다.",
        ["Page %d of %d."] = "%d / %d 페이지.",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "변경 사항은 즉시 저장됩니다. 자막 설정은 대화 텍스트 표시와 화면 읽기를 제어합니다.",
        ["Could not save mod preferences."] = "모드 설정을 저장할 수 없습니다.",
        ["The updater is unavailable. Run the Pukey Access installer."] = "업데이트 프로그램을 사용할 수 없습니다. Pukey Access 설치 프로그램을 실행하세요.",
        ["Could not start the updater."] = "업데이트 프로그램을 시작할 수 없습니다.",
        ["Master volume"] = "전체 음량",
        ["Music volume"] = "음악 음량",
        ["Sound effects volume"] = "효과음 음량",
        ["Voice volume"] = "음성 음량",
        ["Field of view"] = "시야각",
        ["Movement speed"] = "이동 속도",
        ["Streaming guidelines"] = "방송 가이드라인",
        ["Report an issue"] = "문제 신고",
        ["Checked"] = "선택됨",
        ["Unchecked"] = "선택 안 됨",
        ["Unavailable"] = "사용할 수 없음",
        ["No readable text here."] = "읽을 수 있는 텍스트가 없습니다.",
        ["End of text."] = "텍스트 끝입니다.",
        ["Start of text."] = "텍스트 시작입니다.",
        ["Unlabelled control"] = "레이블이 없는 컨트롤",
        ["%d of %d"] = "%d / %d",
        ["Tab %d of %d. %s"] = "탭 %d / %d. %s",
        ["Skip. Press Enter to skip the opening."] = "건너뛰기. Enter 키를 눌러 오프닝을 건너뜁니다.",
        ["Press any key to start."] = "아무 키나 눌러 시작하세요.",
        ["Press Escape to select Skip, then Enter to activate it."] = "Escape 키로 건너뛰기를 선택한 후 Enter 키로 확인하세요.",
        ["Skip. Press Enter to activate."] = "건너뛰기. Enter 키로 확인하세요.",
        [" of "] = " / ",
        [" to "] = " 에서 ",
        ["Level"] = "레벨",
        ["Experience"] = "경험치",
        ["Mark %d card(s) with Enter, then choose Discard"] = "Enter 키로 카드 %d장을 표시한 다음 버리기를 선택하세요",
        ["Menu"] = "메뉴",
        ["Confirm"] = "확인",
        ["Select"] = "선택",
        ["Interact"] = "상호작용",
        ["Move"] = "이동",
        ["Back"] = "뒤로",
        ["Bonus coins, "] = "보너스 코인, ",
        ["Go back to cancel target selection"] = "뒤로 가서 대상 선택을 취소하세요",
        ["coin"] = "코인",
        ["coins"] = "코인",
        ["Coin balance unavailable."] = "코인 잔액을 확인할 수 없습니다.",
        ["Replace drinks"] = "음료 교체",
        [". Free"] = ". 무료",
        [". Costs "] = ". 비용: ",
        [". Balance of "] = ". 잔액: ",
        ["Help"] = "도움말",
        ["Play with these drinks"] = "이 음료로 시작",
        ["Drink information"] = "음료 정보",
        ["Round information"] = "라운드 정보",
        ["Coin information"] = "코인 정보",
        ["Level information"] = "레벨 정보",
        ["Trick help"] = "트릭 도움말",
        ["Femme's rule"] = "Femme의 규칙",
        ["Soul trick"] = "소울 트릭",
        ["View hand"] = "손패 보기",
        ["View status"] = "상태 보기",
        ["Previous page"] = "이전 페이지",
        ["Next page"] = "다음 페이지",
        ["Face-down card"] = "뒷면 카드",
        [". Sealed"] = ". 봉인됨",
        ["Marked for discard. Press Enter to unmark."] = "버릴 카드로 표시됨. Enter 키로 표시를 해제하세요.",
        ["Press Enter to mark this card for discard."] = "Enter 키로 버릴 카드로 표시하세요.",
        ["Cannot use now. The card is sealed."] = "현재 사용할 수 없습니다. 카드가 봉인되어 있습니다.",
        ["This card is not played manually."] = "이 카드는 수동으로 사용할 수 없습니다.",
        ["Cannot use now. Intoxication is too low."] = "현재 사용할 수 없습니다. 취기가 부족합니다.",
        ["Cannot use now. A rule from Femme prevents it."] = "현재 사용할 수 없습니다. Femme의 규칙이 막고 있습니다.",
        ["Cannot use now. This type of trick is locked."] = "현재 사용할 수 없습니다. 이 유형의 트릭은 잠겨 있습니다.",
        ["Cannot use now. Not enough coins."] = "현재 사용할 수 없습니다. 코인이 부족합니다.",
        ["Cannot use now. No eligible glass for this card."] = "현재 사용할 수 없습니다. 이 카드에 맞는 잔이 없습니다.",
        ["Cannot use now."] = "현재 사용할 수 없습니다.",
        ["The game did not report availability."] = "게임이 사용 가능 여부를 제공하지 않았습니다.",
        ["Requirements met. You can play it during the trick phase."] = "조건을 충족했습니다. 트릭 단계에서 사용할 수 있습니다.",
        ["Wait for the current action to finish."] = "현재 행동이 끝날 때까지 기다리세요.",
        ["You can use it now."] = "지금 사용할 수 있습니다.",
        ["Focused card"] = "현재 선택된 카드",
        ["Required intoxication %d"] = "필요한 취기 %d",
        ["Focused card. Use screen text review to read its description."] = "선택된 카드입니다. 텍스트 검토로 설명을 읽으세요.",
        ["No drink selection has been shown this turn."] = "이번 턴에는 아직 음료 선택이 표시되지 않았습니다.",
        ["View status or View hand is unavailable on this screen."] = "이 화면에서는 상태 또는 손패를 볼 수 없습니다.",
        ["Select the bathroom door on the radar and press E to open the passage."] = "레이더에서 욕실 문을 선택하고 E 키로 통로를 여세요.",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "바로 가는 문은 욕실 입구 너머에 있습니다. 열린 통로를 찾지 못했습니다.",
        ["Auto-navigation stopped. Could not reach the target."] = "자동 이동이 중지되었습니다. 대상에 도달하지 못했습니다.",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "방향키로 선택하고 Enter 키로 확인하세요. B는 음료, C는 코인을 읽습니다.",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U 및 I로 물체를 전환합니다. P로 자동 이동 시작, F5로 대상을 바라보고, 범위 안에서 E로 상호작용합니다.",
        [" Use left or right. Press Enter to confirm."] = " 왼쪽 또는 오른쪽 방향키를 사용하세요. Enter 키로 확인하세요.",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " 왼쪽 또는 오른쪽 방향키로 선택하고 Enter 키로 확인하세요. B는 음료, C는 코인을 읽습니다. M은 가능한 경우 상태를 엽니다.",
        ["Bar entrance"] = "바 입구",
        ["Back room door"] = "뒷방 문",
        ["Gramophone"] = "축음기",
        ["Gramophone box"] = "축음기 상자",
        ["Stack of books"] = "책 더미",
        ["Wall mirror"] = "벽 거울",
        ["Painting on the right"] = "오른쪽 그림",
        ["Painting on the left"] = "왼쪽 그림",
        ["Armor"] = "갑옷",
        ["Counter shelf"] = "카운터 선반",
        ["Femme's wallet"] = "Femme의 지갑",
        ["Bathroom mirror"] = "욕실 거울",
        ["Stool"] = "스툴",
        ["Bathroom door"] = "욕실 문",
        ["Door to the bar"] = "바로 가는 문",
        ["Point of interest 1"] = "관심 지점 1",
        ["Point of interest 2"] = "관심 지점 2",
        ["Special point of interest"] = "특별 관심 지점",
        ["Bathroom painting"] = "욕실 그림",
        ["Bar table"] = "바 테이블",
        ["Box"] = "상자",
        ["Side of Femme's room"] = "Femme 방 옆",
        ["Under Femme's table"] = "Femme 테이블 아래",
        ["Bathroom corner"] = "욕실 구석",
        ["Chest"] = "궤짝",
        ["Femme's room door"] = "Femme의 방문",
        ["Femme's documents"] = "Femme의 문서",
        ["Femme's chair"] = "Femme의 의자",
        ["Femme's note"] = "Femme의 메모",
        ["Stool by the armor"] = "갑옷 옆 스툴",
        ["Bar painting"] = "바의 그림",
        ["Painting in Femme's room"] = "Femme 방의 그림",
        ["Painting by the bathroom door"] = "욕실 문 옆 그림",
        ["Drinks shown for this turn."] = "이번 턴의 음료.",
        ["1 serving"] = "1 잔",
        ["%d servings"] = "%d 잔",
        [", strength %d."] = ", 도수 %d.",
        ["Choose the drinks for the roulette."] = "룰렛 음료를 선택하세요.",
        ["Choose an option."] = "옵션을 선택하세요.",
        ["Instructions."] = "설명.",
        ["Your hand."] = "내 손패.",
        ["Showdown status."] = "대결 상태.",
        ["Choose %d card(s) to discard."] = "버릴 카드 %d장을 선택하세요.",
        ["Choose a trick or action."] = "트릭이나 행동을 선택하세요.",
        ["Choose a trick."] = "트릭을 선택하세요.",
        ["Glass %d of %d"] = "잔 %d / %d",
        ["left"] = "왼쪽",
        ["center"] = "가운데",
        ["right"] = "오른쪽",
        ["Left glass"] = "왼쪽 잔",
        ["Center glass"] = "가운데 잔",
        ["Right glass"] = "오른쪽 잔",
        ["Target %d of %d. "] = "대상 %d / %d. ",
        [". Hidden strength."] = ". 도수가 숨겨져 있습니다.",
        [". Strength "] = ". 도수 ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "내 취기: %d / %d. Femme: %d / %d.",
        ["plus"] = "증가",
        ["minus"] = "감소",
        ["Your intoxication"] = "내 취기",
        ["Femme's intoxication"] = "Femme의 취기",
        ["Your intoxication limit"] = "내 취기 한도",
        ["Femme's intoxication limit"] = "Femme의 취기 한도",
        ["No showdown scoreboard on this screen."] = "이 화면에는 대결 점수판이 없습니다.",
        ["Turn %d. "] = "%d 턴. ",
        ["Interactive object %d"] = "상호작용 물체 %d",
        ["behind"] = "뒤쪽",
        ["ahead"] = "앞쪽",
        [", behind"] = ", 뒤쪽",
        ["meter"] = "미터",
        ["meters"] = "미터",
        [" Object %d of %d."] = " 물체 %d / %d.",
        ["No nearby interactive objects."] = "근처에 상호작용 물체가 없습니다.",
        ["Looking toward "] = "바라보는 대상: ",
        ["Nearby object: "] = "근처 물체: ",
        [". In reach. Press E."] = ". 범위 안입니다. E 키를 누르세요.",
        ["Looking for another passage."] = "다른 통로를 찾는 중입니다.",
        ["The bathroom passage is closed."] = "욕실 통로가 닫혀 있습니다.",
        ["Auto-navigation cancelled."] = "자동 이동이 취소되었습니다.",
        ["Select a target with U or I."] = "U 또는 I로 대상을 선택하세요.",
        ["Walking toward "] = "이동 중인 대상: ",
        ["Heading to the bathroom entrance."] = "욕실 입구로 이동 중입니다.",
        ["No passage to the target was found."] = "대상으로 가는 통로를 찾지 못했습니다.",
        [" and %d more"] = " 및 %d개 더",
        ["Objects on the radar. "] = "레이더의 물체. ",
        ["Radar. "] = "레이더. ",
        ["Use the arrows to review the hand."] = "방향키로 손패를 검토하세요.",
        ["Choose a glass as the card's target."] = "카드의 대상으로 잔을 선택하세요.",
        [" One valid target."] = " 가능한 대상 1개.",
        [" %d valid targets."] = " 가능한 대상 %d개.",
        ["Choose a glass."] = "잔을 선택하세요.",
        [" One glass available."] = " 사용 가능한 잔 1개.",
        [" %d glasses available."] = " 사용 가능한 잔 %d개.",
        ["View status."] = "상태 보기.",
        ["Press E to interact with the target."] = "E 키로 대상과 상호작용하세요.",
        ["Press E or Enter to interact."] = "E 또는 Enter 키로 상호작용하세요.",
        [". In reach."] = ". 범위 안입니다.",
        ["Press Enter to continue."] = "Enter 키로 계속하세요.",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access. F1 도움말, F2 현재 행동 반복. T는 턴과 점수를 읽습니다. M은 가능한 상태나 손패를 엽니다. B는 음료, C는 코인을 읽습니다. 탐색 중 U와 I는 물체를 전환하고 P는 자동 이동을 시작하거나 취소합니다. F5는 대상을 바라봅니다. 왼쪽이나 오른쪽 방향키를 눌러 카메라를 돌리고 위아래 방향키로 이동하세요. E는 범위 안의 레이더 대상과 상호작용합니다. 메뉴에서는 방향키로 선택하고 Enter 키로 확인하세요. 설정에서 Tab은 다음 탭, Shift Tab은 이전 탭으로 이동합니다. 위아래 방향키로 옵션을 선택하고 Escape로 돌아갑니다. 슬라이더는 좌우 방향키나 Page Up, Page Down으로 조정하세요. Control Shift F6은 포커스를 반복합니다. F7과 F8은 텍스트 검토, F9는 새로고침입니다. F10은 마지막 대화 반복, F12는 읽기 중지입니다.",
    },
    ["th"] = {
        ["Same as game"] = "ตามภาษาของเกม",
        ["Mod language"] = "ภาษาของม็อด",
        ["Subtitles"] = "คำบรรยาย",
        ["Yes"] = "ใช่",
        ["No"] = "ไม่",
        ["Verbosity"] = "ระดับรายละเอียด",
        ["Detailed"] = "ละเอียด",
        ["Short"] = "กระชับ",
        ["Check for updates"] = "ตรวจสอบการอัปเดต",
        ["Check for updates on startup"] = "ตรวจสอบการอัปเดตเมื่อเริ่มเกม",
        ["An update check is already in progress."] = "กำลังตรวจสอบการอัปเดตอยู่แล้ว",
        ["Checking for updates."] = "กำลังตรวจสอบการอัปเดต",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s พร้อมใช้งาน อัปเดตตอนนี้หรือไม่ เกมจะเริ่มใหม่",
        ["Downloading the update. The game will restart after verification."] = "กำลังดาวน์โหลดการอัปเดต เกมจะเริ่มใหม่หลังตรวจสอบไฟล์เสร็จ",
        ["Pukey Access %s is up to date."] = "Pukey Access %s เป็นเวอร์ชันล่าสุดแล้ว",
        ["Could not check for updates."] = "ไม่สามารถตรวจสอบการอัปเดตได้",
        ["Could not open the update confirmation."] = "ไม่สามารถเปิดหน้าต่างยืนยันการอัปเดตได้",
        ["What's new?"] = "มีอะไรใหม่",
        ["Back to update"] = "กลับไปยังการอัปเดต",
        ["No release notes available."] = "ไม่มีบันทึกการอัปเดต",
        ["Page %d of %d."] = "หน้า %d จาก %d",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "บันทึกการเปลี่ยนแปลงทันที การตั้งค่าคำบรรยายจะควบคุมข้อความบทสนทนาและการอ่านจากโปรแกรมอ่านหน้าจอ",
        ["Could not save mod preferences."] = "ไม่สามารถบันทึกการตั้งค่าม็อดได้",
        ["The updater is unavailable. Run the Pukey Access installer."] = "โปรแกรมอัปเดตไม่พร้อมใช้งาน โปรดเรียกใช้ตัวติดตั้ง Pukey Access",
        ["Could not start the updater."] = "ไม่สามารถเริ่มโปรแกรมอัปเดตได้",
        ["Master volume"] = "ระดับเสียงหลัก",
        ["Music volume"] = "ระดับเสียงเพลง",
        ["Sound effects volume"] = "ระดับเสียงเอฟเฟกต์",
        ["Voice volume"] = "ระดับเสียงพูด",
        ["Field of view"] = "มุมมองภาพ",
        ["Movement speed"] = "ความเร็วในการเคลื่อนที่",
        ["Streaming guidelines"] = "แนวทางการสตรีม",
        ["Report an issue"] = "รายงานปัญหา",
        ["Checked"] = "เลือกแล้ว",
        ["Unchecked"] = "ไม่ได้เลือก",
        ["Unavailable"] = "ไม่พร้อมใช้งาน",
        ["No readable text here."] = "ไม่มีข้อความให้อ่าน",
        ["End of text."] = "สิ้นสุดข้อความ",
        ["Start of text."] = "เริ่มต้นข้อความ",
        ["Unlabelled control"] = "ตัวควบคุมที่ไม่มีป้ายกำกับ",
        ["%d of %d"] = "%d จาก %d",
        ["Tab %d of %d. %s"] = "แท็บ %d จาก %d %s",
        ["Skip. Press Enter to skip the opening."] = "ข้าม กด Enter เพื่อข้ามฉากเปิดเกม",
        ["Press any key to start."] = "กดปุ่มใดก็ได้เพื่อเริ่ม",
        ["Press Escape to select Skip, then Enter to activate it."] = "กด Escape เพื่อเลือกข้าม แล้วกด Enter เพื่อยืนยัน",
        ["Skip. Press Enter to activate."] = "ข้าม กด Enter เพื่อยืนยัน",
        [" of "] = " จาก ",
        [" to "] = " เป็น ",
        ["Level"] = "ระดับ",
        ["Experience"] = "ประสบการณ์",
        ["Mark %d card(s) with Enter, then choose Discard"] = "กด Enter เพื่อทำเครื่องหมายไพ่ %d ใบ แล้วเลือกทิ้งไพ่",
        ["Menu"] = "เมนู",
        ["Confirm"] = "ยืนยัน",
        ["Select"] = "เลือก",
        ["Interact"] = "โต้ตอบ",
        ["Move"] = "เคลื่อนที่",
        ["Back"] = "ย้อนกลับ",
        ["Bonus coins, "] = "เหรียญโบนัส ",
        ["Go back to cancel target selection"] = "ย้อนกลับเพื่อยกเลิกการเลือกเป้าหมาย",
        ["coin"] = "เหรียญ",
        ["coins"] = "เหรียญ",
        ["Coin balance unavailable."] = "ไม่สามารถดูยอดเหรียญได้",
        ["Replace drinks"] = "เปลี่ยนเครื่องดื่ม",
        [". Free"] = ". ฟรี",
        [". Costs "] = ". ราคา ",
        [". Balance of "] = ". ยอดคงเหลือ ",
        ["Help"] = "วิธีเล่น",
        ["Play with these drinks"] = "เล่นด้วยเครื่องดื่มเหล่านี้",
        ["Drink information"] = "ข้อมูลเครื่องดื่ม",
        ["Round information"] = "ข้อมูลรอบ",
        ["Coin information"] = "ข้อมูลเหรียญ",
        ["Level information"] = "ข้อมูลระดับ",
        ["Trick help"] = "วิธีใช้กลเม็ด",
        ["Femme's rule"] = "กฎของ Femme",
        ["Soul trick"] = "กลเม็ดวิญญาณ",
        ["View hand"] = "ดูไพ่ในมือ",
        ["View status"] = "ดูสถานะ",
        ["Previous page"] = "หน้าก่อนหน้า",
        ["Next page"] = "หน้าถัดไป",
        ["Face-down card"] = "ไพ่คว่ำ",
        [". Sealed"] = ". ถูกผนึก",
        ["Marked for discard. Press Enter to unmark."] = "ทำเครื่องหมายเพื่อทิ้งแล้ว กด Enter เพื่อยกเลิก",
        ["Press Enter to mark this card for discard."] = "กด Enter เพื่อทำเครื่องหมายทิ้งไพ่ใบนี้",
        ["Cannot use now. The card is sealed."] = "ไม่สามารถใช้ได้ตอนนี้ ไพ่ถูกผนึกอยู่",
        ["This card is not played manually."] = "ไพ่ใบนี้ไม่ได้ใช้ด้วยตนเอง",
        ["Cannot use now. Intoxication is too low."] = "ไม่สามารถใช้ได้ตอนนี้ ระดับความเมาต่ำเกินไป",
        ["Cannot use now. A rule from Femme prevents it."] = "ไม่สามารถใช้ได้ตอนนี้ เพราะกฎของ Femme",
        ["Cannot use now. This type of trick is locked."] = "ไม่สามารถใช้ได้ตอนนี้ กลเม็ดประเภทนี้ถูกล็อก",
        ["Cannot use now. Not enough coins."] = "ไม่สามารถใช้ได้ตอนนี้ เหรียญไม่เพียงพอ",
        ["Cannot use now. No eligible glass for this card."] = "ไม่สามารถใช้ได้ตอนนี้ ไม่มีแก้วที่ใช้กับไพ่ใบนี้ได้",
        ["Cannot use now."] = "ไม่สามารถใช้ได้ตอนนี้",
        ["The game did not report availability."] = "เกมไม่ได้ระบุว่าสามารถใช้ได้หรือไม่",
        ["Requirements met. You can play it during the trick phase."] = "เงื่อนไขครบแล้ว ใช้ได้ในช่วงกลเม็ด",
        ["Wait for the current action to finish."] = "รอให้การกระทำปัจจุบันเสร็จสิ้นก่อน",
        ["You can use it now."] = "สามารถใช้ได้ตอนนี้",
        ["Focused card"] = "ไพ่ที่เลือกอยู่",
        ["Required intoxication %d"] = "ระดับความเมาที่ต้องการ %d",
        ["Focused card. Use screen text review to read its description."] = "ไพ่ที่เลือกอยู่ ใช้การทบทวนข้อความเพื่ออ่านคำอธิบาย",
        ["No drink selection has been shown this turn."] = "ยังไม่มีการแสดงตัวเลือกเครื่องดื่มในเทิร์นนี้",
        ["View status or View hand is unavailable on this screen."] = "ไม่สามารถดูสถานะหรือไพ่ในมือบนหน้าจอนี้ได้",
        ["Select the bathroom door on the radar and press E to open the passage."] = "เลือกประตูห้องน้ำบนเรดาร์ แล้วกด E เพื่อเปิดทาง",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "ประตูไปยังบาร์อยู่เลยทางเข้าห้องน้ำ ไม่พบทางที่เปิดอยู่",
        ["Auto-navigation stopped. Could not reach the target."] = "หยุดนำทางอัตโนมัติ ไม่สามารถไปถึงเป้าหมายได้",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "ใช้ปุ่มลูกศรเพื่อเลือกและ Enter เพื่อยืนยัน B อ่านเครื่องดื่ม C อ่านเหรียญ",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U และ I สลับวัตถุ P เริ่มนำทางอัตโนมัติ F5 หันหน้าไปยังเป้าหมาย E โต้ตอบเมื่ออยู่ในระยะ",
        [" Use left or right. Press Enter to confirm."] = " ใช้ปุ่มซ้ายหรือขวา กด Enter เพื่อยืนยัน",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " ใช้ปุ่มซ้ายหรือขวาและกด Enter เพื่อยืนยัน B อ่านเครื่องดื่ม C อ่านเหรียญ M เปิดสถานะเมื่อใช้ได้",
        ["Bar entrance"] = "ทางเข้าบาร์",
        ["Back room door"] = "ประตูห้องด้านหลัง",
        ["Gramophone"] = "เครื่องเล่นแผ่นเสียง",
        ["Gramophone box"] = "กล่องเครื่องเล่นแผ่นเสียง",
        ["Stack of books"] = "กองหนังสือ",
        ["Wall mirror"] = "กระจกติดผนัง",
        ["Painting on the right"] = "ภาพวาดด้านขวา",
        ["Painting on the left"] = "ภาพวาดด้านซ้าย",
        ["Armor"] = "ชุดเกราะ",
        ["Counter shelf"] = "ชั้นวางของเคาน์เตอร์",
        ["Femme's wallet"] = "กระเป๋าสตางค์ของ Femme",
        ["Bathroom mirror"] = "กระจกห้องน้ำ",
        ["Stool"] = "เก้าอี้เตี้ย",
        ["Bathroom door"] = "ประตูห้องน้ำ",
        ["Door to the bar"] = "ประตูไปยังบาร์",
        ["Point of interest 1"] = "จุดน่าสนใจ 1",
        ["Point of interest 2"] = "จุดน่าสนใจ 2",
        ["Special point of interest"] = "จุดน่าสนใจพิเศษ",
        ["Bathroom painting"] = "ภาพวาดในห้องน้ำ",
        ["Bar table"] = "โต๊ะในบาร์",
        ["Box"] = "กล่อง",
        ["Side of Femme's room"] = "ด้านข้างห้องของ Femme",
        ["Under Femme's table"] = "ใต้โต๊ะของ Femme",
        ["Bathroom corner"] = "มุมห้องน้ำ",
        ["Chest"] = "หีบ",
        ["Femme's room door"] = "ประตูห้อง Femme",
        ["Femme's documents"] = "เอกสารของ Femme",
        ["Femme's chair"] = "เก้าอี้ของ Femme",
        ["Femme's note"] = "โน้ตของ Femme",
        ["Stool by the armor"] = "เก้าอี้เตี้ยข้างชุดเกราะ",
        ["Bar painting"] = "ภาพวาดในบาร์",
        ["Painting in Femme's room"] = "ภาพวาดในห้อง Femme",
        ["Painting by the bathroom door"] = "ภาพวาดข้างประตูห้องน้ำ",
        ["Drinks shown for this turn."] = "เครื่องดื่มที่แสดงในเทิร์นนี้",
        ["1 serving"] = "1 แก้ว",
        ["%d servings"] = "%d แก้ว",
        [", strength %d."] = ", ความแรง %d",
        ["Choose the drinks for the roulette."] = "เลือกเครื่องดื่มสำหรับรูเล็ต",
        ["Choose an option."] = "เลือกตัวเลือก",
        ["Instructions."] = "คำแนะนำ",
        ["Your hand."] = "ไพ่ในมือของคุณ",
        ["Showdown status."] = "สถานะการดวล",
        ["Choose %d card(s) to discard."] = "เลือกไพ่ %d ใบเพื่อทิ้ง",
        ["Choose a trick or action."] = "เลือกกลเม็ดหรือการกระทำ",
        ["Choose a trick."] = "เลือกกลเม็ด",
        ["Glass %d of %d"] = "แก้ว %d จาก %d",
        ["left"] = "ซ้าย",
        ["center"] = "ตรงกลาง",
        ["right"] = "ขวา",
        ["Left glass"] = "แก้วซ้าย",
        ["Center glass"] = "แก้วกลาง",
        ["Right glass"] = "แก้วขวา",
        ["Target %d of %d. "] = "เป้าหมาย %d จาก %d ",
        [". Hidden strength."] = ". ไม่ทราบความแรง",
        [". Strength "] = ". ความแรง ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "ระดับความเมาของคุณ: %d จาก %d Femme: %d จาก %d",
        ["plus"] = "เพิ่ม",
        ["minus"] = "ลด",
        ["Your intoxication"] = "ระดับความเมาของคุณ",
        ["Femme's intoxication"] = "ระดับความเมาของ Femme",
        ["Your intoxication limit"] = "ขีดจำกัดความเมาของคุณ",
        ["Femme's intoxication limit"] = "ขีดจำกัดความเมาของ Femme",
        ["No showdown scoreboard on this screen."] = "ไม่มีคะแนนการดวลบนหน้าจอนี้",
        ["Turn %d. "] = "เทิร์น %d ",
        ["Interactive object %d"] = "วัตถุที่โต้ตอบได้ %d",
        ["behind"] = "ด้านหลัง",
        ["ahead"] = "ด้านหน้า",
        [", behind"] = ", ด้านหลัง",
        ["meter"] = "เมตร",
        ["meters"] = "เมตร",
        [" Object %d of %d."] = " วัตถุ %d จาก %d",
        ["No nearby interactive objects."] = "ไม่มีวัตถุที่โต้ตอบได้ในบริเวณใกล้เคียง",
        ["Looking toward "] = "กำลังมองไปที่ ",
        ["Nearby object: "] = "วัตถุใกล้เคียง: ",
        [". In reach. Press E."] = ". อยู่ในระยะ กด E",
        ["Looking for another passage."] = "กำลังหาทางอื่น",
        ["The bathroom passage is closed."] = "ทางผ่านห้องน้ำปิดอยู่",
        ["Auto-navigation cancelled."] = "ยกเลิกการนำทางอัตโนมัติแล้ว",
        ["Select a target with U or I."] = "เลือกเป้าหมายด้วย U หรือ I",
        ["Walking toward "] = "กำลังเดินไปยัง ",
        ["Heading to the bathroom entrance."] = "กำลังมุ่งหน้าไปยังทางเข้าห้องน้ำ",
        ["No passage to the target was found."] = "ไม่พบทางไปยังเป้าหมาย",
        [" and %d more"] = " และอีก %d รายการ",
        ["Objects on the radar. "] = "วัตถุบนเรดาร์ ",
        ["Radar. "] = "เรดาร์ ",
        ["Use the arrows to review the hand."] = "ใช้ปุ่มลูกศรเพื่อดูไพ่ในมือ",
        ["Choose a glass as the card's target."] = "เลือกแก้วเป็นเป้าหมายของไพ่",
        [" One valid target."] = " มีเป้าหมายที่ใช้ได้ 1 รายการ",
        [" %d valid targets."] = " มีเป้าหมายที่ใช้ได้ %d รายการ",
        ["Choose a glass."] = "เลือกแก้ว",
        [" One glass available."] = " มีแก้วให้เลือก 1 ใบ",
        [" %d glasses available."] = " มีแก้วให้เลือก %d ใบ",
        ["View status."] = "ดูสถานะ",
        ["Press E to interact with the target."] = "กด E เพื่อโต้ตอบกับเป้าหมาย",
        ["Press E or Enter to interact."] = "กด E หรือ Enter เพื่อโต้ตอบ",
        [". In reach."] = ". อยู่ในระยะ",
        ["Press Enter to continue."] = "กด Enter เพื่อดำเนินการต่อ",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access กด F1 เพื่อขอความช่วยเหลือ F2 อ่านการกระทำปัจจุบันซ้ำ T อ่านเทิร์นและคะแนน M เปิดสถานะหรือไพ่ในมือเมื่อใช้ได้ B อ่านเครื่องดื่ม C อ่านเหรียญ เมื่อสำรวจใช้ U และ I สลับวัตถุ P เริ่มหรือยกเลิกการนำทางอัตโนมัติ F5 หันหน้าไปยังเป้าหมาย กดซ้ายหรือขวาค้างเพื่อหมุนกล้อง ขึ้นและลงเพื่อเดิน E โต้ตอบกับเป้าหมายเรดาร์ที่อยู่ในระยะ ในเมนูใช้ลูกศรและ Enter ในการตั้งค่า Tab ไปแท็บถัดไป Shift Tab ย้อนกลับ ใช้ขึ้นลงเพื่อเลือกและ Escape เพื่อกลับ ใช้ซ้าย ขวา Page Up หรือ Page Down เพื่อปรับแถบเลื่อน Control Shift F6 อ่านจุดโฟกัสซ้ำ F7 และ F8 ทบทวนข้อความ F9 รีเฟรชการทบทวน F10 อ่านบทสนทนาล่าสุดซ้ำ F12 หยุดการอ่าน",
    },
    ["zh-TW"] = {
        ["Same as game"] = "跟隨游戲語言",
        ["Mod language"] = "模組語言",
        ["Subtitles"] = "字幕",
        ["Yes"] = "是",
        ["No"] = "否",
        ["Verbosity"] = "詳細程度",
        ["Detailed"] = "詳細",
        ["Short"] = "簡潔",
        ["Check for updates"] = "檢查更新",
        ["Check for updates on startup"] = "啟動時檢查更新",
        ["An update check is already in progress."] = "正在檢查更新。",
        ["Checking for updates."] = "正在檢查更新。",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s 已發布。立即更新嗎？游戲將重新啟動。",
        ["Downloading the update. The game will restart after verification."] = "正在下載更新。驗證完成后游戲將重新啟動。",
        ["Pukey Access %s is up to date."] = "Pukey Access %s 已是最新版本。",
        ["Could not check for updates."] = "無法檢查更新。",
        ["Could not open the update confirmation."] = "無法打開更新確認窗口。",
        ["What's new?"] = "更新內容是什么？",
        ["Back to update"] = "返回更新",
        ["No release notes available."] = "暫無更新說明。",
        ["Page %d of %d."] = "第 %d 頁，共 %d 頁。",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "更改會立即保存。字幕設置控制對話文字和螢幕閱讀器的朗讀。",
        ["Could not save mod preferences."] = "無法保存模組設置。",
        ["The updater is unavailable. Run the Pukey Access installer."] = "更新程式不可用。請運行 Pukey Access 安裝程式。",
        ["Could not start the updater."] = "無法啟動更新程式。",
        ["Master volume"] = "主音量",
        ["Music volume"] = "音樂音量",
        ["Sound effects volume"] = "音效音量",
        ["Voice volume"] = "語音音量",
        ["Field of view"] = "視野范圍",
        ["Movement speed"] = "移動速度",
        ["Streaming guidelines"] = "直播指南",
        ["Report an issue"] = "報告問題",
        ["Checked"] = "已選中",
        ["Unchecked"] = "未選中",
        ["Unavailable"] = "不可用",
        ["No readable text here."] = "此處沒有可讀文字。",
        ["End of text."] = "文字末尾。",
        ["Start of text."] = "文字開頭。",
        ["Unlabelled control"] = "未標記的控制項",
        ["%d of %d"] = "%d / %d",
        ["Tab %d of %d. %s"] = "分頁 %d / %d。%s",
        ["Skip. Press Enter to skip the opening."] = "跳過。按 Enter 跳過開場。",
        ["Press any key to start."] = "按任意鍵開始。",
        ["Press Escape to select Skip, then Enter to activate it."] = "按 Escape 選擇跳過，再按 Enter 確認。",
        ["Skip. Press Enter to activate."] = "跳過。按 Enter 確認。",
        [" of "] = " / ",
        [" to "] = " 到 ",
        ["Level"] = "等級",
        ["Experience"] = "經驗值",
        ["Mark %d card(s) with Enter, then choose Discard"] = "按 Enter 標記 %d 張牌，然后選擇棄牌",
        ["Menu"] = "菜單",
        ["Confirm"] = "確認",
        ["Select"] = "選擇",
        ["Interact"] = "互動",
        ["Move"] = "移動",
        ["Back"] = "返回",
        ["Bonus coins, "] = "額外金幣， ",
        ["Go back to cancel target selection"] = "返回以取消目標選擇",
        ["coin"] = "枚金幣",
        ["coins"] = "枚金幣",
        ["Coin balance unavailable."] = "金幣余額不可用。",
        ["Replace drinks"] = "更換酒水",
        [". Free"] = "。免費",
        [". Costs "] = "。價格： ",
        [". Balance of "] = "。余額： ",
        ["Help"] = "幫助",
        ["Play with these drinks"] = "使用這些酒水開始",
        ["Drink information"] = "酒水資訊",
        ["Round information"] = "回合資訊",
        ["Coin information"] = "金幣資訊",
        ["Level information"] = "等級資訊",
        ["Trick help"] = "技巧幫助",
        ["Femme's rule"] = "Femme 的規則",
        ["Soul trick"] = "靈魂技巧",
        ["View hand"] = "查看手牌",
        ["View status"] = "查看狀態",
        ["Previous page"] = "上一頁",
        ["Next page"] = "下一頁",
        ["Face-down card"] = "背面朝上的牌",
        [". Sealed"] = "。已封印",
        ["Marked for discard. Press Enter to unmark."] = "已標記為棄牌。按 Enter 取消標記。",
        ["Press Enter to mark this card for discard."] = "按 Enter 標記此牌為棄牌。",
        ["Cannot use now. The card is sealed."] = "現在無法使用。此牌已封印。",
        ["This card is not played manually."] = "此牌不能手動使用。",
        ["Cannot use now. Intoxication is too low."] = "現在無法使用。醉酒程度過低。",
        ["Cannot use now. A rule from Femme prevents it."] = "現在無法使用。Femme 的規則限制了使用。",
        ["Cannot use now. This type of trick is locked."] = "現在無法使用。此類技巧已鎖定。",
        ["Cannot use now. Not enough coins."] = "現在無法使用。金幣不足。",
        ["Cannot use now. No eligible glass for this card."] = "現在無法使用。沒有符合此牌要求的酒杯。",
        ["Cannot use now."] = "現在無法使用。",
        ["The game did not report availability."] = "游戲未提供可用狀態。",
        ["Requirements met. You can play it during the trick phase."] = "已滿足條件。可在技巧階段使用。",
        ["Wait for the current action to finish."] = "請等待當前動作結束。",
        ["You can use it now."] = "現在可以使用。",
        ["Focused card"] = "當前選中的牌",
        ["Required intoxication %d"] = "所需醉酒程度 %d",
        ["Focused card. Use screen text review to read its description."] = "當前選中的牌。使用文字瀏覽快捷鍵閱讀說明。",
        ["No drink selection has been shown this turn."] = "本回合尚未顯示酒水選擇。",
        ["View status or View hand is unavailable on this screen."] = "此畫面無法查看狀態或手牌。",
        ["Select the bathroom door on the radar and press E to open the passage."] = "在雷達上選擇浴室門，然后按 E 打開通道。",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "通往酒吧的門位于浴室入口之后。未找到開放的通道。",
        ["Auto-navigation stopped. Could not reach the target."] = "自動導航已停止。無法到達目標。",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "使用方向鍵選擇，Enter 確認。B 朗讀酒水，C 朗讀金幣。",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U 和 I 切換物體。P 啟動自動導航。F5 朝向目標。E 與范圍內目標互動。",
        [" Use left or right. Press Enter to confirm."] = " 使用左右方向鍵。按 Enter 確認。",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " 使用左右方向鍵并按 Enter 確認。B 朗讀酒水，C 朗讀金幣。M 在可用時查看狀態。",
        ["Bar entrance"] = "酒吧入口",
        ["Back room door"] = "后室門",
        ["Gramophone"] = "留聲機",
        ["Gramophone box"] = "留聲機盒",
        ["Stack of books"] = "一堆書",
        ["Wall mirror"] = "墻上的鏡子",
        ["Painting on the right"] = "右側的畫",
        ["Painting on the left"] = "左側的畫",
        ["Armor"] = "盔甲",
        ["Counter shelf"] = "吧臺置物架",
        ["Femme's wallet"] = "Femme 的錢包",
        ["Bathroom mirror"] = "浴室鏡子",
        ["Stool"] = "凳子",
        ["Bathroom door"] = "浴室門",
        ["Door to the bar"] = "通往酒吧的門",
        ["Point of interest 1"] = "興趣點 1",
        ["Point of interest 2"] = "興趣點 2",
        ["Special point of interest"] = "特殊興趣點",
        ["Bathroom painting"] = "浴室里的畫",
        ["Bar table"] = "酒吧桌子",
        ["Box"] = "盒子",
        ["Side of Femme's room"] = "Femme 房間的一側",
        ["Under Femme's table"] = "Femme 的桌子下方",
        ["Bathroom corner"] = "浴室角落",
        ["Chest"] = "箱柜",
        ["Femme's room door"] = "Femme 的房門",
        ["Femme's documents"] = "Femme 的檔案",
        ["Femme's chair"] = "Femme 的椅子",
        ["Femme's note"] = "Femme 的便條",
        ["Stool by the armor"] = "盔甲旁的凳子",
        ["Bar painting"] = "酒吧里的畫",
        ["Painting in Femme's room"] = "Femme 房間里的畫",
        ["Painting by the bathroom door"] = "浴室門旁的畫",
        ["Drinks shown for this turn."] = "本回合顯示的酒水。",
        ["1 serving"] = "1 份",
        ["%d servings"] = "%d 份",
        [", strength %d."] = "，酒精濃度 %d。",
        ["Choose the drinks for the roulette."] = "選擇輪盤中的酒水。",
        ["Choose an option."] = "選擇一個選項。",
        ["Instructions."] = "說明。",
        ["Your hand."] = "你的手牌。",
        ["Showdown status."] = "對決狀態。",
        ["Choose %d card(s) to discard."] = "選擇 %d 張牌棄掉。",
        ["Choose a trick or action."] = "選擇技巧或動作。",
        ["Choose a trick."] = "選擇技巧。",
        ["Glass %d of %d"] = "酒杯 %d / %d",
        ["left"] = "左側",
        ["center"] = "中間",
        ["right"] = "右側",
        ["Left glass"] = "左側酒杯",
        ["Center glass"] = "中間酒杯",
        ["Right glass"] = "右側酒杯",
        ["Target %d of %d. "] = "目標 %d / %d。 ",
        [". Hidden strength."] = "。酒精濃度隱藏。",
        [". Strength "] = "。酒精濃度 ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "你的醉酒程度：%d / %d。Femme：%d / %d。",
        ["plus"] = "增加",
        ["minus"] = "減少",
        ["Your intoxication"] = "你的醉酒程度",
        ["Femme's intoxication"] = "Femme 的醉酒程度",
        ["Your intoxication limit"] = "你的醉酒上限",
        ["Femme's intoxication limit"] = "Femme 的醉酒上限",
        ["No showdown scoreboard on this screen."] = "此畫面沒有對決計分板。",
        ["Turn %d. "] = "第 %d 回合。 ",
        ["Interactive object %d"] = "互動物體 %d",
        ["behind"] = "后方",
        ["ahead"] = "前方",
        [", behind"] = "，后方",
        ["meter"] = "米",
        ["meters"] = "米",
        [" Object %d of %d."] = " 物體 %d / %d。",
        ["No nearby interactive objects."] = "附近沒有互動物體。",
        ["Looking toward "] = "當前朝向： ",
        ["Nearby object: "] = "附近物體： ",
        [". In reach. Press E."] = "。已到范圍內。按 E。",
        ["Looking for another passage."] = "正在尋找其他通道。",
        ["The bathroom passage is closed."] = "浴室通道已關閉。",
        ["Auto-navigation cancelled."] = "自動導航已取消。",
        ["Select a target with U or I."] = "使用 U 或 I 選擇目標。",
        ["Walking toward "] = "正在走向 ",
        ["Heading to the bathroom entrance."] = "正在前往浴室入口。",
        ["No passage to the target was found."] = "未找到通往目標的通道。",
        [" and %d more"] = " 以及另外 %d 個",
        ["Objects on the radar. "] = "雷達上的物體。 ",
        ["Radar. "] = "雷達。 ",
        ["Use the arrows to review the hand."] = "使用方向鍵瀏覽手牌。",
        ["Choose a glass as the card's target."] = "選擇酒杯作為此牌的目標。",
        [" One valid target."] = " 一個有效目標。",
        [" %d valid targets."] = " %d 個有效目標。",
        ["Choose a glass."] = "選擇一個酒杯。",
        [" One glass available."] = " 一個可用酒杯。",
        [" %d glasses available."] = " %d 個可用酒杯。",
        ["View status."] = "查看狀態。",
        ["Press E to interact with the target."] = "按 E 與目標互動。",
        ["Press E or Enter to interact."] = "按 E 或 Enter 互動。",
        [". In reach."] = "。已到范圍內。",
        ["Press Enter to continue."] = "按 Enter 繼續。",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access。F1 幫助，F2 重復當前動作。T 朗讀回合和比分。M 在可用時打開狀態或手牌。B 朗讀酒水，C 朗讀金幣。探索中 U 和 I 切換互動物體，P 啟動或取消自動導航，F5 朝向目標。按住左或右方向鍵轉動視角，上下方向鍵移動。E 優先與范圍內的雷達目標互動。菜單中用方向鍵選擇，Enter 確認。設置中 Tab 切換下一分頁，Shift Tab 切換上一頁。上下方向鍵選擇，Escape 返回。滑塊使用左右方向鍵或 Page Up、Page Down 調節。Control Shift F6 重復焦點。F7 和 F8 瀏覽文字，F9 刷新。F10 重復最后一句對話，F12 停止朗讀。",
    },
    ["es-419"] = {
        ["Same as game"] = "Igual que el juego",
        ["Mod language"] = "Idioma del mod",
        ["Subtitles"] = "Subtítulos",
        ["Yes"] = "Sí",
        ["No"] = "No",
        ["Verbosity"] = "Verbosidad",
        ["Detailed"] = "Detallado",
        ["Short"] = "Breve",
        ["Check for updates"] = "Buscar actualizaciones",
        ["Check for updates on startup"] = "Buscar actualizaciones al iniciar",
        ["An update check is already in progress."] = "Ya se están buscando actualizaciones.",
        ["Checking for updates."] = "Buscando actualizaciones.",
        ["Pukey Access %s is available. Update now? The game will restart."] = "Pukey Access %s está disponible. ¿Actualizar ahora? El juego se reiniciará.",
        ["Downloading the update. The game will restart after verification."] = "Descargando la actualización. El juego se reiniciará tras verificarla.",
        ["Pukey Access %s is up to date."] = "Pukey Access %s está actualizado.",
        ["Could not check for updates."] = "No se pudo buscar actualizaciones.",
        ["Could not open the update confirmation."] = "No se pudo abrir la confirmación de actualización.",
        ["What's new?"] = "¿Qué hay de nuevo?",
        ["Back to update"] = "Volver a la actualización",
        ["No release notes available."] = "No hay notas de la versión disponibles.",
        ["Page %d of %d."] = "Página %d de %d.",
        ["Changes are saved immediately. Subtitles control dialogue text and screen reader speech."] = "Los cambios se guardan inmediatamente. Los subtítulos controlan el texto de los diálogos y su lectura por el lector de pantalla.",
        ["Could not save mod preferences."] = "No se pudieron guardar las preferencias del mod.",
        ["The updater is unavailable. Run the Pukey Access installer."] = "El actualizador no está disponible. Ejecuta el instalador de Pukey Access.",
        ["Could not start the updater."] = "No se pudo iniciar el actualizador.",
        ["Master volume"] = "Volumen general",
        ["Music volume"] = "Volumen de la música",
        ["Sound effects volume"] = "Volumen de efectos de sonido",
        ["Voice volume"] = "Volumen de las voces",
        ["Field of view"] = "Campo de visión",
        ["Movement speed"] = "Velocidad de movimiento",
        ["Streaming guidelines"] = "Normas de transmisión",
        ["Report an issue"] = "Informar de un problema",
        ["Checked"] = "Marcado",
        ["Unchecked"] = "Desmarcado",
        ["Unavailable"] = "No disponible",
        ["No readable text here."] = "No hay texto legible aquí.",
        ["End of text."] = "Fin del texto.",
        ["Start of text."] = "Inicio del texto.",
        ["Unlabelled control"] = "Control sin etiqueta",
        ["%d of %d"] = "%d de %d",
        ["Tab %d of %d. %s"] = "Pestaña %d de %d. %s",
        ["Skip. Press Enter to skip the opening."] = "Omitir. Presiona Enter para saltar la introducción.",
        ["Press any key to start."] = "Presiona cualquier tecla para empezar.",
        ["Press Escape to select Skip, then Enter to activate it."] = "Presiona Escape para seleccionar Omitir y luego Enter para activarlo.",
        ["Skip. Press Enter to activate."] = "Omitir. Presiona Enter para activar.",
        [" of "] = " de ",
        [" to "] = " a ",
        ["Level"] = "Nivel",
        ["Experience"] = "Experiencia",
        ["Mark %d card(s) with Enter, then choose Discard"] = "Marca %d carta(s) con Enter y elige Descartar",
        ["Menu"] = "Menú",
        ["Confirm"] = "Confirmar",
        ["Select"] = "Seleccionar",
        ["Interact"] = "Interactuar",
        ["Move"] = "Mover",
        ["Back"] = "Volver",
        ["Bonus coins, "] = "Monedas de bonificación, ",
        ["Go back to cancel target selection"] = "Vuelve atrás para cancelar la selección de objetivo",
        ["coin"] = "moneda",
        ["coins"] = "monedas",
        ["Coin balance unavailable."] = "Saldo de monedas no disponible.",
        ["Replace drinks"] = "Cambiar bebidas",
        [". Free"] = ". Gratis",
        [". Costs "] = ". Cuesta ",
        [". Balance of "] = ". Saldo de ",
        ["Help"] = "Ayuda",
        ["Play with these drinks"] = "Jugar con estas bebidas",
        ["Drink information"] = "Información sobre bebidas",
        ["Round information"] = "Información sobre la ronda",
        ["Coin information"] = "Información sobre monedas",
        ["Level information"] = "Información sobre el nivel",
        ["Trick help"] = "Ayuda sobre trucos",
        ["Femme's rule"] = "Regla de Femme",
        ["Soul trick"] = "Truco del alma",
        ["View hand"] = "Ver mano",
        ["View status"] = "Ver estado",
        ["Previous page"] = "Página anterior",
        ["Next page"] = "Página siguiente",
        ["Face-down card"] = "Carta boca abajo",
        [". Sealed"] = ". Sellada",
        ["Marked for discard. Press Enter to unmark."] = "Marcada para descartar. Presiona Enter para desmarcar.",
        ["Press Enter to mark this card for discard."] = "Presiona Enter para marcar esta carta para descartar.",
        ["Cannot use now. The card is sealed."] = "No se puede usar ahora. La carta está sellada.",
        ["This card is not played manually."] = "Esta carta no se juega manualmente.",
        ["Cannot use now. Intoxication is too low."] = "No se puede usar ahora. Embriaguez insuficiente.",
        ["Cannot use now. A rule from Femme prevents it."] = "No se puede usar ahora. Una regla de Femme lo impide.",
        ["Cannot use now. This type of trick is locked."] = "No se puede usar ahora. Este tipo de truco está bloqueado.",
        ["Cannot use now. Not enough coins."] = "No se puede usar ahora. Monedas insuficientes.",
        ["Cannot use now. No eligible glass for this card."] = "No se puede usar ahora. No hay un vaso válido para esta carta.",
        ["Cannot use now."] = "No se puede usar ahora.",
        ["The game did not report availability."] = "El juego no ha indicado la disponibilidad.",
        ["Requirements met. You can play it during the trick phase."] = "Cumple los requisitos. Puedes jugarla durante la fase de trucos.",
        ["Wait for the current action to finish."] = "Espera a que termine la acción actual.",
        ["You can use it now."] = "Puedes usarla ahora.",
        ["Focused card"] = "Carta enfocada",
        ["Required intoxication %d"] = "Embriaguez necesaria %d",
        ["Focused card. Use screen text review to read its description."] = "Carta enfocada. Usa la revisión de texto para leer la descripción.",
        ["No drink selection has been shown this turn."] = "Aún no se han mostrado las bebidas de este turno.",
        ["View status or View hand is unavailable on this screen."] = "Ver estado o Ver mano no está disponible en esta pantalla.",
        ["Select the bathroom door on the radar and press E to open the passage."] = "Selecciona la puerta del baño en el radar y presiona E para abrir el paso.",
        ["The door to the bar is beyond the bathroom entrance. No open passage was found."] = "La puerta al bar está más allá de la entrada del baño. No se encontró un paso abierto.",
        ["Auto-navigation stopped. Could not reach the target."] = "Navegación automática detenida. No se pudo alcanzar el objetivo.",
        ["Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins."] = "Usa las flechas para elegir e Enter para confirmar. B lee las bebidas. C lee tus monedas.",
        ["U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach."] = "U e I alternan entre objetos. P inicia la navegación automática. F5 mira al objetivo. E interactúa al alcance.",
        [" Use left or right. Press Enter to confirm."] = " Usa izquierda o derecha. Presiona Enter para confirmar.",
        [" Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available."] = " Usa izquierda o derecha. Presiona Enter para confirmar. B lee las bebidas. C lee tus monedas. M abre Ver estado cuando está disponible.",
        ["Bar entrance"] = "Entrada del bar",
        ["Back room door"] = "Puerta de la trastienda",
        ["Gramophone"] = "Gramófono",
        ["Gramophone box"] = "Caja del gramófono",
        ["Stack of books"] = "Pila de libros",
        ["Wall mirror"] = "Espejo de la pared",
        ["Painting on the right"] = "Cuadro de la derecha",
        ["Painting on the left"] = "Cuadro de la izquierda",
        ["Armor"] = "Armadura",
        ["Counter shelf"] = "Estante del mostrador",
        ["Femme's wallet"] = "Cartera de Femme",
        ["Bathroom mirror"] = "Espejo del baño",
        ["Stool"] = "Taburete",
        ["Bathroom door"] = "Puerta del baño",
        ["Door to the bar"] = "Puerta al bar",
        ["Point of interest 1"] = "Punto de interés 1",
        ["Point of interest 2"] = "Punto de interés 2",
        ["Special point of interest"] = "Punto de interés especial",
        ["Bathroom painting"] = "Cuadro del baño",
        ["Bar table"] = "Mesa del bar",
        ["Box"] = "Caja",
        ["Side of Femme's room"] = "Lateral de la habitación de Femme",
        ["Under Femme's table"] = "Debajo de la mesa de Femme",
        ["Bathroom corner"] = "Rincón del baño",
        ["Chest"] = "Cofre",
        ["Femme's room door"] = "Puerta de la habitación de Femme",
        ["Femme's documents"] = "Documentos de Femme",
        ["Femme's chair"] = "Silla de Femme",
        ["Femme's note"] = "Nota de Femme",
        ["Stool by the armor"] = "Taburete junto a la armadura",
        ["Bar painting"] = "Cuadro del bar",
        ["Painting in Femme's room"] = "Cuadro en la habitación de Femme",
        ["Painting by the bathroom door"] = "Cuadro junto a la puerta del baño",
        ["Drinks shown for this turn."] = "Bebidas mostradas en este turno.",
        ["1 serving"] = "1 dosis",
        ["%d servings"] = "%d dosis",
        [", strength %d."] = ", graduación %d.",
        ["Choose the drinks for the roulette."] = "Elige las bebidas para la ruleta.",
        ["Choose an option."] = "Elige una opción.",
        ["Instructions."] = "Instrucciones.",
        ["Your hand."] = "Tu mano.",
        ["Showdown status."] = "Estado del duelo.",
        ["Choose %d card(s) to discard."] = "Elige %d carta(s) para descartar.",
        ["Choose a trick or action."] = "Elige un truco o una acción.",
        ["Choose a trick."] = "Elige un truco.",
        ["Glass %d of %d"] = "Vaso %d de %d",
        ["left"] = "izquierda",
        ["center"] = "centro",
        ["right"] = "derecha",
        ["Left glass"] = "Vaso de la izquierda",
        ["Center glass"] = "Vaso del centro",
        ["Right glass"] = "Vaso de la derecha",
        ["Target %d of %d. "] = "Objetivo %d de %d. ",
        [". Hidden strength."] = ". Graduación oculta.",
        [". Strength "] = ". Graduación ",
        ["Your intoxication: %d of %d. Femme: %d of %d."] = "Tu embriaguez: %d de %d. Femme: %d de %d.",
        ["plus"] = "más",
        ["minus"] = "menos",
        ["Your intoxication"] = "Tu embriaguez",
        ["Femme's intoxication"] = "Embriaguez de Femme",
        ["Your intoxication limit"] = "Tu límite de embriaguez",
        ["Femme's intoxication limit"] = "Límite de embriaguez de Femme",
        ["No showdown scoreboard on this screen."] = "No hay marcador del duelo en esta pantalla.",
        ["Turn %d. "] = "Turno %d. ",
        ["Interactive object %d"] = "Objeto interactivo %d",
        ["behind"] = "detrás",
        ["ahead"] = "delante",
        [", behind"] = ", detrás",
        ["meter"] = "metro",
        ["meters"] = "metros",
        [" Object %d of %d."] = " Objeto %d de %d.",
        ["No nearby interactive objects."] = "No hay objetos interactivos cerca.",
        ["Looking toward "] = "Mirando hacia ",
        ["Nearby object: "] = "Objeto cercano: ",
        [". In reach. Press E."] = ". Al alcance. Presiona E.",
        ["Looking for another passage."] = "Buscando otro paso.",
        ["The bathroom passage is closed."] = "El paso al baño está cerrado.",
        ["Auto-navigation cancelled."] = "Navegación automática cancelada.",
        ["Select a target with U or I."] = "Selecciona un objetivo con U o I.",
        ["Walking toward "] = "Caminando hacia ",
        ["Heading to the bathroom entrance."] = "Yendo a la entrada del baño.",
        ["No passage to the target was found."] = "No se encontró un paso hacia el objetivo.",
        [" and %d more"] = " y %d más",
        ["Objects on the radar. "] = "Objetos en el radar. ",
        ["Radar. "] = "Radar. ",
        ["Use the arrows to review the hand."] = "Usa las flechas para revisar la mano.",
        ["Choose a glass as the card's target."] = "Elige un vaso como objetivo de la carta.",
        [" One valid target."] = " Un objetivo válido.",
        [" %d valid targets."] = " %d objetivos válidos.",
        ["Choose a glass."] = "Elige un vaso.",
        [" One glass available."] = " Un vaso disponible.",
        [" %d glasses available."] = " %d vasos disponibles.",
        ["View status."] = "Ver estado.",
        ["Press E to interact with the target."] = "Presiona E para interactuar con el objetivo.",
        ["Press E or Enter to interact."] = "Presiona E o Enter para interactuar.",
        [". In reach."] = ". Al alcance.",
        ["Press Enter to continue."] = "Presiona Enter para continuar.",
        ["Pukey Access. F1 for help. F2 repeats the current action. T reads the turn and the scoreboard. M opens status or hand when available. B reads the drinks shown this turn. C reads your coins. While exploring, U and I cycle through interactive objects in the area. P starts or cancels auto-navigation to the target. F5 faces the target. Hold Left or Right to turn the camera. Up and Down walk. E prioritizes the radar target when it is in reach. In menus, use the arrows to choose and Enter to confirm. In Settings, Tab moves to the next tab, Shift Tab to the previous tab, Up and Down move between options, and Escape goes back. On a slider, Left and Right or Page Up and Page Down adjust the value. Control Shift F6 repeats focus. F7 and F8 review text. F9 starts text review. F10 repeats the last dialogue. F12 stops speech."] = "Pukey Access. F1 para ayuda. F2 repite la acción actual. T lee el turno y el marcador. M abre el estado o la mano cuando está disponible. B lee las bebidas del turno. C lee tus monedas. Durante la exploración, U e I alternan entre objetos interactivos. P inicia o cancela la navegación automática. F5 mira al objetivo. Mantén izquierda o derecha para girar la cámara. Arriba y abajo permiten caminar. E da prioridad al objetivo del radar si está al alcance. En los menús, usa las flechas para elegir e Enter para confirmar. En Configuración, Tab avanza de pestaña y Shift Tab retrocede. Arriba y abajo recorren las opciones y Escape vuelve atrás. En un deslizador, usa izquierda y derecha o Page Up y Page Down para ajustar el valor. Control Shift F6 repite el foco. F7 y F8 revisan el texto. F9 inicia la revisión. F10 repite el último diálogo. F12 detiene la lectura.",
    },
}
local localizedHelp = {
    es = "Pukey Access. F1 para ayuda. F2 repite la acción actual. T lee el turno y el marcador. M abre el estado o la mano cuando está disponible. B lee las bebidas del turno. C lee tus monedas. Durante la exploración, U e I alternan entre objetos interactivos. P inicia o cancela la navegación automática. F5 mira al objetivo. Mantén izquierda o derecha para girar la cámara. Arriba y abajo permiten caminar. E da prioridad al objetivo del radar si está al alcance. En los menús, usa las flechas para elegir e Intro para confirmar. En Configuración, Tab avanza de pestaña y Mayús Tab retrocede. Arriba y abajo recorren las opciones y Escape vuelve atrás. En un deslizador, usa izquierda y derecha o Re Pág y Av Pág para ajustar el valor. Control Mayús F6 repite el foco. F7 y F8 revisan el texto. F9 inicia la revisión. F10 repite el último diálogo. F12 detiene la lectura.",
    fr = "Pukey Access. F1 pour l'aide. F2 répète l'action actuelle. T lit le tour et le score. M ouvre le statut ou la main si disponible. B lit les boissons du tour. C lit vos pièces. En exploration, U et I parcourent les objets interactifs. P lance ou annule la navigation automatique. F5 oriente vers la cible. Maintenez gauche ou droite pour tourner la caméra. Haut et bas permettent de marcher. E donne la priorité à la cible du radar si elle est à portée. Dans les menus, utilisez les flèches pour choisir et Entrée pour confirmer. Dans les paramètres, Tab passe à l'onglet suivant et Maj Tab au précédent. Haut et bas parcourent les options et Échap revient en arrière. Sur un curseur, gauche et droite ou Page précédente et Page suivante règlent la valeur. Contrôle Maj F6 répète le focus. F7 et F8 parcourent le texte. F9 démarre la revue. F10 répète le dernier dialogue. F12 arrête la lecture.",
    tr = "Pukey Access. Yardım için F1. F2 mevcut eylemi tekrarlar. T turu ve puan tablosunu okur. M mevcutsa durumu veya eli açar. B turun içeceklerini okur. C jetonlarınızı okur. Keşifte U ve I etkileşimli nesneler arasında geçiş yapar. P hedefe otomatik gezinmeyi başlatır veya iptal eder. F5 hedefe döner. Kamerayı çevirmek için sol veya sağ ok tuşunu basılı tutun. Yukarı ve aşağı okları yürütür. E erişim mesafesindeki radar hedefine öncelik verir. Menülerde seçim için okları, onay için Enter'ı kullanın. Ayarlarda Tab sonraki sekmeye, Shift Tab önceki sekmeye geçer. Yukarı ve aşağı seçenekler arasında ilerler, Escape geri döner. Kaydırıcıda değeri ayarlamak için sol ve sağ okları veya Page Up ve Page Down tuşlarını kullanın. Control Shift F6 odağı tekrarlar. F7 ve F8 metni inceler. F9 incelemeyi başlatır. F10 son diyaloğu tekrarlar. F12 konuşmayı durdurur.",
}
local function phrase(pt, en)
    if languageCode == "pt" then return pt end
    local locale = extendedTranslations[languageCode]
    if locale and locale[en] then return locale[en] end
    local entry = translations[en]
    return entry and entry[translationIndex[languageCode == "es-419" and "es" or languageCode]] or en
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
    local culture = language:lower():gsub("_", "-")
    local gameLanguage = culture:match("^[a-z]+")
    if preference == "game" then
        if gameLanguage == "zh" then
            local traditional = culture:find("hant", 1, true) or culture:find("-tw", 1, true)
                or culture:find("-hk", 1, true) or culture:find("-mo", 1, true)
            languageCode = traditional and "zh-TW" or "zh-CN"
        elseif gameLanguage == "es" then
            languageCode = (culture == "es" or culture == "es-es") and "es" or "es-419"
        elseif gameLanguage == "pt" or gameLanguage == "en" or translationIndex[gameLanguage] or extendedTranslations[gameLanguage] then
            languageCode = gameLanguage
        else
            languageCode = language == "" and "pt" or "en"
        end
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
    if english then labels.help = labels.help:gsub("Tab changes tabs", "Tab moves to the next tab, Shift Tab to the previous tab") end
    for key, value in pairs(labels) do
        if english then labels[key] = phrase(value, value) end
    end
    labels.help = localizedHelp[languageCode] or labels.help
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
    phrase = function(pt, en)
        local message = phrase(pt, en)
        if modSettings and type(en) == "string" and (en:find("Press E", 1, true) or en:find(" U or I", 1, true)
            or en:find("U and I", 1, true) or en:find("B reads", 1, true) or en:find("press E", 1, true)) then
            message = modSettings.keyHints(message)
        end
        return message
    end,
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
    captureStarted = function()
        if call(navigation, "AllowsReturnInput") == true then
            call(navigation, "SetAllowReturnInput", false)
            returnGuard = navigation
        end
    end,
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
    if (not activeSettings(menu) and not modSettings.isCapturing()) or call(navigation, "GetCurrentInputType") == 3 then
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
    modSettings.announcePending()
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

local actions = {}
actions.focus = function()
    local action = gameplay.repeatAction(currentMenu())
    if focusText then send("review", focusText)
    elseif action ~= "" then send("review", action)
    else reviewStep(1, true) end
end
actions.reviewPrevious = function() reviewStep(-1, false) end
actions.reviewNext = function() reviewStep(1, false) end
actions.reviewRefresh = function() reviewStep(1, true) end
actions.dialogue = function() send("review", lastHelp or approachMessage or lastDialogue or labels.noText) end
actions.help = function()
    local menu = currentMenu()
    local control = field(menu, "CurrentComponent")
    if not visible(control) then control = focusedIn(menu, { count = 180 }, 0) end
    local action = gameplay.actionHelp(menu, control)
    if action and lastHelp then action = action .. " " .. lastHelp end
    if not valid(menu) and findSkip("BCS_ComicEventWidget") then action = skipHelp(false) end
    if not valid(menu) and findSkip("BCS_BootNoticeWidget") then action = skipHelp(true) end
    local help = action or lastHelp or labels.help
    if modSettings.hasRemappedControls() then
        if not action and not lastHelp then
            help = modSettings.navigationHelp()
        end
        help = help .. ". " .. modSettings.shortcutsHelp()
    end
    send("review", help)
end
actions["repeat"] = function()
    local menu = currentMenu()
    local action = gameplay.repeatAction(menu)
    local context = isHelpDialog(menu) and "" or modalText(menu)
    if context ~= "" then action = action == "" and context or action .. " " .. context end
    if focusText then action = action == "" and focusText or action .. " " .. focusText end
    send("review", action ~= "" and action or labels.noText)
end
actions.status = function() send("review", gameplay.readStatus()) end
actions.hand = function() gameplay.openStatus(currentMenu()) end
actions.drinks = function() send("review", gameplay.readDrinks(currentMenu())) end
actions.coins = function() send("review", gameplay.readCoins()) end
actions.face = function() gameplay.focusNearby(currentMenu()) end
actions.previous = function() gameplay.chooseNearby(currentMenu(), -1) end
actions.next = function() gameplay.chooseNearby(currentMenu(), 1) end
actions.navigate = function() gameplay.toggleNavigation(currentMenu(), dialogue) end
actions.left = function() gameplay.turnInExploration(currentMenu(), -1) end
actions.right = function() gameplay.turnInExploration(currentMenu(), 1) end
actions.interact = function() gameplay.interactNearby(currentMenu(), dialogue, true) end
actions.stop = function() send("stop") end
actions.nextTab = function() nextSettingsTab(1) end
actions.previousTab = function() nextSettingsTab(-1) end
actions.sliderUp = function() adjustSetting(currentMenu(), 1) end
actions.sliderDown = function() adjustSetting(currentMenu(), -1) end

local function dispatchShortcut(shortcut)
    if modSettings.captureKey(shortcut) then return end
    local bindings, controls = modSettings.bindings()
    for _, control in ipairs(controls) do
        local id = control[1]
        if bindings[id] == shortcut then
            if not modSettings.isControlList() or id == "stop" or id == "focus" or id == "help"
                or id == "reviewPrevious" or id == "reviewNext" or id == "reviewRefresh" then actions[id]() end
            return
        end
    end
end

-- UE4SS registers keyboard callbacks once. Their dispatch uses the current saved mapping,
-- so rebinding a key immediately replaces its old action without duplicate callbacks.
do
    local _, _, keyValues, keyOrder, modifiers, allowed = modSettings.bindings()
    for _, modifier in ipairs(modifiers) do
        for _, key in ipairs(keyOrder) do
            local shortcut = modifier[1] .. key
            if allowed[shortcut] then bind(keyValues[key], function() dispatchShortcut(shortcut) end, modifier[2]) end
        end
    end
end

bind(Key.RETURN, function()
    if modSettings.isCapturing() then return end
    local menu = currentMenu()
    if not confirmFocusedSkip(menu) and not modSettings.confirm(menu) then gameplay.interactNearby(menu, dialogue, false) end
end, {})
bind(Key.LEFT_ARROW, function()
    if modSettings.captureKey("Left") then return end
    disarmStorySkip()
    moveInSettings(-1)
    gameplay.turnInExploration(currentMenu(), -1, true)
end, {})
bind(Key.RIGHT_ARROW, function()
    if modSettings.captureKey("Right") then return end
    disarmStorySkip()
    moveInSettings(1)
    gameplay.turnInExploration(currentMenu(), 1, true)
end, {})
bind(Key.UP_ARROW, function() if not modSettings.captureKey("Up") then disarmStorySkip() end end, {})
bind(Key.DOWN_ARROW, function() if not modSettings.captureKey("Down") then disarmStorySkip() end end, {})
bind(Key.ESCAPE, function()
    local menu = currentMenu()
    if modSettings.cancel(menu) then return end
    local settings = activeSettings(menu)
    if settings and returnGuard then call(settings, "RequestClose") end
    selectStorySkip(menu)
end, {})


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
