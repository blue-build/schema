import "@typespec/json-schema";
import "./modules/index.tsp";

using TypeSpec.JsonSchema;

@jsonSchema("recipe.json")
@oneOf
union Recipe {
  RecipeV1,
  RecipeV2,
}

@jsonSchema("recipe-v1.json")
@extension("additionalProperties", false)
model RecipeV1 {
  /**
   * The version of the recipe file schema.
   */
  version?: 1;

  /**
   * The image name. Used when publishing to GHCR as `ghcr.io/user/name`.
   */
  name: string;

  /**
   * The image description. Published to GHCR in the image metadata.
   */
  description: string;

  /**
   * Allows setting custom tags on the recipe’s final image.
   * Adding tags to this property will override the `latest` and timestamp tags.
   */
  `alt-tags`?: Array<string>;

  /**
   * The [OCI](https://opencontainers.org/) image to base your custom image on.
   * Only atomic Fedora images and those based on them are officially supported as of now.
   * [BlueBuild base images](https://github.com/blue-build/base-images) or [Universal Blue images](https://universal-blue.org/images/) are recommended.
   * Other custom bootc images can be used as well.
   *
   * Example:
   * ```yaml
   * base-image: ghcr.io/blue-build/base-images/fedora-silverblue
   * ```
   */
  `base-image`: string;

  /**
   * The tag of the base image to build on.
   * Used to select a version explicitly (`40`) or to always use the latest stable version (`latest`).
   * A list of all available tags can be viewed by pasting your `base-image` url into your browser.
   */
  `image-version`: string | integer;

  /**
   * The tag to pull for the BlueBuild cli. This is mostly used for
   * trying out specific versions of the cli without compiling it locally.
   * Supply the tag of the cli release container to pull, see [the list of available tags](https://github.com/blue-build/cli/pkgs/container/cli) for reference.
   * Default: `latest-installer`. Set to to `none` to opt out of installing the CLI into your image.
   **/
  `blue-build-tag`?: string;

  /**
   * The version of cosign that will be included in the image.
   * This will override the default version set by the CLI.
   * Setting to `none` will prevent installing cosign altogether.
   **/
  `cosign-version`?: string;

  /**
   * The version of nushell to include at `/usr/libexec/bluebuild/nu/nu` for use by modules in the image.
   * This will override the default BlueBuild Nushell version.
   * Change only if you need a specific version of Nushell, changing this might break some BlueBuild modules.
   * Set to to `none` to opt out of installing Nushell into your image (this will break modules that use Nushell at run time in the final image, like `default-flatpaks`).
   */
  `nushell-version`?: string;

  /**
   * Specify a list of the platforms to build for your image.
   * The resulting images will be added to a manifest list that allows your host’s container runtime to pull the correct image architecture for your hardware. The process of building a multi-architecture image will end up using emulation. Consequently, image builds will take significantly longer and more space will be required on the build host since each platform that is being built is its own image. If `platforms:` is not specified, the build host’s architecture will be used.
   */
  platforms?: Array<Platform>;

  /**
   * A collection of custom labels that will be applied to the image.
   *
   * Each item should be a `key: value` pair representing a label name mapping to label value.
   */
  labels?: Record<string>;

  /**
   * A list of [stages](https://blue-build.org/reference/stages/) that are executed before the build of the final image.
   * This is useful for compiling programs from source without polluting the final bootable image.
   */
  stages?: Array<StageEntry>;

  /**
   * A list of [modules](https://blue-build.org/reference/module/) that is executed in order. Multiple of the same module can be included.
   *
   * Each item in this list needs have at least a `type:` except if the configuration is included from an external file in the `recipes/` directory with [`from-file:`](https://blue-build.org/how-to/multiple-files/).
   *
   * Example:
   *
   * ```yaml
   * modules:
   *  - from-file: common-packages.yml # an external module configuration file for installing commong packages
   *  - type: signing # a module that doesn't require any configuration
   * ```
   */
  modules: Array<ModuleEntry>;
}

@jsonSchema("recipe-v2.json")
@extension("additionalProperties", false)
model RecipeV2 {
  /**
   * The version of the recipe file schema.
   */
  version: 2;

  /**
   * Options for the base image like the image and public key.
   */
  base: RecipeV2BaseImage;

  /**
   * Metadata for the image like the name, description, and labels.
   */
  metadata: RecipeV2Metadata;

  /**
   * Specifications for the image that modifies how it is built and published.
   */
  spec?: RecipeV2Spec;

  /**
   * A list of [stages](https://blue-build.org/reference/stages/) that are executed before the build of the final image.
   * This is useful for compiling programs from source without polluting the final bootable image.
   */
  stages?: Array<StageEntry>;

  /**
   * A list of [modules](https://blue-build.org/reference/module/) that is executed in order. Multiple of the same module can be included.
   *
   * Each item in this list needs have at least a `type:` except if the configuration is included from an external file in the `recipes/` directory with [`from-file:`](https://blue-build.org/how-to/multiple-files/).
   *
   * Example:
   *
   * ```yaml
   * modules:
   *  - from-file: common-packages.yml # an external module configuration file for installing commong packages
   *  - type: signing # a module that doesn't require any configuration
   * ```
   */
  modules: Array<ModuleEntry>;
}

@extension("additionalProperties", false)
model RecipeV2BaseImage {
  /**
   * The base image ref.
   */
  image: RecipeV2BaseImageRef;

  /**
   * The public key used to verify the base image signature.
   * This will validate the image before building with it.
   *
   * URLs are supported. Paths are relative to the root of the project.
   */
  `public-key`?: string;
}

@oneOf
union RecipeV2BaseImageRef {
  string,
  ImageRef,
}

@extension("additionalProperties", false)
model ImageRef {
  /**
   * The registry hostname.
   *
   * i.e. `registry.example.com`
   */
  registry: string;

  /**
   * The image repository path in the registry.
   *
   * i.e. `path/to/image`
   */
  repository: string;

  /**
   * The tag of the image. This is overriden by `digest`.
   * Defaults to `latest` if left blank.
   *
   * i.e. `gts`
   */
  tag?: string | integer;

  /**
   * The specific digest of the image to pull.
   * Overrides the `tag`.
   *
   * i.e. `sha256:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff`
   */
  digest?: string;
}

@extension("additionalProperties", false)
model RecipeV2Metadata {
  /**
   * The image name.
   * Used when publishing images. (e.g. `name` in `registry.example.com/namespace/name`)
   */
  name: string;

  /**
   * The image description. Published in the image metadata.
   */
  description?: string;

  /**
   * The container registry. Overrides the default registry detected from CI.
   * Used when publishing images.  (e.g. `namespace` in `registry.example.com/namespace/name`)
   *
   * Can be overriden from the CLI by the `--registry` arg.
   */
  registry?: string;

  /**
   * The container registry namespace. Overrides the default registry namespace detected from CI.
   * Used when publishing images. (e.g. `registry.example.com` in `registry.example.com/namespace/name`)
   *
   * Can be overriden from the CLI by the `--registry-namespace` arg.
   */
  `registry-namespace`?: string;

  /**
   * Allows setting custom tags on the recipe’s final image.
   * Adding tags to this property will override the `latest` and timestamp tags.
   */
  tags?: Array<string>;

  /**
   * A collection of custom labels that will be applied to the image.
   *
   * Each item should be a `key: value` pair representing a label name mapping to label value.
   */
  labels?: Record<string>;
}

@extension("additionalProperties", false)
model RecipeV2Spec {
  /**
   * Specify a list of the platforms to build for your image.
   * The resulting images will be added to a manifest list that allows your host’s container runtime to pull the correct image architecture for your hardware. The process of building a multi-architecture image will end up using emulation. Consequently, image builds will take significantly longer and more space will be required on the build host since each platform that is being built is its own image. If `platforms:` is not specified, the build host’s architecture will be used.
   */
  platforms?: Array<Platform>;

  /**
   * Extra tooling version overrides.
   */
  `tool-versions`?: RecipeV2SpecToolVersions;

  /**
   * ISO configuration.
   */
  iso?: RecipeV2SpecIso;
}

@extension("additionalProperties", false)
model RecipeV2SpecToolVersions {
  /**
   * The tag to pull for the BlueBuild cli. This is mostly used for
   * trying out specific versions of the cli without compiling it locally.
   * Supply the tag of the cli release container to pull, see [the list of available tags](https://github.com/blue-build/cli/pkgs/container/cli) for reference.
   * Default: `latest-installer`. Set to to `none` to opt out of installing the CLI into your image.
   **/
  bluebuild?: string;

  /**
   * The version of cosign that will be included in the image.
   * This will override the default version set by the CLI.
   * Setting to `none` will prevent installing cosign altogether.
   **/
  cosign?: string;

  /**
   * The version of nushell to include at `/usr/libexec/bluebuild/nu/nu` for use by modules in the image.
   * This will override the default BlueBuild Nushell version.
   * Change only if you need a specific version of Nushell, changing this might break some BlueBuild modules.
   */
  nushell?: string;
}

model RecipeV2SpecIso {
  /**
   * The label to give the ISO.
   *
   * image-builder uses this as the ISO volume ID, so it must match
   * `^[A-Za-z0-9_.-]{1,32}$`.
   */
  @extension("pattern", "^[A-Za-z0-9_.-]{1,32}$")
  label: string;

  /**
   * The session type for the Live ISO.
   *
   * Defaults to `none`, which skips live session setup.
   */
  `session-type`?: LivesysType;

  /**
   * The Grub2 config for the ISO.
   */
  grub2?: RecipeV2SpecIsoGrub2;

  /**
   * ISO build hooks used when preparing an image for ISO creation.
   */
  hooks?: RecipeV2SpecIsoHooks;
}

model RecipeV2SpecIsoGrub2 {
  /**
   * The timeout in seconds for grub before selecting the default boot entry.
   *
   * Defaults to 10 seconds.
   */
  timeout?: integer = 10;

  /**
   * List of Grub2 entries for the ISO.
   *
   * Will default to a single entry named "{label} Live".
   */
  entries?: Array<RecipeV2SpecIsoGrub2Entry>;
}

model RecipeV2SpecIsoGrub2Entry {
  /**
   * The name of the entry in the Grub2 bootloader.
   */
  name: string;

  /**
   * The path to the ISO's kernel.
   *
   * Defaults to `/images/pxeboot/vmlinuz`
   */
  `kernel-path`?: string = "/images/pxeboot/vmlinuz";

  /**
   * Arguments to add to the default kernel arguments.
   * If `no-default-kernel-args` is `true`, then the args
   * specified here will be the only args used.
   */
  `kernel-args`?: Array<string>;

  /**
   * Disable supplying default kernel arguments in favor of
   * using only what is supplied in `kernel-args`.
   *
   * Default args consist of:
   * - quiet
   * - rhgb
   * - root=live:CDLABEL=${label}
   * - enforcing=0
   * - rd.live.image
   */
  `no-default-kernel-args`?: boolean = false;

  /**
   * The path to the ISO's initramfs image.
   *
   * Defaults to `/images/pxeboot/initrd.img`
   */
  `initrd-path`?: string = "/images/pxeboot/initrd.img";
}

model RecipeV2SpecIsoHooks {
  `pre-initramfs`?: Array<ModuleEntry>;
  `post-livesys`?: Array<ModuleEntry>;
}

// session types found from https://pagure.io/livesys-scripts/blob/main/f/libexec/livesys/sessions.d
enum LivesysType {
  None: "none",
  Budgie: "budgie",
  Cinnamon: "cinnamon",
  Cosmic: "cosmic",
  Gnome: "gnome",
  I3: "i3",
  Kde: "kde",
  Lxde: "lxde",
  Lxqt: "lxqt",
  Mate: "mate",
  Miraclewm: "miraclewm",
  Soas: "soas",
  Sway: "sway",
  Xfce: "xfce",
}

enum Platform {
  LinuxAmd64: "linux/amd64",
  LinuxAmd64V2: "linux/amd64/v2",
  LinuxArm64: "linux/arm64",
  LinuxArm: "linux/arm",
  LinuxArmV6: "linux/arm/v6",
  LinuxArmV7: "linux/arm/v7",
  Linux386: "linux/386",
  LinuxLoong64: "linux/loong64",
  LinuxMips: "linux/mips",
  LinuxMipsle: "linux/mipsle",
  LinuxMips64: "linux/mips64",
  LinuxMips64le: "linux/mips64le",
  LinuxPpc64: "linux/ppc64",
  LinuxPpc64le: "linux/ppc64le",
  LinuxRiscv64: "linux/riscv64",
  LinuxS390x: "linux/s390x",
}

@jsonSchema("stage-list-v1.json")
@extension("additionalProperties", false)
model StageList {
  /**
   * A list of [stages](https://blue-build.org/reference/stages/) that are executed before the build of the final image.
   * This is useful for compiling programs from source without polluting the final bootable image.
   */
  stages: Array<StageEntry>;
}

@oneOf
union StageEntry {
  Stage,
  ImportedModule,
}

@jsonSchema("stage-v1.json")
@extension("additionalProperties", false)
model Stage {
  /**
   * The name of the stage. This is used when referencing
   * the stage when using the from: property in the [`copy` module](https://blue-build.org/reference/modules/copy/).
   */
  name: string;

  /** The full image ref (image name + tag). This will be set in the FROM statement of the stage. */
  from: string;

  /** Defines the platform to run this stage on */
  platform?: Platform;

  /** Allows a user to pass in an array of strings that are passed directly into the [`SHELL` instruction](https://docs.docker.com/reference/dockerfile/#shell). */
  shell?: string;

  /**
   * The list of modules to execute. The exact same syntax used by the main recipe `modules:` property.
   */
  modules: Array<ModuleEntry>;
}

@jsonSchema("module-list-v1.json")
@extension("additionalProperties", false)
model ModuleList {
  /**
   * A list of [modules](https://blue-build.org/reference/module/) that is executed in order. Multiple of the same module can be included.
   *
   * Each item in this list should have at least a `type:` or be specified to be included from an external file in the `recipes/` directory with `from-file:`.
   */
  modules: Array<ModuleEntry>;
}

@oneOf
union ModuleEntry {
  Module,
  ImportedModule,
}

@jsonSchema("module-v1.json")
@oneOf
union Module {
  RepoModule,
  CustomModule,
}

model ModuleDefaults {
  /** Whether to disabling caching for this layer.
   * https://blue-build.org/reference/module/#no-cache-optional
   */
  `no-cache`?: boolean = false;

  /** Environment variables to add for the module call.
   */
  env?: Record<string>;

  /** Secrets to mount for this module call. */
  secrets?: Array<Secret>;
}

@oneOf
union Secret {
  SecretEnv,
  SecretFile,
  SecretExec,
  SecretSsh,
}

@extension("additionalProperties", false)
model SecretEnv {
  /** A secret pulled from an environment variable. */
  type: "env";

  /** The name of the environment variable */
  name: string;

  /** Defines the mount type for the result of the command into the build. */
  mount: SecretMount;
}

@extension("additionalProperties", false)
model SecretFile {
  /** A secret pulled from a file. */
  type: "file";

  /** The source file containing the secret.
   *
   * NOTE: Relative paths are relative to the root of the repository.
   */
  source: string;

  /** Defines the mount type for the result of the command into the build. */
  mount: SecretMount;
}

@extension("additionalProperties", false)
model SecretExec {
  /** A secret pulled from the stdout of a command. */
  type: "exec";

  /** The command that will be executed. */
  command: string;

  /** Arguments for the command being executed. */
  args?: Array<string>;

  /** Defines the mount type for the result of the command into the build. */
  mount: SecretMount;
}

@extension("additionalProperties", false)
model SecretSsh {
  /** Mount the SSH socket to use the hosts SSH socket. */
  type: "ssh";
}

@oneOf
union SecretMount {
  SecretMountEnv,
  SecretMountFile,
}

@extension("additionalProperties", false)
model SecretMountEnv {
  /** A secret pulled from a file on the host system. */
  type: "env";

  /** The environment variable where the secret will be set. */
  name: string;
}

@extension("additionalProperties", false)
model SecretMountFile {
  /** A secret pulled from a file on the host system. */
  type: "file";

  /** The destination path in the build to mount the secret. */
  destination: string;
}

@jsonSchema("module-custom-v1.json")
model CustomModule {
  /** This is not a built-in module. */
  type: string;

  /** The image ref of the module repository (an OCI image) to pull the module from.
   * If this is a local module, set the value to 'local'.
   * https://blue-build.org/reference/module/#source-optional
   */
  source: string;

  ...ModuleDefaults;
  ...Record<unknown>;
}

@extension("additionalProperties", false)
@jsonSchema("import-v1.json")
model ImportedModule {
  /** The path to another file containing module configuration to import here.
   * https://blue-build.org/how-to/multiple-files/
   */
  `from-file`: string;
}

@jsonSchema("module-stage-list-v1.json")
@extension("additionalProperties", false)
model ModuleStageList {
  /**
   * A list of [modules](https://blue-build.org/reference/module/) that is executed in order. Multiple of the same module can be included.
   *
   * Each item in this list should have at least a `type:` or be specified to be included from an external file in the `recipes/` directory with `from-file:`.
   */
  modules?: Array<ModuleEntry>;

  /**
   * A list of [stages](https://blue-build.org/reference/stages/) that are executed before the build of the final image.
   * This is useful for compiling programs from source without polluting the final bootable image.
   */
  stages?: Array<StageEntry>;
}
