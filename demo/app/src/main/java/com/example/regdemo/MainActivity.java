package com.example.regdemo;

import android.app.Activity;
import android.os.Bundle;
import android.widget.EditText;
import android.widget.TextView;

/** Tiny demo screen with three features: login, cart checkout and adding two numbers. */
public class MainActivity extends Activity {

    // Demo-only credentials, not a real account.
    static final String VALID_USER = "demo";
    static final String VALID_PASSWORD = "secret123";

    private int cartCount = 0;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        EditText username = findViewById(R.id.username);
        EditText password = findViewById(R.id.password);
        TextView loginStatus = findViewById(R.id.login_status);
        findViewById(R.id.login_button).setOnClickListener(v -> {
            boolean ok = VALID_USER.equals(username.getText().toString())
                    && VALID_PASSWORD.equals(password.getText().toString());
            loginStatus.setText(ok ? "Welcome, " + VALID_USER : "Invalid credentials");
        });

        TextView cart = findViewById(R.id.cart_count);
        TextView checkoutStatus = findViewById(R.id.checkout_status);
        findViewById(R.id.add_item).setOnClickListener(v -> {
            cartCount++;
            cart.setText("Cart: " + cartCount);
        });
        findViewById(R.id.checkout).setOnClickListener(v -> {
            if (cartCount == 0) {
                checkoutStatus.setText("Cart is empty");
            } else {
                checkoutStatus.setText("Order placed: " + cartCount + " item(s)");
                cartCount = 0;
                cart.setText("Cart: 0");
            }
        });

        EditText a = findViewById(R.id.num_a);
        EditText b = findViewById(R.id.num_b);
        TextView sum = findViewById(R.id.sum_result);
        findViewById(R.id.add_button).setOnClickListener(v -> {
            try {
                long result = Long.parseLong(a.getText().toString().trim())
                        + Long.parseLong(b.getText().toString().trim());
                sum.setText(String.valueOf(result));
            } catch (NumberFormatException e) {
                sum.setText("Invalid number");
            }
        });
    }
}
