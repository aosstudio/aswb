package com.google.idea.blaze.android.run

import com.google.common.io.ByteSource
import com.google.common.io.MoreFiles
import com.google.idea.blaze.base.model.primitives.WorkspaceRoot
import com.google.idea.blaze.base.qsync.AspectFiles
import com.google.idea.blaze.base.qsync.BazelDependencyBuilder
import com.google.idea.blaze.base.run.RuntimeArtifactCache
import com.google.idea.blaze.base.run.RuntimeArtifactKind
import com.google.idea.blaze.base.scope.BlazeContext
import com.google.idea.blaze.base.sync.aspects.BlazeBuildOutputs
import com.google.idea.blaze.common.Label
import com.intellij.openapi.project.Project
import java.io.File
import java.nio.file.Files
import java.nio.file.Path

/** Collect shared libraries from the same Bazel invocation that produced the APK. */
class BazelNativeSymbolFinder : NativeSymbolFinder {
  override val additionalBuildFlags = "--aspects=//$DIRECTORY:$ASPECT%native_symbols"

  override fun getNativeSymbolsForBuild(
    project: Project,
    context: BlazeContext,
    reference: Label,
    outputs: BlazeBuildOutputs,
  ): List<File> {
    val libraries =
      outputs.getOutputGroupTargetArtifacts("default", reference.toString()).filter { it.artifactPath.toString().endsWith(".so") }
    return RuntimeArtifactCache.getInstance(project).fetchArtifacts(reference, libraries, context, RuntimeArtifactKind.SYMBOL_FILE).map {
      it.toFile()
    }
  }

  companion object {
    private const val DIRECTORY = BazelDependencyBuilder.INVOCATION_FILES_DIR
    private const val ASPECT = "native_symbols.bzl"

    // Debug can be the first build after import, before analysis has created the aspect package.
    fun prepare(project: Project) {
      val root = WorkspaceRoot.fromProject(project)
      val files = AspectFiles(root)
      val build = Path.of(DIRECTORY, "BUILD")
      if (Files.notExists(root.path().resolve(build))) files.copyInvocationFile(build, ByteSource.empty())
      val bundled = AspectFiles.getBundledAspectPath(ASPECT, root.path())
      files.copyInvocationFile(Path.of(DIRECTORY, ASPECT), MoreFiles.asByteSource(bundled))
    }
  }
}
