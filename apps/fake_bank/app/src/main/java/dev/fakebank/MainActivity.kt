package dev.fakebank

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.View
import android.widget.AdapterView
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.CheckBox
import android.widget.EditText
import android.widget.Spinner
import android.widget.TextView
import android.widget.Toast
import java.util.UUID

/** TR-SIM-03: manual screen. Start/stop the poller, edit the worker URL, post a template by hand. */
class MainActivity : Activity() {
    private lateinit var templates: List<Template>
    private lateinit var status: TextView
    private lateinit var toggle: Button
    private lateinit var preview: TextView
    private lateinit var spinner: Spinner
    private lateinit var amount: EditText
    private lateinit var merchant: EditText
    private lateinit var name: EditText
    private lateinit var ref: EditText
    private lateinit var last4: EditText
    private lateinit var repeatTwice: CheckBox
    private lateinit var groupSummary: CheckBox

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        templates = Templates.forApp(BuildConfig.APP_KEY)

        findViewById<TextView>(R.id.header).text = getString(R.string.app_name)
        findViewById<TextView>(R.id.package_name).text = "$packageName  ·  app key ${BuildConfig.APP_KEY}"
        status = findViewById(R.id.status)
        toggle = findViewById(R.id.toggle_poller)
        preview = findViewById(R.id.preview)
        spinner = findViewById(R.id.template)
        amount = findViewById(R.id.amount)
        merchant = findViewById(R.id.merchant)
        name = findViewById(R.id.name)
        ref = findViewById(R.id.ref)
        last4 = findViewById(R.id.last4)
        repeatTwice = findViewById(R.id.repeat_twice)
        groupSummary = findViewById(R.id.group_summary)

        val url = findViewById<EditText>(R.id.worker_url)
        url.setText(Prefs.workerUrl(this))
        findViewById<Button>(R.id.save_url).setOnClickListener {
            Prefs.setWorkerUrl(this, url.text.toString())
            toast("Saved ${Prefs.workerUrl(this)}")
        }
        toggle.setOnClickListener {
            Prefs.setWorkerUrl(this, url.text.toString())
            if (PollerService.running) PollerService.stop(this) else PollerService.start(this)
            toggle.postDelayed({ refreshPoller() }, 300)
        }

        spinner.adapter = ArrayAdapter(
            this, android.R.layout.simple_spinner_dropdown_item, templates.map { "${it.id}  (${it.expected})" },
        )
        spinner.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
            override fun onItemSelected(parent: AdapterView<*>?, view: View?, position: Int, id: Long) = updateForm()
            override fun onNothingSelected(parent: AdapterView<*>?) = Unit
        }
        val watcher = object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) = Unit
            override fun afterTextChanged(s: Editable?) = updatePreview()
        }
        listOf(amount, merchant, name, ref, last4).forEach { it.addTextChangedListener(watcher) }
        findViewById<Button>(R.id.post).setOnClickListener { postManual() }

        requestNotificationPermission()
        NotificationPoster(this).ensureChannels()
        updateForm()

        // Scripted start (Patrol / adb): am start -n <pkg>/dev.fakebank.MainActivity --ez autostart true
        intent?.getStringExtra(EXTRA_WORKER_URL)?.let { Prefs.setWorkerUrl(this, it); url.setText(Prefs.workerUrl(this)) }
        if (intent?.getBooleanExtra(EXTRA_AUTOSTART, false) == true && !PollerService.running) {
            PollerService.start(this)
        }
    }

    companion object {
        const val EXTRA_AUTOSTART = "autostart"
        const val EXTRA_WORKER_URL = "worker_url"
    }

    override fun onResume() {
        super.onResume()
        PollerService.listener = { s -> runOnUiThread { status.text = s; refreshPoller() } }
        refreshPoller()
    }

    override fun onPause() {
        PollerService.listener = null
        super.onPause()
    }

    private fun refreshPoller() {
        toggle.setText(if (PollerService.running) R.string.stop_poller else R.string.start_poller)
        status.text = PollerService.status
    }

    private fun selected(): Template? = templates.getOrNull(spinner.selectedItemPosition)

    private fun updateForm() {
        val t = selected() ?: return
        val used = Templates.placeholders(t)
        mapOf("amount" to amount, "merchant" to merchant, "name" to name, "ref" to ref, "last4" to last4)
            .forEach { (key, field) -> field.visibility = if (key in used) View.VISIBLE else View.GONE }
        updatePreview()
    }

    private fun vars(): Map<String, String> = mapOf(
        "amount" to amount.text.toString(),
        "merchant" to merchant.text.toString(),
        "name" to name.text.toString(),
        "ref" to ref.text.toString(),
        "last4" to last4.text.toString(),
    )

    private fun updatePreview() {
        val t = selected() ?: return
        preview.text = try {
            Templates.render(t.id, vars()).let { "${it.title}\n${it.text}" }
        } catch (e: TemplateException) {
            "⚠ ${e.message}"
        }
    }

    private fun postManual() {
        val t = selected() ?: return
        val rendered = try {
            Templates.render(t.id, vars())
        } catch (e: TemplateException) {
            toast(e.message ?: "invalid")
            return
        }
        val poster = NotificationPoster(this)
        if (!poster.canPost()) {
            toast("Notifications are blocked for this app")
            requestNotificationPermission()
            return
        }
        val item = OutboxItem(
            id = "manual-" + UUID.randomUUID(),
            title = rendered.title,
            text = rendered.text,
            groupSummary = groupSummary.isChecked,
            repeat = if (repeatTwice.isChecked) 2 else 1,
        )
        // Repeats sleep between posts: keep it off the UI thread.
        Thread({ poster.post(item) }, "fake-bank-manual").start()
        toast("Posted ${t.id}")
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        }
    }

    private fun toast(msg: String) = Toast.makeText(this, msg, Toast.LENGTH_SHORT).show()
}
