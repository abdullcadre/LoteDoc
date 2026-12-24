B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'PC only: asks GitHub which is the latest published version. Only runs when the About section opens, and sends nothing about the user.
Sub Class_Globals
	Private native As JavaObject
	Private mTarget As Object
	'"" (not asked yet), checking, current, new, none (nothing published yet) or failed
	Public State As String
	Public Latest As String
End Sub

'Target receives Update_Changed("") when the answer arrives.
Public Sub Initialize (Target As Object)
	mTarget = Target
	native = Me
End Sub

'An answer is good until the app closes; after a failure it asks again.
Public Sub Check
	If State = "checking" Or State = "current" Or State = "new" Then Return
	State = "checking"
	native.RunMethod("check", Array(Theme.RELEASES_PAGE))
End Sub

'Address: page that GitHub answers with, such as .../releases/tag/v1.0.0
Private Sub Version_Found (Address As String)
	If Address.Contains("/releases/tag/") Then
		Latest = Address.SubString(Address.LastIndexOf("/") + 1)
		If Latest.ToLowerCase.StartsWith("v") Then Latest = Latest.SubString(1)
		State = "current"
		If native.RunMethod("isNewer", Array(Latest, Theme.APP_VERSION)) = True Then State = "new"
	Else If Address.EndsWith("/releases") Then
		State = "none"
	Else
		State = "failed"
	End If
	CallSub2(mTarget, "Update_Changed", "")
End Sub

#If Java
//The page of the latest version redirects to the page of its tag, so there is nothing to download or read.
public void check(final String page) {
	Thread t = new Thread(() -> {
		String found = "";
		try {
			System.setProperty("java.net.useSystemProxies", "true");
			java.net.HttpURLConnection c = (java.net.HttpURLConnection) new java.net.URL(page).openConnection();
			c.setInstanceFollowRedirects(false);
			c.setConnectTimeout(8000);
			c.setReadTimeout(8000);
			c.setRequestMethod("HEAD");
			c.setRequestProperty("User-Agent", "LoteDoc");
			String to = c.getHeaderField("Location");
			if (c.getResponseCode() / 100 == 3 && to != null) found = java.net.URLDecoder.decode(to, "UTF-8");
			c.disconnect();
		} catch (Exception e) {
			//No internet is normal: the section says that it could not check
		}
		final String result = found;
		javafx.application.Platform.runLater(() -> ba.raiseEventFromUI(this, "version_found", result));
	});
	t.setDaemon(true);
	t.start();
}

//Compares number by number: 0.10.0 is newer than 0.9.0. What comes after a hyphen does not count.
public static boolean isNewer(String a, String b) {
	String[] x = a.split("-")[0].split("\\."), y = b.split("-")[0].split("\\.");
	for (int i = 0; i < Math.max(x.length, y.length); i++) {
		int p = number(x, i), q = number(y, i);
		if (p != q) return p > q;
	}
	return false;
}

private static int number(String[] parts, int i) {
	String s = i < parts.length ? parts[i].replaceAll("\\D", "") : "";
	return s.length() == 0 || s.length() > 8 ? 0 : Integer.parseInt(s);
}
#End If
