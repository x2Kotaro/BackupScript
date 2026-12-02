package th.rakkao.app

import android.content.Context
import androidx.room.Dao
import androidx.room.Database
import androidx.room.Entity
import androidx.room.Insert
import androidx.room.PrimaryKey
import androidx.room.Query
import androidx.room.Room
import androidx.room.RoomDatabase
import kotlinx.coroutines.flow.Flow

@Entity(tableName = "receipts")
data class ReceiptEntity(
    @PrimaryKey val id: String,
    val customer: String,
    val phone: String,
    val total: Double,
    val itemsJson: String,
    val createdAt: Long,
)

@Entity(tableName = "shop_settings")
data class ShopSettingEntity(
    @PrimaryKey val key: String,
    val value: String,
)

@Entity(tableName = "products")
data class ProductEntity(
    @PrimaryKey val name: String,
    val price: Double,
    val unit: String = "กก.",
)

@Dao
interface ShopDao {
    @Query("SELECT * FROM receipts ORDER BY createdAt DESC")
    fun receipts(): Flow<List<ReceiptEntity>>

    @Insert
    suspend fun addReceipt(receipt: ReceiptEntity)

    @Query("SELECT * FROM products ORDER BY name")
    fun products(): Flow<List<ProductEntity>>

    @Insert(onConflict = androidx.room.OnConflictStrategy.REPLACE)
    suspend fun saveProducts(products: List<ProductEntity>)

    @Query("SELECT * FROM shop_settings")
    fun settings(): Flow<List<ShopSettingEntity>>

    @Insert(onConflict = androidx.room.OnConflictStrategy.REPLACE)
    suspend fun saveSettings(settings: List<ShopSettingEntity>)
}

@Database(entities = [ReceiptEntity::class, ProductEntity::class, ShopSettingEntity::class], version = 1, exportSchema = false)
abstract class ShopDatabase : RoomDatabase() {
    abstract fun dao(): ShopDao

    companion object {
        @Volatile private var instance: ShopDatabase? = null
        fun get(context: Context): ShopDatabase = instance ?: synchronized(this) {
            instance ?: Room.databaseBuilder(context, ShopDatabase::class.java, "rak-kao.db").build().also { instance = it }
        }
    }
}

/** The shop pays whole baht only: satang are dropped (rounded down) on every line. */
fun wholeBaht(v: Double): Double = kotlin.math.floor(v + 1e-6)

/** One material on a receipt. [lots] are the separate weighings (68 + 45 kg …); [weight] is their sum. */
data class PurchaseLine(val name: String, val weight: Double, val price: Double, val lots: List<Double> = emptyList()) {
    val amount get() = wholeBaht(weight * price)
}

fun List<PurchaseLine>.toStorageJson(): String = joinToString(prefix = "[", postfix = "]") {
    "{\"name\":\"${it.name.replace("\"", "\\\"")}\",\"weight\":${it.weight},\"price\":${it.price},\"lots\":[${it.lots.joinToString(",")}]}"
}
