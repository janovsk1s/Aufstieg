package at.flux.academy;

import android.app.Activity;
import android.util.AtomicFile;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.res.AssetManager;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowManager;
import android.webkit.CookieManager;
import android.webkit.JsPromptResult;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.window.OnBackInvokedDispatcher;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashSet;
import java.util.Set;

/** All UI and curriculum files live in this APK. No INTERNET or storage permissions. */
public final class MainActivity extends Activity {
    private static final String ORIGIN = "https://appassets.androidplatform.net/assets/";
    private static final String HOME = ORIGIN + "index.html";
    private static final int EXPORT = 10, IMPORT = 11;
    private static final int DARK = Color.rgb(11, 18, 30);
    private WebView web;
    private String pendingBackup;
    private AtomicFile profile;
    private String snapshot;
    private final ExecutorService writes = Executors.newSingleThreadExecutor();
    private ValueCallback<Uri[]> pendingImport;
    private Set<String> names = Collections.emptySet();

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        profile = new AtomicFile(new File(getNoBackupFilesDir(), "local-profile.json"));
        try {
            snapshot = new String(profile.readFully(), StandardCharsets.UTF_8);
        } catch (IOException e) {
            snapshot = "";
        }
        try {
            names = new HashSet<>(Arrays.asList(getAssets().list("")));
        } catch (IOException e) {
            throw new IllegalStateException("FLUX assets missing", e);
        }
        getWindow().getDecorView().setBackgroundColor(DARK);
        getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
        web = new WebView(this);
        web.setBackgroundColor(DARK);
        web.setOverScrollMode(View.OVER_SCROLL_IF_CONTENT_SCROLLS);
        web.setVerticalScrollBarEnabled(false);
        android.widget.FrameLayout frame = new android.widget.FrameLayout(this);
        // Padding belongs to the container, leaving WebView's reported viewport exact.
        if (Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            frame.setOnApplyWindowInsetsListener((view, insets) -> {
                android.graphics.Insets edges = insets.getInsets(WindowInsets.Type.systemBars()
                    | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                view.setPadding(edges.left, edges.top, edges.right, edges.bottom);
                return WindowInsets.CONSUMED;
            });
        }
        frame.addView(web, new android.widget.FrameLayout.LayoutParams(-1, -1));
        setContentView(frame);
        WebSettings settings = web.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setBlockNetworkLoads(true);
        settings.setJavaScriptCanOpenWindowsAutomatically(false);
        settings.setSupportMultipleWindows(false);
        settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        settings.setGeolocationEnabled(false);
        settings.setBuiltInZoomControls(true);
        settings.setDisplayZoomControls(false);
        settings.setUseWideViewPort(true);
        CookieManager.getInstance().setAcceptCookie(false);
        web.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView w, WebResourceRequest request) {
                return !HOME.equals(request.getUrl().toString());
            }
            @Override public WebResourceResponse shouldInterceptRequest(WebView w, WebResourceRequest req) {
                String url = req.getUrl().toString();
                if (url.startsWith(ORIGIN) && req.getMethod().equals("GET")) {
                    String name = url.substring(ORIGIN.length());
                    String mime = mimeOf(name);
                    if (mime != null && names.contains(name)) {
                        try {
                            InputStream input = getAssets().open(name, AssetManager.ACCESS_STREAMING);
                            String encoding = mime.startsWith("text/") || name.endsWith(".webmanifest")
                                    || name.endsWith(".svg") ? "UTF-8" : null;
                            return new WebResourceResponse(mime, encoding, input);
                        } catch (IOException ignored) { }
                    }
                }
                return new WebResourceResponse("text/plain", "UTF-8", 404, "Missing",
                        Collections.emptyMap(), new ByteArrayInputStream(new byte[0]));
            }
        });
        web.setWebChromeClient(new WebChromeClient() {
            @Override public boolean onJsPrompt(WebView w, String url, String msg,
                                                String value, JsPromptResult result) {
                if (!HOME.equals(url) || !HOME.equals(w.getUrl()) || value == null || value.length() > 4194304) {
                    result.cancel();
                    return true;
                }
                // WebView can batch localStorage writes. Mirror each change to one private
                // atomic file immediately so an abrupt app exit does not lose a short draft.
                if ("FLUX_MOBILE_READ_1".equals(msg)) {
                    result.confirm(snapshot);
                    return true;
                }
                if ("FLUX_MOBILE_WRITE_1".equals(msg)) {
                    if (!value.equals(snapshot)) {
                        snapshot = value;
                        writes.execute(() -> saveSnapshot(value));
                    }
                    result.confirm("queued");
                    return true;
                }
                boolean lessonsOnly = "FLUX_ACADEMY_EXPORT_1".equals(msg);
                if ((!lessonsOnly && !"FLUX_MOBILE_BACKUP_1".equals(msg)) || pendingBackup != null) {
                    result.cancel();
                    return true;
                }
                Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("application/json")
                        .putExtra(Intent.EXTRA_TITLE, (lessonsOnly ? "FLUX-Academy-" : "FLUX-Mobile-") + java.time.LocalDate.now() + ".json");
                pendingBackup = value;
                try {
                    startActivityForResult(i, EXPORT);
                    result.confirm("accepted");
                } catch (ActivityNotFoundException e) {
                    pendingBackup = null;
                    result.cancel();
                }
                return true;
            }
            @Override public boolean onShowFileChooser(WebView w, ValueCallback<Uri[]> callback,
                                                       FileChooserParams params) {
                if (!HOME.equals(w.getUrl()) || pendingImport != null) return false;
                pendingImport = callback;
                Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("application/json");
                try {
                    startActivityForResult(i, IMPORT);
                } catch (ActivityNotFoundException e) {
                    pendingImport = null;
                    callback.onReceiveValue(null);
                }
                return true;
            }
        });
        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::navigateBack);
        }
        web.loadUrl(HOME);
    }

    private void saveSnapshot(String value) {
        FileOutputStream out = null;
        try {
            out = profile.startWrite();
            out.write(value.getBytes(StandardCharsets.UTF_8));
            profile.finishWrite(out);
        } catch (IOException e) {
            if (out != null) profile.failWrite(out);
            runOnUiThread(() -> {
                if (web != null && snapshot.equals(value)) {
                    snapshot = "";
                    web.evaluateJavascript("window.fluxSaveFailed && fluxSaveFailed()", null);
                }
            });
        }
    }

    private static String mimeOf(String name) {
        if (name.equals("index.html")) return "text/html";
        if (name.endsWith(".css")) return "text/css";
        if (name.endsWith(".js")) return "text/javascript";
        if (name.endsWith(".txt")) return "text/plain";
        if (name.endsWith(".webmanifest")) return "application/manifest+json";
        if (name.endsWith(".ttf")) return "font/ttf";
        if (name.endsWith(".svg")) return "image/svg+xml";
        if (name.endsWith(".png")) return "image/png";
        return null;
    }

    @Override protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        Uri uri = resultCode == RESULT_OK && data != null ? data.getData() : null;
        if (uri != null && !"content".equals(uri.getScheme())) uri = null;
        if (requestCode == IMPORT && pendingImport != null) {
            ValueCallback<Uri[]> target = pendingImport;
            pendingImport = null;
            target.onReceiveValue(uri == null ? null : new Uri[]{uri});
        } else if (requestCode == EXPORT && pendingBackup != null) {
            String backup = pendingBackup;
            pendingBackup = null;
            final Uri dest = uri;
            if (dest == null) return;
            new Thread(() -> {
                boolean ok = false;
                try (OutputStream out = getContentResolver().openOutputStream(dest, "wt")) {
                    if (out != null) {
                        out.write(backup.getBytes(StandardCharsets.UTF_8));
                        out.flush();
                        ok = true;
                    }
                } catch (IOException | RuntimeException e) {
                    ok = false;
                }
                final boolean saved = ok;
                runOnUiThread(() -> {
                    if (web != null) web.evaluateJavascript("window.fluxSaved && fluxSaved(" + saved + ")", null);
                });
            }, "FLUX document export").start();
        }
    }

    private void navigateBack() {
        web.evaluateJavascript("window.fluxBack && window.fluxBack()", result -> {
            if (!"true".equals(result)) moveTaskToBack(true);
        });
    }

    @Override public void onBackPressed() { navigateBack(); }
    @Override protected void onPause() {
        if (web != null) {
            web.evaluateJavascript("window.fluxPause && window.fluxPause()", null);
            web.onPause();
        }
        super.onPause();
    }
    @Override protected void onResume() {
        super.onResume();
        if (web != null) web.onResume();
    }
    @Override protected void onDestroy() {
        if (pendingImport != null) pendingImport.onReceiveValue(null);
        pendingImport = null;
        pendingBackup = null;
        if (web != null) {
            ((android.view.ViewGroup) web.getParent()).removeView(web);
            web.destroy();
            web = null;
        }
        writes.shutdown();
        super.onDestroy();
    }
}
