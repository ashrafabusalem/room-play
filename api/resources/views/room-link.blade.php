<!doctype html>
<html lang="{{ $arabic ? 'ar' : 'en' }}" dir="{{ $arabic ? 'rtl' : 'ltr' }}">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{{ $room->name }} · Room Play</title>
    <style>
        * { box-sizing: border-box; }
        body { margin: 0; min-height: 100vh; display: grid; place-items: center; background: #01050e; color: #fff; font: 16px system-ui, sans-serif; }
        main { width: min(100% - 32px, 420px); padding: 32px; border: 1px solid #2a3140; border-radius: 24px; background: #14172b; text-align: center; }
        h1 { margin: 0 0 12px; font-size: 30px; overflow-wrap: anywhere; }
        p { color: #9ca3ae; line-height: 1.6; }
        a { display: block; padding: 16px; margin-top: 24px; border-radius: 16px; background: #634bf7; color: #fff; text-decoration: none; font-weight: 700; }
    </style>
</head>
<body>
    <main>
        <h1>{{ $room->name }}</h1>
        <p>{{ $arabic ? 'دعوة للانضمام إلى الغرفة في روم بلاي' : 'You are invited to join this room in Room Play.' }}</p>
        <a href="roomplay://open/r/{{ $room->public_id }}">{{ $arabic ? 'فتح الغرفة في التطبيق' : 'Open room in app' }}</a>
        <p>{{ $arabic ? 'إذا لم يفتح التطبيق، ثبّت روم بلاي على هاتفك أولاً.' : 'If the app does not open, install Room Play on your phone first.' }}</p>
    </main>
</body>
</html>
