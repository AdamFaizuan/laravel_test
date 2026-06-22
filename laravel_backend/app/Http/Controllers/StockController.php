<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Stock;
use App\Models\StockTransaction;
use Illuminate\Support\Facades\Validator;
use Carbon\Carbon;

class StockController extends Controller
{
    // DASHBOARD
    public function dashboard()
    {
        try {
            $stocks = Stock::all();
            $data = $stocks->map(function ($stock) {
                // Determine status
                $status = 'MODERATE';
                if ($stock->actual_total <= $stock->min_item) {
                    $status = 'LOW';
                } elseif ($stock->actual_total >= $stock->max_item) {
                    $status = 'FULL';
                }

                return [
                    'stock_id' => $stock->id,
                    'item_name' => $stock->item_name,
                    'min_item' => $stock->min_item,
                    'max_item' => $stock->max_item,
                    'actual_total' => $stock->actual_total,
                    'status' => $status,
                ];
            });

            return response()->json([
                'success' => true,
                'data' => $data
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to fetch dashboard data: ' . $e->getMessage()
            ], 500);
        }
    }

    // GET ITEM BY QR
    public function getItemByQr(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'qr_data' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => $validator->errors()->first()
            ]);
        }

        $stock = Stock::where('qr_data', $request->qr_data)->first();

        if (!$stock) {
            return response()->json([
                'success' => false,
                'message' => 'Item not found in database.'
            ]);
        }

        return response()->json([
            'success' => true,
            'item' => [
                'item_name' => $stock->item_name,
                'actual_total' => $stock->actual_total,
                'min_item' => $stock->min_item,
            ]
        ]);
    }

    // UPDATE STOCK (TAKE ITEM)
    public function updateStock(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'item_name' => 'required|string',
            'jumlah_ambil' => 'required|integer|min:1',
            'remark' => 'required|string',
            'staff_id' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => $validator->errors()->first()
            ]);
        }

        $stock = Stock::where('item_name', $request->item_name)->first();

        if (!$stock) {
            return response()->json([
                'success' => false,
                'message' => 'Item not found.'
            ]);
        }

        if ($request->jumlah_ambil > $stock->actual_total) {
            return response()->json([
                'success' => false,
                'message' => 'Amount exceeds available stock.'
            ]);
        }

        if (($stock->actual_total - $request->jumlah_ambil) < $stock->min_item) {
            return response()->json([
                'success' => false,
                'message' => 'Must have balance more than: ' . $stock->min_item
            ]);
        }

        try {
            $stock->actual_total -= $request->jumlah_ambil;
            $stock->save();

            // Record transaction
            StockTransaction::create([
                'item_name' => $stock->item_name,
                'type' => 'out',
                'quantity' => $request->jumlah_ambil,
                'remark' => $request->remark,
                'staff_id' => $request->staff_id,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Stock updated successfully.'
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to update stock: ' . $e->getMessage()
            ], 500);
        }
    }

    // ADD STOCK (ADD QUANTITY TO EXISTING ITEM)
    public function addStock(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'item_name' => 'required|string',
            'quantity' => 'required|integer|min:1',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => $validator->errors()->first()
            ]);
        }

        $stock = Stock::where('item_name', $request->item_name)->first();

        if (!$stock) {
            return response()->json([
                'success' => false,
                'message' => 'Item not found.'
            ]);
        }

        try {
            $stock->actual_total += $request->quantity;
            $stock->save();

            // Record transaction
            StockTransaction::create([
                'item_name' => $stock->item_name,
                'type' => 'in',
                'quantity' => $request->quantity,
                'remark' => 'Stock Add',
                'staff_id' => $request->staff_id ?? null,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Stock added successfully.'
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to add stock: ' . $e->getMessage()
            ], 500);
        }
    }

    // ADD NEW ITEM
    public function addNewItem(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'item_name' => 'required|string',
            'min_item' => 'required|integer|min:0',
            'max_item' => 'required|integer|min:0',
            'total_item' => 'required|integer|min:0',
            'qr_data' => 'required|string',
            'staff_id' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => $validator->errors()->first()
            ]);
        }

        // Check if QR data or item name exists
        if (Stock::where('item_name', $request->item_name)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Item name already registered.'
            ]);
        }

        if (Stock::where('qr_data', $request->qr_data)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'QR Code already registered for another item.'
            ]);
        }

        try {
            $stock = Stock::create([
                'item_name' => $request->item_name,
                'min_item' => $request->min_item,
                'max_item' => $request->max_item,
                'actual_total' => $request->total_item,
                'qr_data' => $request->qr_data,
                'staff_id' => $request->staff_id,
            ]);

            // Record transaction
            StockTransaction::create([
                'item_name' => $stock->item_name,
                'type' => 'in',
                'quantity' => $request->total_item,
                'remark' => 'Initial stock',
                'staff_id' => $request->staff_id,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Item successfully added!'
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to create item: ' . $e->getMessage()
            ], 500);
        }
    }

    // DELETE STOCK
    public function deleteStock($id)
    {
        try {
            $stock = Stock::find($id);

            if (!$stock) {
                return response()->json([
                    'success' => false,
                    'message' => 'Item not found.'
                ]);
            }

            // Optional: delete associated transactions or leave them for history
            StockTransaction::where('item_name', $stock->item_name)->delete();
            $stock->delete();

            return response()->json([
                'success' => true,
                'message' => 'Item successfully deleted.'
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to delete item: ' . $e->getMessage()
            ], 500);
        }
    }

    // STOCK SUMMARY DAILY
    public function stockSummaryDaily(Request $request)
    {
        $month = $request->query('month');

        if (!$month) {
            return response()->json([
                'success' => false,
                'message' => 'Month parameter is required.'
            ]);
        }

        try {
            $year = Carbon::now()->year;

            // Get transactions for the specified month and current year
            $transactions = StockTransaction::whereYear('created_at', $year)
                ->whereMonth('created_at', $month)
                ->get();

            // Group by formatted date
            $grouped = $transactions->groupBy(function ($transaction) {
                return $transaction->created_at->format('Y-m-d');
            });

            $data = [];
            foreach ($grouped as $date => $items) {
                $in = $items->where('type', 'in')->sum('quantity');
                $out = $items->where('type', 'out')->sum('quantity');

                $data[] = [
                    'date' => $date,
                    'in' => (int)$in,
                    'out' => (int)$out,
                ];
            }

            // Sort data by date ascending
            usort($data, function ($a, $b) {
                return strcmp($a['date'], $b['date']);
            });

            return response()->json([
                'success' => true,
                'data' => $data
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to retrieve daily stock summary: ' . $e->getMessage()
            ], 500);
        }
    }
}
