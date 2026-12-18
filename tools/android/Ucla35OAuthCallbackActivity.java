package com.godot.game;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import java.util.List;
import java.util.concurrent.atomic.AtomicReference;

/** Only relays a single-use OAuth authorization code to the app's own PKCE handler. */
public final class Ucla35OAuthCallbackActivity extends Activity {
    private static final AtomicReference<String> callback = new AtomicReference<>("");

    static String takePendingCallback() {
        return callback.getAndSet("");
    }

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        Intent incoming = getIntent();
        Uri data = incoming == null ? null : incoming.getData();
        if (incoming != null && Intent.ACTION_VIEW.equals(incoming.getAction()) && data != null
                && "com.csa.ucla35".equals(data.getScheme()) && "auth".equals(data.getEncodedAuthority())
                && "/callback".equals(data.getEncodedPath()) && data.getEncodedFragment() == null
                && data.getEncodedQuery() != null && data.toString().length() <= 4096) {
            List<String> codes = data.getQueryParameters("code");
            if ((codes.size() == 1 && !codes.get(0).isEmpty() && codes.get(0).length() <= 512)
                    || (codes.isEmpty() && data.getQueryParameters("error").size() == 1)) {
                callback.set(data.toString());
                Intent launch = new Intent(this, GodotApp.class);
                launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP
                        | Intent.FLAG_ACTIVITY_SINGLE_TOP);
                startActivity(launch);
            }
        }
        finish();
    }
}
