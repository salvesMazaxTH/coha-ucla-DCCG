package com.godot.game;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;
import androidx.core.content.FileProvider;
import java.io.File;
import java.io.IOException;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.atomic.AtomicBoolean;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Hands the verified app-private package to the standard Android consent screen. */
public final class UclaUpdater extends GodotPlugin {
    private static final String TAG = "UclaUpdater";
    private static final String ARCHIVE = "ucla_update.apk";
    private static final String MIME = "application/vnd.android.package-archive";
    private final AtomicBoolean pending = new AtomicBoolean();
    private volatile String status = "idle";
    private volatile String oauthBrowserStatus = "idle";

    public UclaUpdater(Godot godot) { super(godot); }

    @Override
    public String getPluginName() { return "UclaUpdater"; }

    @UsedByGodot
    public String takeOAuthCallback() {
        return Ucla35OAuthCallbackActivity.takePendingCallback();
    }

    @UsedByGodot
    public String getOAuthBrowserStatus() { return oauthBrowserStatus; }

    @UsedByGodot
    public void openOAuthBrowser(String url, boolean chooseBrowser) {
        Activity activity = getActivity();
        if (activity == null) { oauthBrowserStatus = "unavailable"; return; }
        Uri uri = Uri.parse(url);
        if (!"https".equals(uri.getScheme()) || uri.getHost() == null ||
                uri.getUserInfo() != null || !"/auth/v1/authorize".equals(uri.getPath())) {
            oauthBrowserStatus = "invalid";
            return;
        }
        oauthBrowserStatus = "opening";
        activity.runOnUiThread(() -> {
            if (activity.isFinishing() || activity.isDestroyed()) {
                oauthBrowserStatus = "unavailable";
                return;
            }
            try {
                // Launch directly; queryIntentActivities/resolveActivity are package-visibility filtered.
                Intent web = new Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE);
                activity.startActivity(chooseBrowser ? Intent.createChooser(web, "Abrir login do Google") : web);
                oauthBrowserStatus = chooseBrowser ? "chooser" : "dispatched";
            } catch (ActivityNotFoundException ex) {
                oauthBrowserStatus = "no_browser";
            } catch (RuntimeException ex) {
                // Do not log the authorization URL or the browser's intent.
                oauthBrowserStatus = "failed";
            }
        });
    }

    @UsedByGodot
    public boolean hasInstallPermission() {
        Activity activity = getActivity();
        return activity != null && canInstall(activity);
    }

    private boolean canInstall(Activity activity) {
        return Build.VERSION.SDK_INT < 26 || activity.getPackageManager().canRequestPackageInstalls();
    }

    @UsedByGodot
    public void openInstallSettings() {
        Activity activity = getActivity();
        if (activity == null) { status = "unavailable"; return; }
        if (Build.VERSION.SDK_INT < 26) { status = "permission_granted"; return; }
        status = "settings_open";
        activity.runOnUiThread(() -> {
            try {
                Intent intent = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.fromParts("package", activity.getPackageName(), null));
                activity.startActivity(intent);
            } catch (RuntimeException ex) {
                fail("settings_failed", ex);
            }
        });
    }

    @UsedByGodot
    public String getInstallStatus() { return status; }

    @UsedByGodot
    public void requestInstall(String path, int expectedVersion) {
        Activity activity = getActivity();
        if (activity == null) { status = "unavailable"; return; }
        if (!canInstall(activity)) { status = "permission"; return; }
        if (!pending.compareAndSet(false, true)) return;
        status = "checking";
        new Thread(() -> prepare(activity, path, expectedVersion), TAG).start();
    }

    private void prepare(Activity activity, String path, int expectedVersion) {
        boolean dispatched = false;
        try {
            File root = activity.getFilesDir().getCanonicalFile();
            File file = new File(path).getCanonicalFile();
            if (!file.isFile() || !file.getName().equals(ARCHIVE) ||
                    !file.getPath().startsWith(root.getPath() + File.separator)) {
                status = "private_file";
                return;
            }
            String appId = activity.getPackageName();
            PackageManager pm = activity.getPackageManager();
            int signingFlag = Build.VERSION.SDK_INT >= 28 ?
                    PackageManager.GET_SIGNING_CERTIFICATES : PackageManager.GET_SIGNATURES;
            PackageInfo installed = pm.getPackageInfo(appId, signingFlag);
            PackageInfo incoming = pm.getPackageArchiveInfo(file.getPath(), signingFlag);
            if (incoming == null || !appId.equals(incoming.packageName) ||
                    version(incoming) != expectedVersion || version(incoming) <= version(installed)) {
                status = "archive";
                return;
            }
            Set<Signature> installedSigners = signers(installed);
            if (installedSigners.isEmpty() || !installedSigners.equals(signers(incoming))) {
                status = "signature";
                return;
            }
            Uri uri = FileProvider.getUriForFile(activity, appId + ".fileprovider", file);
            activity.runOnUiThread(() -> launch(activity, uri, appId));
            dispatched = true;
        } catch (IllegalArgumentException ex) {
            fail("provider", ex);
        } catch (IOException | PackageManager.NameNotFoundException | RuntimeException ex) {
            fail("native_error", ex);
        } finally {
            if (!dispatched) pending.set(false);
        }
    }

    private void launch(Activity activity, Uri uri, String appId) {
        try {
            if (activity.isFinishing() || activity.isDestroyed()) {
                status = "unavailable";
                return;
            }
            if (!canInstall(activity)) {
                status = "permission";
                return;
            }
            try {
                activity.startActivity(installerIntent(Intent.ACTION_INSTALL_PACKAGE, uri, appId));
            } catch (ActivityNotFoundException e) {
                activity.startActivity(installerIntent(Intent.ACTION_VIEW, uri, appId));
            }
            status = "launched";
        } catch (ActivityNotFoundException ex) {
            fail("no_installer", ex);
        } catch (RuntimeException ex) {
            fail("launch_failed", ex);
        } finally {
            pending.set(false);
        }
    }

    private static Intent installerIntent(String action, Uri uri, String appId) {
        Intent intent = new Intent(action);
        intent.setDataAndType(uri, MIME);
        intent.setClipData(ClipData.newRawUri("UCLA", uri));
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        intent.putExtra(Intent.EXTRA_INSTALLER_PACKAGE_NAME, appId);
        return intent;
    }

    private static long version(PackageInfo info) {
        return Build.VERSION.SDK_INT >= 28 ? info.getLongVersionCode() : info.versionCode;
    }

    private static Set<Signature> signers(PackageInfo info) {
        Signature[] found = Build.VERSION.SDK_INT >= 28 ?
                (info.signingInfo == null ? null : info.signingInfo.getApkContentsSigners()) : info.signatures;
        return found == null ? new HashSet<>() : new HashSet<>(Arrays.asList(found));
    }

    private void fail(String reason, Exception ex) {
        Log.e(TAG, reason, ex);
        status = reason;
    }
}
