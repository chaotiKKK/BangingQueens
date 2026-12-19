# Unabhängiger Read-only-Review der Handelsoberfläche

Geprüft: `MaterialTradePanel.gd`, Einbettung in `ProvinceInspector.gd`, `MaterialTradeUiTest.gd` und die verwendeten Main-/ModernInterface-Helfer. Keine UI-Änderung, kein Renderer oder Gerätezugriff in diesem Review.

## Funktions- und Zustandsgrenzen

Kein belegter Blocker der Handelsabsichten gefunden. `_activate` prüft sichtbaren/geöffneten Kontext, aktuelle Main- und Inspector-Auswahl, Game-/Spieler-Kontext, Generation und Busy-/LAN-Pending-Sperre. Danach wird die vollständige aktuelle Options-/Preis-/Parteibasis erneut abgefragt. Eine Veränderung rebuildet die Zeilen und invalidiert die alte Generation vor Dispatch. Akzeptieren/Beenden referenzieren die echte monotone Vertrags-ID.

Der Eigentümerwechseltest bereitet ausdrücklich ein weiterhin gültiges und finanzierbares Angebot für die neue Gegenpartei vor. Dass der alte Callback dennoch nicht dispatcht, wird damit nicht bloß durch nachträglich ungültige Finanzierung verdeckt. Gleiches gilt für leeres Lager, andere/entfernte/leere Auswahl und ersetzten Vertrag. Die Beobachterklasse führt die echten Game-Methoden weiter aus; Snapshot und tatsächliche Transaktionen werden zusätzlich zur Aufrufanzahl geprüft.

Es existiert nur ein Panel. Es wird für eigenes Land in Ausbau und für fremdes Land in Diplomatie eingebettet; leere Fernoptionen verschwinden. Fremde Bau- und Forschungsverwaltung wird dadurch nicht aktiviert. Wiederholte unveränderte Refreshes erzeugen keine neuen registrierten Touchziele. Unterschiedliche Theme-/Text-/Touchkontexte nehmen am Viewkey teil.

## Konkreter P2-Fund: neue Buttons in hellen Themes

`MaterialTradePanel._button` ruft zuerst `main._button` und danach `ModernInterface._style_tool` auf. Der zweite Helfer überschreibt `font_color` ungefiltert mit `TEXT` (`#edf3f5`), während die neu erzeugten Flächen in Theme2/4/5 hell sind. Beim Themewechsel werden zunächst alte Controls recolort, anschließend erzeugt das Panel wegen des geänderten `appearance`-Viewkeys neue, erneut hell beschriftete Aktionsbuttons. Neue Labels sind über `main._label/readable` korrekt behandelt.

Die bestehende UI-Suite verwendet nur Appearance3 und deckt diesen Fall nicht ab. Dem Root-Agenten wurde ein gezielter RED empfohlen: Theme2/4/5 einstellen, echtes gültiges Angebot refreshen, neu erzeugte Buttonfarben gegen `ModernInterface.readable(TEXT)` prüfen. Minimale Korrektur im Panel nach dem Toolstyling oder im owning Helfer. Dieser Review verändert die Quellen nicht; eine spätere Root-Korrektur muss durch einen neuen Beleg bestätigt werden.

## Abnahmegrenze

`MaterialTradeUiTest.tap` ruft nach Sichtbarkeits-/Scrollprüfung `button.pressed.emit()` auf. Die93 belegten Prüfungen zeigen damit reales Game-/Kernel-Routing sowie Layout-/Scroll-/Zielgrößenregeln, aber keine tatsächliche koordinatenbasierte Maus-/Touch-Trefferprüfung. Vor einer entsprechenden Aussage sollte der Root-Renderer mindestens Angebot, Gegenannahme und Beenden über echte InputEvents prüfen. Physisches Android/WLAN bleibt hiervon unabhängig offen.
