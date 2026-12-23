package lf;

import java.security.*;
import java.util.HexFormat;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;

/** Salted PBKDF2 hashes for passwords and verification answers. */
public final class Secrets {
    private static final int ROUNDS = 100_000;

    private static byte[] pbkdf2(String text, byte[] salt, int rounds) {
        try {
            PBEKeySpec spec = new PBEKeySpec(text.toCharArray(), salt, rounds, 256);
            return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
        } catch (GeneralSecurityException e) { throw new IllegalStateException(e); }
    }

    public static String random() {
        byte[] b = new byte[16];
        new SecureRandom().nextBytes(b);
        return HexFormat.of().formatHex(b);
    }

    public static String hash(String text) {
        byte[] salt = HexFormat.of().parseHex(random());
        return ROUNDS + ":" + HexFormat.of().formatHex(salt) + ":" + HexFormat.of().formatHex(pbkdf2(text, salt, ROUNDS));
    }

    public static boolean matches(String text, String stored) {
        String[] s = stored.split(":");
        byte[] actual = pbkdf2(text, HexFormat.of().parseHex(s[1]), Integer.parseInt(s[0]));
        return MessageDigest.isEqual(actual, HexFormat.of().parseHex(s[2]));
    }

    /** Ignores case and extra spaces in answers. */
    public static String normalise(String answer) {
        return answer.trim().toLowerCase().replaceAll("\\s+", " ");
    }
}
