oke, sekarang coba bikin patches baru

unduh aplikasi deepseek dari link ini
https://www.apkmirror.com/apk/deepseek/deepseek-ai-assistant/deepseek-ai-assistant-2-10-0-release/

lalu bongkar berkas aplikasi, analisis struktur, jangan terlalu detail.
bikin patches deepseek nya untuk bypass telemetry (yang mengharuskan aplikasi diunduh dari playstore), dan tambahkan network security 

```
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config
        cleartextTrafficPermitted="true">
        <trust-anchors>
            <certificates
                src="user" />
            <certificates
                src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
```

