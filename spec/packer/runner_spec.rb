require "spec_helper"

RSpec.describe Packer::Runner do
  describe "log_config" do
    it "redacts winrm_password in builder and metadata" do
      password = "0123456789abcdef0123456789abcdefaA1!"
      config = {
        "builders" => [{
          "winrm_password" => password,
          "metadata" => {
            "sysprep-specialize-script-ps1" => "script containing '#{password}'"
          }
        }]
      }.to_json
      config_file = Tempfile.new("")
      config_file.write(config)
      config_file.close
      logged_config = nil

      expect(Output).to receive(:say) { |message| logged_config = message }

      Packer::Runner.new(config).log_config(config_file.path)

      expect(logged_config).not_to include(password)
      expect(logged_config.scan("( redacted )").length).to be >= 2
    end

    it "redacts winrm_password when NEW_PASSWORD matches part of the config" do
      password = "0123456789abcdef0123456789abcdefaA1!"
      config = {"builders" => [{"winrm_password" => password}]}.to_json
      config_file = Tempfile.new("")
      config_file.write(config)
      config_file.close
      logged_config = nil
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("NEW_PASSWORD").and_return("password")

      expect(Output).to receive(:say) { |message| logged_config = message }

      Packer::Runner.new(config).log_config(config_file.path)

      expect(logged_config).not_to include(password)
    end

    it "logs configs without builders" do
      config_file = Tempfile.new("")
      config_file.write("{}")
      config_file.close

      expect(Output).to receive(:say).with("config file contents: {}")

      Packer::Runner.new("{}").log_config(config_file.path)
    end
  end

  describe "run" do
    it "streams packer output and returns its exit status" do
      temp_file = Tempfile.new("")
      config = {
        "builders" => [{
          "type" => "file",
          "content" => "contents",
          "target" => temp_file.path
        }]
      }.to_json
      packer_runner = Packer::Runner.new(config)
      block_evaluated = false
      exit_status = packer_runner.run("build") do |out|
        out.each_line do |line|
          if line.include?(",ui,say,Build 'file' finished")
            block_evaluated = true
          end
        end
      end
      expect(block_evaluated).to be_truthy
      expect(exit_status).to eq(0)
    end

    context "when arguments are provided" do
      it "passes them to packer" do
        temp_file = Tempfile.new("")
        contents = "some-contents"
        config = {
          "builders" => [{
            "type" => "file",
            "content" => "{{user `contents`}}",
            "target" => temp_file.path
          }]
        }.to_json
        packer_runner = Packer::Runner.new(config)
        packer_runner.run("build", {contents: contents})
        expect(File.read(temp_file.path)).to eq(contents)
      end
    end

    context "when provided an invalid command" do
      it "returns a non-zero exit status" do
        packer_runner = Packer::Runner.new("{}")
        exit_status, _ = packer_runner.run("invalid-command", {})
        expect(exit_status).not_to eq(0)
      end
    end
  end
end
