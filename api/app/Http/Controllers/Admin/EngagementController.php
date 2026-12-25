<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AdminAudit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class EngagementController extends Controller
{
    public function index()
    {
        return view('admin.engagement', [
            'missions'=>DB::table('daily_mission_definitions')->orderBy('key')->get(),
            'cosmetics'=>DB::table('cosmetics')->orderBy('key')->get(),
        ]);
    }

    public function mission(Request $request, string $key)
    {
        abort_unless(DB::table('daily_mission_definitions')->where('key', $key)->exists(), 404);
        $data = $request->validate(['gold'=>['required', 'integer', 'min:0', 'max:1000'], 'target'=>['required', 'integer', 'min:1', 'max:100']]);
        if ($key === 'check_in') $data['target'] = 1;
        $data['enabled'] = $request->boolean('enabled');
        $this->save($request, 'daily_mission_definitions', $key, $data, 'daily_mission.updated');
        return back()->with('success', 'Daily mission updated.');
    }

    public function cosmetic(Request $request, string $key)
    {
        abort_unless(DB::table('cosmetics')->where('key', $key)->exists(), 404);
        $data = $request->validate(['name_en'=>['required', 'string', 'max:80'], 'name_ar'=>['required', 'string', 'max:80'],
            'style'=>['required', Rule::in(['violet', 'aqua', 'gold', 'rose'])], 'metric'=>['required', Rule::in(['check_ins', 'games', 'friends'])], 'target'=>['required', 'integer', 'min:1', 'max:10000']]);
        $data['enabled'] = $request->boolean('enabled');
        $this->save($request, 'cosmetics', $key, $data, 'cosmetic.updated');
        return back()->with('success', 'Cosmetic updated.');
    }

    private function save(Request $request, string $table, string $key, array $data, string $action): void
    {
        DB::transaction(function () use ($request, $table, $key, $data, $action) {
            $before = (array)DB::table($table)->where('key', $key)->lockForUpdate()->first();
            DB::table($table)->where('key', $key)->update($data);
            AdminAudit::create(['admin_id'=>$request->user()->id, 'action'=>$action, 'target_type'=>$table,
                'metadata'=>['key'=>$key, 'before'=>$before, 'after'=>$data], 'ip_address'=>$request->ip(), 'user_agent'=>$request->userAgent()]);
        });
    }
}
