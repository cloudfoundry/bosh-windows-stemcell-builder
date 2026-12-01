require "tempfile"
require "json"
require "English"
require "open3"
require_relative "../output"

module Packer
  class Runner
    class ErrorInvalidConfig < RuntimeError
    end

    def initialize(config)
      @config = config
    end

    def run(command, args = {})
      config_file = Tempfile.new("")
      config_file.write(@config)
      config_file.close

      args_combined = ""
      args.each do |name, value|
        args_combined += "-var \"#{name}=#{value}\""
      end

      log_config(config_file.path)

      packer_command = "packer #{command} -machine-readable #{args_combined} #{config_file.path}"
      Output.say packer_command

      Open3.popen2e(packer_command) do |_stdin, out, wait_thr|
        yield(out) if block_given?
        return wait_thr.value
      end
    end

    def log_config(path)
      config_contents = File.read(path)
      winrm_passwords = JSON.parse(config_contents).fetch("builders", []).map { |builder| builder["winrm_password"] }
      unless ENV["NEW_PASSWORD"].to_s.empty?
        config_contents.gsub! ENV["NEW_PASSWORD"], "( redacted )"
      end
      winrm_passwords.each do |winrm_password|
        if winrm_password.is_a?(String) && !winrm_password.empty?
          config_contents.gsub! winrm_password, "( redacted )"
        end
      end
      Output.say "config file contents: #{config_contents}"
    end
  end
end
