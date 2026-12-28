// Bakimevi Vardiya - Google Apps Script Web App API (v3.2.0)
// Kurulum:
// 1) Google E-Tablonuzda Uzantilar -> Apps Script menusunu acin ve bu kodu yapistirin.
// 2) Proje Ayarlari -> Komut Dosyasi Ozellikleri (Script Properties) kismindan
//    "ACCESS_KEY" anahtarina kendi gizli sifrenizi girin (ornek: "Bakimevi2026!").
//    (Isterseniz asagidaki DEFAULT_ACCESS_KEY degerini de degistirebilirsiniz.)
// 3) Dagitim -> Yeni dagitim -> Web uygulamasi (Erisim: Herkes) secip yayinlayin.
// 4) Uygulama ayarlarindaki Apps Script URL alanina Web App adresinin sonuna
//    ?key=GIZLI_ANAHTARINIZ ekleyerek yapistirin.

var DEFAULT_ACCESS_KEY = "DEGISTIRIN_GIZLI_ANAHTAR";

function doGet(e) {
  var props = PropertiesService.getScriptProperties();
  var expectedKey = (props.getProperty("ACCESS_KEY") || DEFAULT_ACCESS_KEY || "").trim();
  var providedKey = (e && e.parameter && e.parameter.key) ? String(e.parameter.key).trim() : "";

  if (!expectedKey || expectedKey === "DEGISTIRIN_GIZLI_ANAHTAR" || providedKey !== expectedKey) {
    return ContentService
      .createTextOutput(JSON.stringify({
        ok: false,
        error: "Yetkisiz erisim: Gecerli bir ?key= erisim anahtari gerekli."
      }))
      .setMimeType(ContentService.MimeType.JSON);
  }

  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sheets = ss.getSheets();
  var payload = {
    ok: true,
    updatedAt: new Date().toISOString(),
    sheets: {}
  };

  for (var i = 0; i < sheets.length; i++) {
    var sh = sheets[i];
    var name = sh.getName();
    var values = sh.getDataRange().getDisplayValues();
    payload.sheets[name] = values;
  }

  return ContentService
    .createTextOutput(JSON.stringify(payload))
    .setMimeType(ContentService.MimeType.JSON);
}
