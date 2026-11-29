package com.max1874.ferry

import java.io.IOException
import java.io.InputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import kotlinx.coroutines.test.runTest
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class DroppedFileTest {
    @get:Rule val temp = TemporaryFolder()
    private val uri = "content://provider/document/1"

    @Test fun directoryAndKnownOversizeAreRejectedWithoutOpeningTheProvider() = runTest {
        for ((type, size) in listOf("vnd.android.document/directory" to null, "inode/directory" to null,
            "application/octet-stream" to FerryFileLimit.DEFAULT_BYTES + 1)) {
            val store = Source(type, size) { error("must not open") }
            val error = runCatching { store.stageDrop(uri, temp.root, FerryFileLimit.DEFAULT_BYTES) }.exceptionOrNull()
            if (size == null) assertTrue(error is IllegalArgumentException)
            else assertEquals(413, (error as FerryApiException).status)
        }
        // A lowered server limit refuses a small file before the provider is opened, naming the file and the limit.
        val lowered = runCatching { Source("text/plain", 1_001L) { error("must not open") }.stageDrop(uri, temp.root, 1_000) }.exceptionOrNull()
        assertEquals("“file” is too large. The limit on this server is 1000 B per file.", (lowered as FerryApiException).message)
        assertTrue(temp.root.listFiles()!!.isEmpty())
    }

    @Test fun dropCopyWithUnknownSizeAdmitsTheExactLimitAndNeverWritesTheExcessByte() = runTest {
        // A lowered limit, one raised above the former fixed 512 MiB, and the highest the setting allows (56 GiB, past any Int).
        for (cap in listOf(1_000L, FerryFileLimit.DEFAULT_BYTES + 1, FerryFileLimit.MAX_BYTES)) for (size in listOf(cap, cap + 1)) {
            val sink = CountingSink() // Exercise the stageDrop copy without a full-size temporary file.
            val result = runCatching { GeneratedBytes(size).copyUploadTo(sink, null, cap, "file", coroutineContext) }
            if (size == cap) assertEquals(cap, result.getOrThrow()) else {
                assertEquals(413, (result.exceptionOrNull() as FerryApiException).status)
                assertTrue(sink.count <= cap) // The chunk that crosses the limit is never written.
            }
            if (size == cap) assertEquals(cap, sink.count)
        }
    }

    @Test fun cancelClosesAStalledDropPipeEvenWhenItsReadIgnoresThreadInterrupts() = runBlocking {
        val enteredRead = CountDownLatch(1)
        val closed = CountDownLatch(1)
        val store = Source("application/octet-stream", null) {
            object : InputStream() {
                override fun read(): Int {
                    enteredRead.countDown()
                    while (closed.count > 0) {
                        try { closed.await() } catch (_: InterruptedException) { /* Only close unblocks this provider. */ }
                    }
                    throw IOException("Pipe closed")
                }
                override fun close() = closed.countDown()
            }
        }
        val job = launch(Dispatchers.IO) { store.stageDrop(uri, temp.root, FerryFileLimit.DEFAULT_BYTES).droppedFile!!.use { fail("Canceled drop was staged") } }
        try {
            assertTrue(enteredRead.await(2, TimeUnit.SECONDS))
            job.cancel()
            assertTrue(closed.await(2, TimeUnit.SECONDS))
            withTimeout(2_000) { job.join() }
            assertTrue(job.isCancelled)
            assertTrue(temp.root.listFiles()!!.isEmpty())
        } finally {
            closed.countDown() // Bound the regression test even if a broken implementation never closes the stream.
        }
    }

    @Test fun truncatedSourceIsNotOfferedForSend() = runTest {
        val store = Source("text/plain", 3L) { byteArrayOf(1, 2).inputStream() }
        assertTrue(runCatching { store.stageDrop(uri, temp.root, FerryFileLimit.DEFAULT_BYTES) }.exceptionOrNull() is IllegalArgumentException)
        assertTrue(temp.root.listFiles()!!.isEmpty())
    }

    @Test fun snapshotIsUnlinkedAndEachUploadReadsTheExactBytesFromTheBeginning() = runTest {
        val bytes = byteArrayOf(0, -1, 4, 0, 8)
        var opens = 0
        val store = Source("application/octet-stream", null) {
            check(opens++ == 0)
            bytes.inputStream()
        }
        val selected = store.stageDrop(uri, temp.root, FerryFileLimit.DEFAULT_BYTES)
        selected.droppedFile!!.use {
            assertTrue(temp.root.listFiles()!!.isEmpty())
            assertNull(selected.bytes)
            assertEquals(bytes.size.toLong(), selected.size)
            repeat(2) { assertArrayEquals(bytes, selected.open(store).use { it.readBytes() }) }
        }
    }

    private class Source(val type: String, val size: Long?, val input: () -> InputStream) : ContentStore {
        override suspend fun describe(uri: String) = SelectedContent(uri, "file", type, size)
        override fun open(uri: String) = input()
        override fun create(uri: String) = error("not a destination")
        override fun delete(uri: String) = error("must never delete source")
    }
}
